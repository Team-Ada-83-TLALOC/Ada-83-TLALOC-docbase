# Tasking — branchement de l'expanseur : note de conception

Le noyau `TASKING` (lots N1 à N3) couvre le chapitre 9. Il reste à faire produire par l'expanseur ce que les
témoins `taches1` à `taches7` écrivent à la main. Cette note propose la méthode et le découpage ; rien n'est codé.

## 1. État des lieux (commit `12858f0`)

- **Analyse et sémantique : rien à faire.** Un programme d'essai avec type tâche, tâche simple, familles
  absentes mais `select` complet (garde, `delay`, `terminate`), appels conditionnel et temporisé, `abort`,
  allocateur de tâche et attributs `'CALLABLE`, `'TERMINATED`, `'COUNT`, `'STORAGE_SIZE` passe l'analyse et la
  sémantique sans message. L'arbre DIANA est complet (`task_spec` avec `sm_decl_s`, `sm_body`,
  `sm_storage_size` ; `access` avec `sm_master` ; `block_master`).
- **Expanseur : onze `TROU`.** `CODE_TASK_DECL`, `CODE_TASK_BODY`, `CODE_ENTRY_CALL`, `CODE_ACCEPT`,
  `CODE_SELECTIVE_WAIT`, `CODE_SELECT_ALTERNATIVE`, `CODE_COND_ENTRY`, `CODE_TIMED_ENTRY`, `CODE_TERMINATE`,
  `CODE_ABORT`, `CODE_DELAY`. Le premier arrête la compilation.
- **Harnais ACVC** : 284 tests C et 23 tests A portent le verdict `TASKING` et ne sont pas lancés.

## 2. Principes

### 2.1 Émission directe de LLIR, par les chemins existants

L'expanseur émet directement les appels au noyau ; il ne réécrit pas l'arbre. Tout ce qui est expression,
passage de paramètres, bloc protégé, sortie de bloc réutilise le code actuel.

### 2.2 Atteindre le noyau : `with` implicite et étiquettes lues dans l'arbre

Un appel s'écrit `CALL STANDARD.TASKING. ,<NOM>_<Ln>`. L'étiquette `Ln` est attribuée à la compilation de
`tasking.ads` ; la câbler en dur (comme `CONCAT_STRING_L8` pour STANDARD) casserait à chaque retouche de la
spécification. Proposition :

- la phase bibliothèque charge `TASKING.DCL` par `INTEGRER_EN_FERMETURE_DES_WITH`, comme elle charge
  `_STANDRD.DCL`, **seulement si l'unité emploie un mot réservé de tasking** (`task`, `delay`, `select`,
  `accept`, `abort`) — drapeau levé par l'analyse lexicale. La dépendance est notée au catalogue : BIND inclut et
  élabore `TASKING` sans autre mesure. Une unité qui appelle une entrée d'une tâche déclarée ailleurs trouve
  `TASKING` dans la fermeture par l'unité qui déclare la tâche ;
- le nom `TASKING` n'est pas rendu visible au programme ;
- l'expanseur cherche chaque sous-programme du noyau par son nom dans l'arbre chargé et lit son `CD_LABEL`.
  Les noms de l'interface ne sont donc pas surchargés.

Ce point touche la phase bibliothèque, donc l'autre front : à caler avec lui.

### 2.3 Une interface du noyau faite pour l'expanseur

Émettre un appel est simple quand tous les paramètres sont des scalaires en mode `in` et que le résultat est
celui d'une fonction ; les paramètres `out`, les records et les tableaux non contraints demandent des
temporaires et des descripteurs. La partie visible de `TASKING` est donc retouchée dans ce sens, sans changer
le noyau :

| Aujourd'hui | Pour l'expanseur |
|---|---|
| `CREER_TACHE (T out, PATRON, LISTE in out)` | `function CREER_TACHE (PATRON, LISTE : ADDRESS) return TACHE` |
| `ACTIVER (LISTE in out)` | `ACTIVER (LISTE : ADDRESS)` |
| `ACCEPTER (ENTREE, PARAMETRES out)` | `function ACCEPTER (ENTREE) return ADDRESS` |
| `APPELER_AVANT (..., ACCEPTEE out)` | `function APPELER_AVANT (...) return BOOLEAN` |
| `ATTENDRE_UN_APPEL[_OU_TERMINER] (CHOIX tableau, ..., CHOISIE out, PARAMETRES out)` | `function SELECTIONNER (CHOIX : ADDRESS; NOMBRE; DELAI; TERMINAISON) return NATURAL`, puis `function PARAMETRES_ACCEPTES return ADDRESS` |
| `AVORTER (LISTE tableau)` | `AVORTER (LISTE : ADDRESS; NOMBRE)` |

`APPELER`, `FIN_DE_RENDEZ_VOUS`, `FIN_DE_RENDEZ_VOUS_EN_EXCEPTION`, `ENTRER_MAITRE`, `QUITTER_MAITRE`,
`FIN_D_ACTIVATION`, `EXCEPTION_NON_TRAITEE`, `ACHEVER`, `ATTENDRE`, `APPELABLE`, `TERMINEE` ne changent pas.
Les témoins écrits à la main sont adaptés ; ils restent la recette du noyau.

## 3. Représentation

### 3.1 Valeur de tâche

Un objet de type tâche est une `TASKING.TACHE` : un mot de 8 octets, chargé et rangé comme un accès. Passage en
paramètre par valeur ; pas d'affectation (type limité, déjà assuré par la sémantique).

### 3.2 Patron du type tâche

À l'élaboration de la spécification de tâche, dans le cadre où elle est déclarée, l'expanseur réserve un
patron : adresse du corps, nombre d'entrées, priorité (`pragma PRIORITY`), taille (`'STORAGE_SIZE`, sinon 0 =
défaut), plus, par famille d'entrées, sa base et sa borne basse. Le nombre d'entrées et les bornes des familles
sont calculés là (ils peuvent ne pas être statiques).

L'adresse du corps est rangée dans le patron à l'élaboration du **corps** de tâche, qui peut être dans une autre
unité (spécification et corps de paquetage). Tant qu'elle est nulle, l'activation lève `PROGRAM_ERROR`
(LRM 3.9(8)) : une ligne dans `ACTIVER`.

### 3.3 Corps de tâche

Un sous-programme sans paramètre, un niveau sous celui de la déclaration, émis par le chemin de
`CODE_SUBPROGRAM_BODY`, avec l'enveloppe des témoins :

```
begin
  begin
    <partie déclarative> ; ACTIVER (ses propres tâches) ; FIN_D_ACTIVATION (TRUE) ; <instructions>
  exception when others => EXCEPTION_NON_TRAITEE ;
  end ;
  ACHEVER ;
```

Le display photographié à la création donne au corps son environnement statique, comme pour un sous-programme
emboîté (règle acquise au lot N1 : `CREER_TACHE` est appelée directement par le créateur).

### 3.4 Numéro d'entrée

Les entrées sont numérotées dans l'ordre de la spécification. Entrée simple : constante. Famille :
`base + (indice - borne basse)`, avec contrôle de l'indice (`CONSTRAINT_ERROR`).

## 4. Constructions

### 4.1 Création, activation, maîtres

- Déclaration d'un objet dont le type contient une tâche : `CREER_TACHE (patron, liste)` ; la liste
  d'activation est une variable cachée de la partie déclarative.
- Au `begin` qui suit la partie déclarative : `ACTIVER (liste)`. Pour un paquetage : au `begin` de son corps, ou
  à la fin de sa spécification s'il n'a pas de corps.
- **Maître** (LRM 9.4) : bloc, corps de sous-programme ou corps de tâche dont la partie déclarative déclare un
  objet contenant une tâche ou un type accès désignant un tel objet. Lui seul reçoit `ENTRER_MAITRE` à l'entrée
  et `QUITTER_MAITRE` à toutes ses sorties : les autres régions ne paient rien.
- Sorties d'un maître : fin normale ; `return`, `exit`, `goto` qui le traversent — l'expanseur tient déjà, par
  niveau, la table des blocs protégés traversés (`HANDLER_CTX_AT`, pour `EXC_POP`) ; une table jumelle des
  maîtres sert aux mêmes endroits ; exception qui en sort — un traite-exception implicite
  `when others => QUITTER_MAITRE ; raise ;`.
- Un paquetage n'est pas un maître. Les tâches d'un paquetage de bibliothèque dépendent du programme : BIND
  émet, après le retour du programme principal, `CALL TASKING.FIN_DU_PROGRAMME` (attente des dépendantes de
  niveau 0) quand `TASKING` est dans la fermeture.

### 4.2 Appel d'entrée

Les paramètres effectifs sont empilés exactement comme pour un appel de procédure (valeurs, adresses,
temporaires de copie des `out` et `in out` scalaires, descripteurs). À la place du `CALL` :

```
<empilement des paramètres>
<tâche> ; <numéro d'entrée> ; <adresse du sommet de la zone de paramètres>
CALL TASKING.APPELER
<dépilement> ; <recopies au retour, comme pour une procédure>
```

Les recopies au retour ne se font qu'au retour normal : une exception reçue du rendez-vous les saute, ce qui
est la règle (LRM 6.2).

### 4.3 Accept

```
A := ACCEPTER (numéro)
<une cellule-adresse par paramètre formel, calculée depuis A>
bloc protégé : <corps> ; exception when others => FIN_DE_RENDEZ_VOUS_EN_EXCEPTION ; raise ;
FIN_DE_RENDEZ_VOUS
```

Dans le corps, chaque formel est un **objet indirect**, au sens du lot 72 (`EST_INDIRECT` : renommant, clause
d'adresse) : sa cellule porte l'adresse de la donnée chez l'appelant. Tout le code d'accès existant sert tel
quel. Les cellules sont des variables cachées du cadre du corps de tâche ; l'accept ne prend pas de niveau de
display. Un `return` dans un accept termine l'accept (LRM 5.8) : `FIN_DE_RENDEZ_VOUS` puis saut à sa fin.
Accept sans corps : `ACCEPTER` puis `FIN_DE_RENDEZ_VOUS`, sans bloc protégé.

Point à vérifier en codant : les formels tableaux non contraints (descripteur chez l'appelant).

### 4.4 Select

- **Attente sélective** : une table `(entrée, ouverte)` par alternative `accept`, remplie en évaluant les
  gardes ; `DELAI` = le plus court des `delay` ouverts, `0.0` pour `else`, `SANS_FIN` sinon ; `TERMINAISON` =
  garde du `terminate`. `SELECTIONNER` rend le rang choisi (0 = délai ou else) ; suit un aiguillage vers
  l'alternative, dont l'accept commence après son `ACCEPTER` (l'adresse est lue par `PARAMETRES_ACCEPTES`).
  Plusieurs `delay` : le rang du plus court est gardé pour l'aiguillage.
- **Appel conditionnel** : `APPELER_AVANT (..., 0.0)` ; **temporisé** : `APPELER_AVANT (..., D)`. Résultat
  faux : branche `else` / `or delay`.

### 4.5 Le reste

| Construction | Émission |
|---|---|
| `delay D;` | `ATTENDRE (D)` |
| `abort T1, T2;` | table temporaire des tâches, `AVORTER (table, 2)` |
| `T'CALLABLE`, `T'TERMINATED` | `APPELABLE (T)`, `TERMINEE (T)` |
| `E'COUNT` | `NOMBRE_D_APPELANTS (numéro)` |
| `T'STORAGE_SIZE` | lu dans le patron |
| `pragma PRIORITY` du programme principal | `FIXER_PRIORITE` au début du programme (nouveau, petit) |

### 4.6 Tâches composantes, allocateurs

- Composant de record ou élément de tableau de type tâche : la création s'accroche à l'initialisation implicite
  des composites, qui existe (`A_INIT_IMPLICITE`, `CODE_INIT_IMPLICITE`, `CODE_INIT_IMPLICITE_TABLEAU`).
- `new T` : création, puis activation immédiate (liste locale). Le maître est l'unité qui déclare le type accès
  (`sm_master`) : à l'élaboration du type accès, une cellule cachée note la tâche courante et son niveau de
  maître ; `CREER_TACHE` reçoit ce maître. Petit ajout au noyau (le point « niveau de maître des allocateurs »
  laissé ouvert depuis N1).

## 5. Hors périmètre

- Entrées d'interruption (`for E use at`, LRM 13.5.1) : le `TROU` reste.
- N processeurs, libération des blocs de contrôle : inchangés.
- `pragma SHARED` : sans objet à un processeur.

## 6. Découpage proposé

| Lot | Contenu | Témoin |
|---|---|---|
| **E1** socle | interface du noyau pour l'expanseur (§ 2.3) ; `with` implicite et recherche des étiquettes (§ 2.2) ; `delay` ; `FIN_DU_PROGRAMME` par BIND | programme sans tâche avec `delay` ; témoins N1–N3 adaptés |
| **E2** tâches simples | spécification et corps de tâche, objets tâches simples, maîtres et activation (bloc, sous-programme, paquetage, tâche), appel d'entrée et accept avec paramètres, attributs | `taches1` récrit en vrai Ada 83 |
| **E3** select et fin de vie | attente sélective, appels conditionnel et temporisé, `terminate`, `abort`, familles d'entrées, priorités, `'STORAGE_SIZE` | `taches4` à `taches7` en vrai Ada |
| **E4** tâches composées | composants de records et de tableaux, types accès et allocateurs, tâches en paramètre et en résultat, sous-unités, génériques | à écrire |
| **E5** ACVC chapitre 9 | ouverture des 284 tests C et 23 tests A dans le harnais ; corrections au fil des verdicts | campagne |

Chaque lot passe la recette habituelle (point fixe, deux compilateurs, campagnes C T1 et T2, A, B, témoins,
fasmg). E1 est petit mais porte le seul risque de structure (le `with` implicite) : mieux vaut le valider seul.

## 7. Points à valider

1. Le découpage E1 à E5.
2. Le `with` implicite de `TASKING` par la phase bibliothèque, déclenché par les mots réservés de tasking.
3. La retouche de la partie visible de `TASKING` (§ 2.3) et l'adaptation des témoins.
4. Les formels d'accept traités comme objets indirects (§ 4.3).
5. Les maîtres réduits aux régions qui déclarent des tâches ou des types accès à tâches, avec traite-exception
   implicite (§ 4.1).
6. La fin de programme émise par BIND (§ 4.1).
