# Tasking, expanseur — lot E4 : paquetages, composants, allocateurs, corps séparés

Note de réalisation. Fait suite à `conception_tasking_e3.md`. Référence : l'état livré au lot E3 (sur `500ccb5`).

## 1. Ce que fait le lot

- tâche et type tâche déclarés dans un paquetage, de bibliothèque ou emboîté, spécification ou corps ;
- objet composé de tâches : composants de records, éléments de tableaux, à tous les niveaux d'emboîtement ;
- type accès à des tâches et allocateurs (`new T`, `new R`), appel d'entrée et attributs à travers un accès ;
- corps de tâche séparé (`task body N is separate;`) ;
- paquetage générique contenant une tâche, instancié.

Les quatre `TROU` du lot E3 qui nommaient E4 sont tombés. Reste hors périmètre : les entrées d'interruption.

## 2. La liste d'activation devient un mot

Le lot E2 tenait la liste dans un record de deux accès, passé `in out`. Un composant tâche se crée au milieu de
l'initialisation implicite d'un objet, là où l'expanseur émet aujourd'hui `LI 0` pour un composant accès : il
faut une création qui **rend la tâche comme une valeur**, donc une fonction, et une fonction n'a pas de
paramètre `in out`. (Un objet à clause d'adresse dans le noyau ne convient pas : ses composants accès sont remis
à `null` à sa déclaration, comme le veut le langage — vérifié.)

D'où : `subtype LISTE_D_ACTIVATION is TACHE`. La liste est sa dernière tâche créée ; chaque tâche pointe la
précédente ; `ACTIVER` retourne la chaîne, l'ordre d'activation reste celui des créations.

```ada
function  NOUVELLE_TACHE    (PATRON : PATRON_DE_TACHE; LISTE : LISTE_D_ACTIVATION) return TACHE;
function  NOUVELLE_TACHE_DE (PATRON; LISTE; MAITRE : TACHE; NIVEAU : NATURAL) return TACHE;   -- allocateur
function  NIVEAU_DE_MAITRE return NATURAL;
```

L'expanseur émet partout la même séquence :

```
	LI 0 ; LQ <liste> ; LVA <patron> ; CALL TASKING.NOUVELLE_TACHE ; DUP ; SQ <liste>
```

et la valeur qui reste sur la pile est rangée dans la variable ou le composant. `CREER_TACHE` (procédure) reste
pour les témoins écrits à la main. Dans le noyau, la création est factorisée (`POINT_DE_TACHE`, `FABRIQUER`),
chaque point d'entrée appelant lui-même `PHOTOGRAPHIER`.

Trois sortes de listes : `act__<n>` dans le cadre d'un bloc, d'un sous-programme ou d'un corps de tâche ;
`act__liste` dans le namespace d'un paquetage ; `alc__<n>` pour un allocateur.

## 3. Paquetages

- L'objet qui se déclare dans un paquetage (`XD_REGION` = le paquetage) va sur la liste `act__liste` du
  paquetage, créée à la première tâche, dans la spécification ou dans le corps.
- Le corps d'un paquetage recode sa spécification, sortie coupée (lot 111) : la table des paquetages à liste,
  tenue par unité de compilation (`TACHES.NOUVELLE_UNITE`), sait donc au `begin` du corps si la spécification
  en a créé une. `ACTIVER` y est émis (LRM 9.3(2)).
- Paquetage sans corps exigé (règle du lot 111, `IDL.DECLS_EXIGENT_UN_CORPS`) : `ACTIVER` à la fin de la
  spécification. Si un corps facultatif existe, il active de nouveau une liste vide, sans effet.
- Un paquetage n'est pas un maître : `DECLARE_DES_TACHES` regarde dans les paquetages emboîtés pour décider si
  le bloc ou le sous-programme qui les contient en est un. Les tâches d'un paquetage de bibliothèque dépendent
  du programme : `FIN_DU_PROGRAMME` (lot E1) les attend ; celles qui sont sur un `terminate` terminent là.

## 4. Type tâche : un descripteur de type

Un type nommé a un namespace `_T` portant `use__info` et `SIZ__`, que lisent les records, les tableaux et les
accès qui le nomment. Le type tâche reçoit le sien, comme un type accès (un mot). Ce namespace est aussi celui
du corps de la tâche (`PRO _T`) : il est rouvert, ce que TARGET_CODE accepte.

## 5. Composants

`CODE_INIT_IMPLICITE` (record) et `CODE_INIT_IMPLICITE_TABLEAU` rangeaient `null` dans un composant accès ; ils
appellent maintenant `TACHES.VALEUR_INITIALE`, qui émet `LI 0` pour un accès et la création pour une tâche.
Deux lignes changées : tout le parcours des composites (variantes, tableaux de records, objets dynamiques) est
celui qui existe. `CODE_VC_NAME` signale l'objet en cours (`DECLARER_UN_OBJET`) pour le choix de la liste.

## 6. Types accès et allocateurs

- À la déclaration d'un type accès dont le désigné contient des tâches : deux cellules cachées `N__mtr` et
  `N__niv`, la tâche courante et son niveau de maître. C'est le maître des tâches allouées (LRM 9.4) ; un bloc
  ou un sous-programme qui déclare un tel type est un maître.
- Allocateur : une liste `alc__<n>` ; l'allocation existante (les composants tâches sont créés par
  l'initialisation implicite, avec `NOUVELLE_TACHE_DE`) ; pour `new T`, la cellule allouée reçoit la tâche ;
  puis `ACTIVER` aussitôt (LRM 9.3(6)). Type accès dérivé : le maître est celui du type parent.
- Un nom de tâche de type accès (`P.E`, `P'CALLABLE`, `abort P.all`) : l'accès est suivi, `CONSTRAINT_ERROR`
  s'il est nul.

## 7. Corps de tâche séparé

Dans l'unité parente, la souche émet `include '<parent>-<N>.FINC'` puis l'élaboration du corps (le patron reçoit
le point d'entrée). La sous-unité n'émet que les deux procédures ; `CODE_COMPILATION_UNIT` lui donne le niveau
de la déclaration, lu sur la spécification de tâche.

## 8. Limites connues

- Allocateurs de tâches emboîtés dans une même expression : `TROU`.
- Allocateur avec valeur initiale (`new T'(...)`) : sans objet, les types à tâches sont limités.
- Les blocs de contrôle et les listes ne sont pas libérés.

## 9. Témoins

- `vtaches3.ada` : record et tableau de tâches, tableau de records à tâches ; `new T`, `new R`, allocateur dans
  une fonction, type accès local (son bloc attend la tâche) ; paquetage emboîté (spécification et corps) ;
  générique instancié deux fois ; corps de tâche séparé.
- `vtaches4.ada` : paquetage de bibliothèque à type tâche et tâches (spécification et corps), paquetage sans
  corps déclarant une tâche d'un type importé, fin de programme avec des tâches de bibliothèque sur `terminate`.

## 10. Recette

| Contrôle | Résultat |
|---|---|
| Point fixe T2 = T3 | 12 959 320 octets (lot E3 : 12 894 128) |
| Mêmes sources, deux compilateurs | T_a = T_b = T2 |
| `./T2.exe < make_TLALOC` | identique à T2 |
| ACVC C, T1 et T2 | 1 886 PASSED, identique test par test au lot E3 ; T2 = T1 |
| ACVC A | 116, identique |
| ACVC B | **1 155 + 28** (lot E3 : 1 153 + 27) : b95020b, ba1110a et b83003b passent ; aucun autre verdict ne change |
| Témoins, T1 et T2 | 210 / 220 (208 / 218, plus `vtaches3` et `vtaches4`) |

## 11. Suite : lot E5

Ouvrir dans le harnais les 284 tests C et 23 tests A du chapitre 9, aujourd'hui de verdict `TASKING` et non
lancés ; corriger au fil des verdicts.
