# Contraintes évaluées une fois, contrôlées à l'élaboration -- note de conception

*23 novembre 2026. À valider avant tout codage.*

## Règle Ada 83

- Une contrainte écrite dans une déclaration est **évaluée une seule fois, à l'élaboration de cette déclaration**
  (LRM 3.3.2, 3.6.1, 3.7.2), puis on contrôle sa **compatibilité** :
  - une valeur de discriminant doit appartenir au sous-type du discriminant ;
  - un intervalle d'indice non vide doit appartenir au sous-type d'indice.
- Sinon CONSTRAINT_ERROR, **à l'élaboration**, même si aucun objet n'est jamais créé.
- Cela vaut pour :
  - `subtype S is R (e)`, `subtype A3 is ACC (e)` ;
  - `type T is access R (e)` ;
  - la contrainte d'un composant qui ne dépend pas d'un discriminant (`C : R (F (X))`, `A : ARR (1 .. F (X))`),
    évaluée à l'élaboration du **type record** (LRM 3.7) ;
  - le sous-type composant d'un type tableau.

## Constat

| Forme | Aujourd'hui |
|---|---|
| sous-type scalaire nommé | **conforme** : `_S.FST`, `_S.LST` élaborés une fois |
| sous-type tableau contraint nommé | **conforme** : patron `_S._FST_k`, `_S._LST_k` élaboré une fois (mais l'allocateur relit `SM_RANGE`) |
| sous-type record contraint nommé | alias seulement ; les expressions de `SM_NORMALIZED_DSCRMT_S` sont **réévaluées à chaque usage** (9 sites) ; aucun contrôle à l'élaboration |
| sous-type d'accès contraint, type d'accès à désigné contraint | rien à l'élaboration ; réévaluation à chaque contrôle |
| contrainte de composant non statique, hors discriminant | **TROU** `CHAMPS_REGULIERS : offset non statique` (22 tests) |

Tests en échec : c38107a, c37211d, c37216a (contrôle à l'élaboration), c37214a (évaluation unique), et les 22
`CHAMPS_REGULIERS` (c64109a/d/e/f/h/j/k/l, c37102b, c43103a, c45112a/b, c52008b...).

## Proposition

### 1. Valeurs élaborées rangées chez le « propriétaire » de la contrainte

À l'élaboration, chaque expression **non statique** de la contrainte est évaluée une fois, contrôlée, puis rangée
dans une variable de cadre de l'espace de nom de l'entité qui porte la contrainte :

| Déclaration | Propriétaire | Variables |
|---|---|---|
| `subtype S is R (e1, e2)` | `_S` | `__D_<discr>` |
| `subtype A3 is ACC (e)` | `_A3` | `__D_<discr>`, ou `_FST_k` / `_LST_k` si le désigné est un tableau |
| `type T is access R (e)` | `_T` | idem |
| composant `C : R (e)` d'un type record `REC` | `_REC` | `C__D_<discr>`, `C__FST_k`, `C__LST_k` |
| `type TA is array (...) of R (e)` | `_TA` | `__CD_<discr>` |

- **Une expression statique n'est pas rangée** : le lecteur la relit comme aujourd'hui (`LI`). Cela évite de gonfler
  le code (l'IR de TARGET_CODE est à 1 015 000 éléments sur 1 500 000).
- **Le contrôle de compatibilité** est émis à l'élaboration pour chaque valeur, statique ou non. Il réutilise
  `CODE_BORNE_SOUS_TYPE` et `CODE_RANGE_CHECK`, déjà en place pour les étapes précédentes.
- **Le propriétaire est retrouvé par le contexte du lecteur** :
  - le sous-type nommé (`XD_SOURCE_NAME` du nœud contraint, quand c'est un `DN_SUBTYPE_ID` qui le désigne) ;
  - le type d'accès (allocateur, contrôle d'accès, appartenance) ;
  - le type record et le composant (descripteurs de l'option B).

  Aucun attribut nouveau, rien de persistant hors du FINC : une autre unité de compilation lit ces variables par
  `REGIONS_PATH`, comme elle lit déjà `_S.FST`.

### 2. Lecteurs

Une fonction unique, `CODE_VALEUR_CONTRAINTE (nœud contraint, propriétaire, rang)`, empile la valeur : `LI` si
l'expression est statique, sinon le chargement de la variable du propriétaire. Elle remplace l'évaluation de
`SM_NORMALIZED_DSCRMT_S` aux 9 sites :
- objet de sous-type nommé (`COMPILE_RECORD_VAR`) ;
- composant record contraint ;
- allocateurs ;
- contrôles de paramètre ;
- contrôle d'accès contraint ;
- appartenance ;
- `CODE_OBJET_DYNAMIQUE`.

L'allocateur à en-tête (Q1b) lit le patron `_S._FST_k` d'un sous-type tableau nommé au lieu de `SM_RANGE`.

Une contrainte **anonyme** d'objet (`X : R (F (3))`) reste évaluée à la déclaration de l'objet, une fois. C'est déjà
le cas.

### 3. `CHAMPS_REGULIERS` : extension de l'option B, pas de disposition nouvelle

Un composant tableau dont les bornes sont non statiques **sans dépendre d'un discriminant** devient un **composant
dynamique** de l'option B. C'est le cas de `A : ARRAY_SUBTYPE` avec `ARRAY_SUBTYPE IS ARRAY_TYPE (1 .. IDENT_INT (5))`,
ou de `A : ARR (1 .. F (X))`.
- Il reçoit un descripteur dans la partie statique, et ses données suivent cette partie.
- `CODE_INIT_DESCRIPTEURS` lit ses bornes dans le patron du sous-type nommé, ou dans `_REC.A__FST_k` pour une
  contrainte anonyme, au lieu d'évaluer `SM_RANGE`.
- Tous les sites de l'option B (accès, copie, égalité, agrégats, paramètres) servent tels quels.

Ce qui change :
- `EST_COMPOSANT_DYNAMIQUE` = bornes dépendant d'un discriminant **ou** bornes non statiques ;
- la taille est la même pour tous les objets du type, mais connue seulement à l'exécution.

Écarté : calculer à l'élaboration du type des **offsets** variables pour les champs suivants. Chaque accès à un champ
devrait alors lire son offset en mémoire : c'est très invasif, et l'option B fait déjà le travail.

## Étapes

1. **Discriminants**, pour les sous-types record contraints nommés, les sous-types d'accès contraints et les types
   d'accès à désigné contraint :
   - élaboration, contrôle et rangement ;
   - 9 lecteurs basculés.

   Visés : c38107a, c37211d, c37216a, c37214a, et les tests voisins (c37210a ?).
2. **Contraintes de composant hors discriminant** :
   - élaboration au type record ;
   - composants tableaux non statiques en composants dynamiques de l'option B.

   Visés : jusqu'à 22 `CHAMPS_REGULIERS`.

Chaque étape : campagne ACVC complète (aucun PASSED perdu) et autocompilation à point fixe.
