# Note de conception — appels de sous-programmes dérivés (LRM 3.4)

*23 novembre 2026. État : après le lot 10 (T1m = T2 = 602 PASSED). Proposition pour le lot 11, à valider.*

## 1. Constat

Un appel à un sous-programme dérivé implicite échoue au CODE : « symbole introuvable : `<portée>.<nom>_L0.elab` ». Le témoin minimal est `der1` :

```ada
PACKAGE P IS
     TYPE T IS RANGE 0 .. 100;
     FUNCTION MK (I : INTEGER) RETURN T;
END P;
TYPE D IS NEW P.T;               -- derive MK : FUNCTION MK (I : INTEGER) RETURN D
X : D;
...
X := MK (IDENT_INT (7));         -- appel du MK DERIVE
```

Rappel Ada 83 : seuls les sous-programmes déclarés dans la **partie visible** du paquetage du type parent sont dérivables, et seulement par un type dérivé déclaré **après** cette partie visible (LRM 3.4(11)). Les opérations prédéfinies (`+`, `=`… sur le type de base) suivent une autre voie, déjà traitée par nom dans `CODE_DN_BLTN_OPERATOR_ID`.

## 2. Mécanisme actuel

- **Sémantique** (`derived.adb`, `MAKE_DERIVED_SUBPROGRAM`) :
  - l'identificateur dérivé est une **copie** (`COPY_NODE`) de celui du parent ;
  - son `SM_SPEC` est un en-tête recopié, où le type parent est remplacé par le type dérivé dans les paramètres et le résultat ;
  - son `SM_UNIT_DESC` est un nœud `DN_DERIVED_SUBPROG` dont `SM_DERIVABLE` désigne l'identificateur du parent. Le parent peut être lui-même dérivé (dérivation en chaîne) ou renommé ;
  - `XD_BODY` est vide ;
  - pour `"="`, l'inégalité est dérivée de même : `XD_NOT_EQUAL`, avec un `DN_DERIVED_SUBPROG` vers le `"/="` du parent.
- **Expanseur** :
  - `CODE_DERIVED_SUBPROG` n'est qu'un `TROU`, jamais atteint, car rien ne parcourt ces nœuds ;
  - tous les appels passent par `SUBPROGRAM_ORIGIN` (`CODE_PROCEDURE_CALL`, appels de fonction, opérateurs utilisateur `DN_OPERATOR_ID`). Cette fonction ne remonte que les chaînes de **renommage** (`DN_RENAMES_UNIT`) ;
  - l'appel vise donc l'identificateur dérivé lui-même, qui n'a ni corps ni `CD_LABEL` (le label par défaut vaut 0, d'où `_L0`).

## 3. Proposition (lot 11)

**Principe.** LRM 3.4(13) : l'appel d'un sous-programme dérivé équivaut à l'appel du sous-programme parent, avec :
- conversion de chaque paramètre réel du type dérivé vers le type parent ;
- conversion du résultat vers le type dérivé.

Dans TLALOC, un type dérivé partage la représentation de son parent : `FULL_TYPE_VIEW` et `SM_DERIVED` le traitent déjà ainsi. Ces conversions ne changent donc pas les bits ; il suffit d'**appeler le parent**.

**Code.** `SUBPROGRAM_ORIGIN` remonte aussi `DN_DERIVED_SUBPROG` (vers `SM_DERIVABLE`), dans la même boucle que les renommages. Les chaînes mixtes (dérivé d'un renommé, renommé d'un dérivé, double dérivation) se résolvent toutes seules. Le changement tient en une dizaine de lignes dans `expander-utils.adb` ; `CODE_DERIVED_SUBPROG` reste tel quel.

**Contrôles de contraintes.** L'appelant contrôle les paramètres d'après la spécification de l'identificateur d'origine, c'est-à-dire celle du **parent**. Ses sous-types formels sont ceux que la règle 3.4 donne au dérivé, au type près. L'attente de l'ACVC le confirme (c34018a) :
- `B + 2`, avec `B : NEW_INT` (51..90) et `B = 90`, doit valoir 92 **sans** exception ;
- le contrôle porte sur la plage du sous-type du parent (`INT`, 1..100), pas sur celle de `NEW_INT`.

**Garde : changement de représentation (LRM 13.6).**
- Si le type dérivé a sa propre clause de représentation (record, énumération), appeler le parent directement serait **faux en silence** : les paramètres devraient être convertis, donc recopiés.
- Proposition : pour ce cas, lever un `TROU` explicite (« appel de sous-programme dérivé avec changement de représentation »), à traiter le jour où un test l'atteint.
- Détection : le `SM_REPRESENTATION` de la vue pleine du type dérivé diffère de celui du type parent, sur un paramètre ou un résultat du type dérivé. À confirmer au code.

## 4. Prototype mesuré

Prototype dans une copie séparée, hors lots : la remontée seule, sans la garde.
- **Témoins** :
  - `der1` passe ;
  - `der4` passe : record, `in out`, paramètre par défaut, opérateurs `"+"` et `"="` dérivés, double dérivation `TYPE E IS NEW D`.
- **Les 22 tests** qui échouaient sur `_L0.elab` : 7 PASSED (c34007f, c34012a, c34014g, c34014t, c34015b, c74211a, c83032a). Les autres échouent sur des **défauts distincts** :

| Tests | Défaut | Zone |
|---|---|---|
| c34014a/c/e/h/j/n/p/r/u/w, c34016b (11) | Un homographe explicite devrait **cacher** le dérivé implicite (LRM 8.3) ; la sémantique résout l'appel vers le dérivé : « NEW SUBPROGRAM NOT VISIBLE » | sem_phase (visibilité) |
| c34018a | Pas de `CONSTRAINT_ERROR` sur un paramètre `in` hors du sous-type formel (`A + 0`, avec `0` hors de `INT`), appel **non dérivé** | contrôle des paramètres `in` à l'appel |
| c41328a | `P."=" (VAR_2, …)` : égalité **prédéfinie** de tableau appelée sous forme de nom développé, résultat faux | opérateurs prédéfinis en forme d'appel |
| c39007b | Instanciation générique avant élaboration du corps (pas un cas de dérivation) | générique |
| c83033a | Signal 11 à l'exécution (type énumératif dérivé, fonctions homonymes de littéraux) | à analyser |

- **Campagne T1m complète du prototype** : 602 → **609**, 0 perdu, TROU inchangés (134). Exactement les 7 tests ci-dessus. Le prototype n'a pas été passé sur T2.

## 5. Défaut voisin, indépendant : le `"/="` implicite d'un `"="` utilisateur

`LETTERED_SUBNAME` n'a pas de traduction pour `"/="` (« opérateur non mappé `"/=" ` »). Le `"/="` implicite (`DN_IMPLICIT_NOT_EQ`, `SM_EQUAL` → le `"="` utilisateur) n'est donc jamais appelé correctement, **avec ou sans dérivation**. Le témoin est `neq1`.

Il touche 7 tests : c67002a/c/d/e, c67005a/b, c74211b. La correction naturelle est de coder l'appel à `"="` (l'origine de `SM_EQUAL`) suivi de `NOT`. Elle a sa place dans la même voie d'appel (`CODE_FUNCTION_CALL`, branche `DN_USED_OP`, puis `CODE_PROCEDURE_CALL`).

Je propose un **lot 12** séparé. Il serait plus court que le lot 11, mais touche au protocole de résultat de fonction : il faut empiler la place du résultat de `"="`, puis nier.

## 6. Questions de validation

1. Le lot 11 : appeler directement le parent via `SUBPROGRAM_ORIGIN`, plus la garde `TROU` sur changement de représentation. D'accord ?
2. Le `"/="` implicite en lot 12 séparé, ou dans le lot 11 ?
3. La visibilité des dérivés cachés par un homographe (11 tests, sem_phase) : une note dédiée plus tard, car on touche au frontal ?
