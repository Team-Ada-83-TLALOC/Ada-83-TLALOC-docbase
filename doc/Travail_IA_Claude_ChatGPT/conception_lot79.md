# Lot 79 : objet désigné par un nom sélectionné d'accès ; vues incomplètes (note de conception et de réalisation)

*3 décembre 2026. Direction 2 de la passation du lot 78 : défaut `X.H.A (I)` (essais `accsel1`, `accsel2`), et avec lui les types d'abord incomplets passés en paramètre. Prototype mesuré, à valider.*

## 1. `X.H.C` en contexte adresse, `H` d'accès

**Le défaut.** Dans `CODE_SELECTED`, `RECURSE_SELECTED` traite un préfixe sélectionné `X.H` avec le mode de l'appel, `IS_SOURCE`. En mode source (`V.H.LIMIT` lu), `H` est chargé, et c'est juste. En mode adresse (indexation `X.H.A (I)`, cible d'affectation `X.H.C := …`, actuel par référence), `H` laisse **l'adresse de son slot** (`LIVA 1, X_disp, _INST.H`). Le composant `A` est alors pris à partir de ce slot, et non dans l'objet désigné. On lit ou on écrit au mauvais endroit (essai `accsel2` : boucle fausse, ou SIGSEGV).

Les autres formes de préfixe d'accès étaient déjà justes en mode adresse :

| Préfixe | Traitement |
|---|---|
| `A (I).C` | `CODE_INDEXED`, puis `LA` |
| `Z.ALL.C` | `LA` |
| `F (…).C` | la valeur de l'appel |
| objet `P.C` | `LIVA lvl, P_disp, C` |

Seul `X.H.C`, avec `X.H` sélectionné, manquait.

**Règle.** En mode adresse, un préfixe sélectionné **d'accès** est codé en mode source, `CODE_SELECTED( NAME )` : on obtient sa valeur, c'est-à-dire l'adresse des données de l'objet désigné (déréférence implicite, LRM 4.1.3). Le désignateur suivant part de cette adresse, sur la pile.

Cette valeur vaut pour tous les genres de désignateur :

- composant ;
- variable ou constante de paquetage (`PK.G.A (5)`, `PK.C.A (6)`) ;
- objet désigné par une cellule-adresse.

En mode source, rien ne change : `RECURSE_SELECTED` donnait déjà la valeur.

## 2. Vues incomplètes : `VUE_COMPLETE`

**Le défaut.** Un type d'abord incomplet (`TYPE CELL; TYPE ACC IS ACCESS CELL; TYPE CELL IS RECORD …`) donne, à `P.ALL` et à la marque `CELL` nommée par une fonction, le `SM_EXP_TYPE` ou le `SM_TYPE_SPEC` `DN_INCOMPLETE`. Une vingtaine de sites de l'expanseur dépouillaient la vue privée par une boucle « tant que `DN_PRIVATE` ou `DN_L_PRIVATE` », mais ne connaissaient pas `DN_INCOMPLETE`. Trois sites le rencontraient faute de mieux :

| Site | Effet |
|---|---|
| actuel `P.ALL` ou `P.C` par référence | adresse seule, pas de doublet ; l'appelé lit le premier mot des données comme `data_ptr` |
| `P.ALL := …` | `STORE_VAL TYPE_SPEC.TY ILLICITE DN_INCOMPLETE`, PROGRAM_ERROR dans l'expanseur |
| lieu-résultat d'une fonction rendant le type | `LI 0` au lieu du doublet anonyme |

Quatre autres sites traitaient l'incomplet à part, après la boucle.

**Modèle uniforme.** `CODI.VUE_COMPLETE( T )` rend la vue complète d'une vue **partielle** :

- privée ou privée limitée : `SM_TYPE_SPEC` ;
- incomplète : `XD_FULL_TYPE_SPEC`.

Elle s'arrête, comme les boucles, sur `TREE_VOID`. Elle ne suit ni `SM_DERIVED` ni le sous-type d'accès contraint, que `FULL_TYPE_VIEW` suit : les sites qui en ont besoin l'appellent déjà.

Les 22 boucles « tant que privé » sont remplacées par `VUE_COMPLETE`, ainsi que le `if` de `STORE_VAL`. Les quatre traitements séparés de l'incomplet deviennent inutiles et sont retirés : `'FIRST`/`'LAST` de `P.ALL` (deux sites d'`ATTRIBUTS`), un contrôle d'accès, `CODE_INDEXED`. Une seule exception : `ACCESS_TO_INCOMPLETE` (`TYPES_DECLS`), qui ne marque pas compilé le type désigné encore incomplet ; elle reste telle quelle.

**Mesure.** Une première version ne corrigeait que les trois sites fautifs : +2 (c37006a, c38104a). La version uniforme gagne en plus c38102b et c38102c, 0 perdu. Le binaire T2 diminue (10 088 624 → 10 079 400 octets), puisque chaque boucle devient un appel.

## 3. Mesures

| Contrôle | Résultat |
|---|---|
| Campagne T1 (`camp_79d`) | 1 416 → **1 420** (+4), 0 perdu |
| Campagne T2 (`camp_79t2c`) | 1 416 → **1 420** (+4), 0 perdu ; divergence T1/T2 : c36202c seule |
| Point fixe T2 = T3 | 10 079 400 octets |
| Mêmes sources, deux compilateurs (T2 du lot 78) | `T_a` = `T_b` = T2t |
| fasmg `-p50` | 10 088 720 octets, 21 passes |
| Témoins | 150, dont 2 nouveaux (`accsel3`, `incpar2`) ; tous passent avec T1 et T2 ; les 2 nouveaux échouent avec le lot 78 |

Gagnés : c37006a, c38102b, c38102c, c38104a.

## 4. Conséquence pour les sources de TLALOC

Les deux formes à éviter de la passation (§ 0.4), `X.ACC.TAB (I)` et un type d'abord incomplet en paramètre, sont désormais bien codées. La règle d'amorçage impose que les sources du lot 79 se compilent avec le T2 du lot 78, qui les code mal : les deux formes restent donc à éviter dans ce lot. **Elles deviennent permises à partir du lot 80.**

## 5. Défaut révélé, hors lot

Le défaut chaîne d'un composant (`S : STRING (1 .. 4) := "ABCD"`) est émis à chaque élaboration de l'objet (allocateur, déclaration) sous le même nom, `ANON_l_c`, celui de sa position. Deux élaborations dans la même région donnent `declaration dupliquee : data_ptr` au CODE (essai `strdef1`, c43106a). Le remède est à chercher dans le nommage des lieux de `CODE_AGG_EXP` : un nom par élaboration, ou une seule émission par région.
