# Records à composants dépendant des discriminants -- conception (option B)

*22 novembre 2026. Objet : les 61 tests ACVC qui butent sur `TROU CODE_USED_OBJECT_ID discriminant`
(composant `A : STRING (1 .. N)`) et les 12 tests `CHAMPS_REGULIERS : offset non statique`.*

## État (23 novembre 2026)

| Étape | État | Effet ACVC-C (même T1 gnat, campagne complète) |
|---|---|---|
| 1. Type, lecture de discriminant, objets contraints non initialisés, accès `R.A` | faite | +4 PASSED, aucun perdu |
| 2. Objets initialisés, agrégats, affectation, égalité, allocateurs, contrôle des discriminants | faite | +2 PASSED (cumul +6), aucun perdu |
| 3. Objets non contraints à défauts (taille max), résultat de fonction, `'CONSTRAINED`, contrôles | faite | +8 PASSED (513 → 521), aucun perdu ; autocompilation : point fixe T2 = T3 |

Restent en TROU explicite : tableaux de records dynamiques ; égalité des records dynamiques à variantes ;
composants dynamiques multidimensionnels. Autre famille : composants dont les bornes sont fixées une fois
à l'élaboration du TYPE (appel de fonction, ~21 tests `CHAMPS_REGULIERS`).

Révélés par l'étape 3 (n'étaient plus masqués par le TROU « non contraint »), hors discriminants :
bornes des sous-agrégats tableau, LRM 4.3.2 (c43004b, c32117a D -- vrai aussi pour les tableaux statiques) ;
tableaux 2-dim à bornes nulles (c64106a D) ; CD_LEVEL des génériques (c34006j, cc1204a) ; alias en avant de
TARGET_CODE (c32113a).

Utilitaires introduits : `CONTIENT_DISCRIMINANT`, `EST_COMPOSANT_DYNAMIQUE`, `EST_RECORD_DYNAMIQUE`,
`EST_SELECTION_DYNAMIQUE`, `A_DISCRIMINANTS_PAR_DEFAUT`, `DESC_VERS_DONNEES`, `POSER/OTER_REC_COURANT`,
`LIMITE_COMPOSANT` (UTILS) ; `CODE_INIT_DESCRIPTEURS`, `CODE_OBJET_DYNAMIQUE` (paramètre `MUTABLE`),
`CODE_BORNE_SOUS_TYPE` (DECLARATIONS) ; `CODE_DOUBLET_DYNAMIQUE`, `CODE_COPIE_RECORD_DYNAMIQUE` (EXPRESSIONS).

## Règle retenue

- **Objet contraint** (`X : R (5)`, `X : R (IDENT_INT (5))`, `new R (N)`) : taille **exacte**, calculée à
  l'élaboration à partir des discriminants.
- **Objet non contraint d'un type à discriminants par défaut** (`X : R;`) : taille **maximale** sur le sous-type
  des discriminants, car une affectation complète peut changer le discriminant. Calcul : max de `__TAILLE` sur les
  2^k combinaisons FIRST/LAST des sous-types de discriminants (k ≤ 4). Composant au-delà de 64 Mio
  (`LIMITE_COMPOSANT`) : STORAGE_ERROR.
- **Constante, ou objet initialisé d'un type sans défauts** : contraint par sa valeur (LRM 3.7.2).
- **Objet alloué** (`new R`) : toujours contraint, par les défauts au besoin (LRM 4.8).

C'est la pratique de VAX Ada (net.lang.ada, 1986) et celle que le manuel de GNAT recommande. Le stockage des
composants dynamiques sur le tas (option C), pratiqué par certains compilateurs Ada 83, est écarté :
pas d'allocation dynamique implicite.

## Constat sur l'existant (ce qui rend B peu invasive)

- Un objet record est déjà accédé par pointeur : `VAR X_disp, Q` reçoit l'adresse de `X__dat`, et tous les
  accès font `LA lvl, X_disp`. Mettre les données sur la co-pile (`CO_VAR`) est transparent pour les sites d'accès.
- Le bloc info d'un tableau à une dimension a la disposition `SIZ, COMP_SIZ, FST_1, LST_1` (4 × D), la même
  que celle de la macro `STR` et des doublets anonymes : un tel bloc peut vivre **dans** l'objet.
- Les records sans composant dynamique ne changent pas : tout nouveau chemin est gardé par un prédicat
  `EST_RECORD_DYNAMIQUE (T)`, recalculé sur l'arbre DIANA (aucun attribut nouveau dans la bibliothèque).

## Disposition

```
[ partie statique : discriminants, composants statiques,      ]  <- offsets STATOFS inchangés, .size = cette partie
[   __TAILLE (D)            taille totale de l'objet, octets   ]
[   __MUTABLE (D)           1 : objet non contraint (étape 3)  ]
[   desc_A : SIZ | COMP_SIZ | FST_1 | LST_1 | OFS  (20 oct.)   ]  un descripteur par composant dynamique
[ données de A                                                 ]  <- à objet + desc_A.OFS, alignées sur 8
[ données de B ...                                             ]
```

- Le descripteur commence par le bloc info : il sert directement d'`info_ptr`.
- Doublet du composant `R.A` : `( objet + [desc_A + OFS] , desc_A )` ; depuis `@desc_A` seul :
  `données = @desc + [@desc + OFS] - offset(A)` (`DESC_VERS_DONNEES`, sans réévaluer le préfixe).
- Taille de l'objet : `__TAILLE` remplace `.size` aux sites de copie, d'égalité et d'allocation, pour les seuls
  records dynamiques. `CD_IMPL_SIZE` n'est PAS posé pour un record dynamique : un lecteur non adapté lève bruyamment.
- Les OFS sont relatifs : copier tout l'objet (descripteurs compris) donne une copie cohérente.

## Mécanismes

1. **Discriminant en contexte d'expression** : `CODE_USED_OBJECT_ID (DN_DISCRIMINANT_ID)` charge le discriminant
   dans l'« objet record courant », une variable de cadre posée par `POSER_REC_COURANT`. Sert aux bornes des
   composants dynamiques, aux valeurs par défaut des composants, et aux agrégats tableau destinés à un composant
   dynamique (`CODE_ARRAY_AGGREGATE` évalue les `SM_RANGE`, donc lit les discriminants de la destination).
2. **CODE_INIT_DESCRIPTEURS (T)** : l'objet (ou sa partie statique temporaire) ayant ses discriminants, évalue
   les bornes de chaque composant dynamique, contrôle un intervalle non vide contre le sous-type d'indice
   (LRM 3.6.1), calcule SIZ et OFS au fil de l'eau et écrit `__TAILLE`.
3. **CODE_OBJET_DYNAMIQUE (T, discriminants, tas?, mutable?)** : partie statique temporaire dans le cadre,
   discriminants posés, CODE_INIT_DESCRIPTEURS, allocation de `__TAILLE` octets (ou du maximum si mutable)
   sur la co-pile ou le tas, copie de la partie statique, `__MUTABLE`.
4. **Contrôle des discriminants** (LRM 5.2) avant toute écriture dans une destination dynamique existante,
   sauf destination mutable (`__MUTABLE` = 1). Paramètres (LRM 6.4.1) : formel de sous-type record contraint
   -> discriminants de l'actuel égaux à ceux de la contrainte, tout mode.
5. **Résultat de fonction** : l'appelé construit l'objet sur sa co-pile et sort par `UNLINK` (co-pile gardée) ;
   l'appelant fournit un doublet vide.
6. **`'CONSTRAINED`** : formel in -> TRUE (LRM 3.7.4) ; formel in out / out d'un record dynamique -> lit
   `__MUTABLE` de l'actuel.

## Étapes

1. Type, lecture de discriminant, init. des descripteurs, objets déclarés contraints, accès `R.A`, `R.A (I)`,
   `R.A (L .. H)`, `'FIRST`, `'LAST`, `'LENGTH`, `'RANGE`, opérande, paramètre, affectation de `R.A`. **Faite.**
2. Affectation, égalité, agrégats, allocateurs, objets initialisés, contrôle des discriminants. **Faite.**
3. Objets non contraints à défauts (taille max), résultat de fonction de type record dynamique, `'CONSTRAINED`,
   discriminants des composants records contraints, contrôles de gamme des défauts, contrôle des paramètres.
   **Faite.** Restent en TROU : tableaux de records dynamiques, multidimensionnels, égalité à variantes.

Chaque étape : campagne ACVC complète, aucun PASSED perdu, auto-compilation par TLALOC.

Note TLALOC : le front-end refuse `for C in NATURAL range 0 .. 2 ** NB - 1` (« DÉSACCORD DE TYPE »), que GNAT
accepte -- contourné par une boucle de doublement ; vu seulement à l'autocompilation.

## Achèvement (25 novembre 2026, lots 24 et suivants)

Décidé avec l'utilisateur : finir les records dynamiques dans cette session, un lot par sous-famille, chacun validé
complètement (campagnes T1m et T2, 0 perdu, témoin, point fixe). Recensement sur la campagne du lot 23 (753) :
égalité à variantes (15 TROU) ; choix de variante en intervalle dans un agrégat (6 plantages) ; tableaux de records
dynamiques (5 TROU) ; `CHAMPS_REGULIERS` (9 TROU) ; reliquats.

Numérotation effective : le lot 24 a couvert l'égalité **et** les intervalles de choix dans les agrégats (même
procédure `BORNES_CHOIX`) ; le lot 25 porte sur les valeurs par défaut des composants de variante, révélées en
écrivant le témoin du lot 24. Suivront : tableaux de records dynamiques, `CHAMPS_REGULIERS`, reliquats.

### Lot 24 — égalité des records dynamiques à variantes (LRM 4.5.2)

- **Constat** : `CODE_RECORD_EQUALITY` a deux voies pour les records à variantes. La voie statique fait une cascade
  sur le discriminant gouvernant, mais n'admet que les choix simples, et ni champ tableau ni record à variantes
  imbriqué. La voie dynamique (option B) compare champ par champ, composants dynamiques compris (`CMP_CHAMP` :
  données sur `SIZ` octets à `objet + OFS`), mais lève un TROU dès qu'il y a une partie variante.
- **Fait utile** : `CODE_INIT_DESCRIPTEURS` traite les composants dynamiques de toutes les variantes (disposition
  additive). Les descripteurs sont donc initialisés dans les deux opérandes, quelle que soit la variante active.
- **Proposition** :
  1. voie dynamique : `CMP_LISTE (liste de composants)` compare les composants de la liste avec `CMP_CHAMP`, puis
     sa partie variante par la cascade (variantes imbriquées : récursion). Seule la variante active de A est
     comparée ;
  2. après les discriminants, **sortie immédiate** si l'accumulateur vaut 0 (`DUP ; BF fin`). Le résultat est faux,
     et l'on ne compare jamais des composants dynamiques de tailles différentes ;
  3. choix de variante communs aux deux voies : valeur (`DN_CHOICE_EXP`), `others`, et **intervalle**
     (`DN_CHOICE_RANGE`, bornes par `CODE_DISCRETE_RANGE_BOUND` : `not (d < lo or d > hi)`) ;
  4. voie statique : un champ tableau contraint de taille statique est comparé par `BLKCMP` (aujourd'hui refusé).

**Fait (lot 24)** : comme proposé, avec deux précisions. Les bornes des choix sont lues statiquement par une procédure
commune `BORNES_CHOIX` (valeur, intervalle, nom de sous-type, sous-type contraint) plutôt que par
`CODE_DISCRETE_RANGE_BOUND` : en Ada 83 les choix d'une partie variante sont statiques (LRM 3.7.3), et la même
procédure sert à `VARIANT_MATCHES` (agrégats), ce qui a absorbé le lot 25 prévu (intervalles de choix dans un
agrégat). Résultat : T1m 750 → 755, T2 753 → 758, 0 perdu ; témoin `eqvar1`. Les égalités encore en TROU ont un
**opérande agrégat** de taille non statique (c37213a/e, c37215a/e) : relèvent des agrégats de records dynamiques.

### Lot 25 — valeurs implicites des composants de record (LRM 3.2.1, 3.7.2, 4.8)

- **Constat** : l'initialisation implicite d'un objet record déclaré sans valeur initiale (`COMPILE_RECORD_VAR`,
  expander-declarations.adb) ne parcourt que `AS_DECL_S` de la liste de composants, et seulement pour un objet
  **déclaré** :
  1. les composants d'une partie variante ne reçoivent jamais leur valeur par défaut (`M : R;` avec
     `S1 : STRING (1 .. D) := (1 .. D => 'X')` dans la variante active laisse `S1` indéfini) ;
  2. un composant record (`TYPE O IS RECORD X : R; END RECORD;`) ne reçoit ni ses discriminants par défaut, ni
     les valeurs par défaut de ses propres composants (seul le cas `Y : R (K)` posait les discriminants) ;
  3. un objet **alloué** (`new R`, `new R (N)`) ne reçoit que ses discriminants (dette connue).
- **Proposition** : une procédure commune `CODE_INIT_IMPLICITE (type record, variable de cadre contenant
  @données)` dans `DECLARATIONS`, appelée par les trois sites ; l'objet a déjà ses discriminants.
  1. le corps existant, qui traite un composant, devient `INIT_UN`, l'adresse du composant étant prise dans la
     variable reçue (`LIVA niveau, var, _R.composant`, chemin du record **de base**) ;
  2. `INIT_LISTE (CL)` traite les composants de la liste, puis sa partie variante par une **cascade à l'exécution**
     sur le discriminant gouvernant lu **dans l'objet** (les discriminants peuvent être dynamiques :
     `R (IDENT_INT (3))`) ; test de chaque choix comme `TEST_CHOIX` du lot 24 (bornes par `BORNES_CHOIX`, exportée
     dans la spécification d'`EXPRESSIONS`) ; variantes imbriquées : récursion. Seuls les composants de la variante
     **choisie** sont initialisés : une valeur par défaut d'une autre variante peut lever et ne doit pas être évaluée
     (seuls les composants qui existent pour les valeurs des discriminants sont initialisés) ;
  3. composant record sans valeur par défaut : discriminants de la contrainte (évalués avec l'objet englobant
     comme objet courant, comme avant) **ou** discriminants par défaut du type ; puis, si son type a des valeurs
     implicites, `CODE_INIT_IMPLICITE` récursif sur une variable de cadre `__INIn` qui reçoit l'adresse du composant ;
  4. l'objet record courant (lecture d'un discriminant dans une valeur par défaut) est la variable reçue pendant le
     parcours ; celui de l'appelant est **restauré** en sortie (la récursion l'exige ; `POSER_REC_COURANT` n'est
     pas une pile) ;
  5. `A_INIT_IMPLICITE (type)` dit s'il y a quelque chose à faire (valeur par défaut, composant record à
     discriminants ou à valeurs implicites, variantes comprises) : aucun code n'est produit sinon, ni cascade vide ;
  6. allocateur `new R` / `new R (N)`, statique ou dynamique (option B) : après les discriminants, `DUP`, adresse
     dans `__INIn`, `CODE_INIT_IMPLICITE`.
- **Disposition** : inchangée (additive) ; les descripteurs de toutes les variantes sont déjà initialisés par
  `CODE_INIT_DESCRIPTEURS`, donc `CODE_VALEUR_COMPOSANT_DYNAMIQUE` s'applique tel quel dans une variante.
- **Hors lot** : composant d'un record de type record **dynamique** non contraint (pas de récursion : la taille du
  composant n'est pas gérée à ce niveau) ; composants d'un **tableau** de records à valeurs par défaut
  (`V : ARRAY (1 .. 3) OF R` : aucune valeur implicite posée, vérifié par un essai) -- lot suivant.
- Témoins `defvar1` (variante simple, intervalle, imbriquée, `others`, discriminants dynamiques, composant tableau)
  et `defvar2` (composants records à deux niveaux, contrainte par un discriminant englobant, allocateurs statiques
  et dynamiques).

**Fait (lot 25)** : comme proposé. T1m 755 → 761, T2 758 → 764, 0 perdu (c37217a/b, c48004b/c/d, c48005a). Le
premier palier, variantes seules, ne gagnait rien en ACVC : c'est l'essai `defvar2` qui a montré l'absence totale de
valeurs implicites pour un composant record et pour un objet alloué, d'où la procédure commune. T2 grossit de 75 Ko :
les records de TLALOC à composants par défaut sont désormais initialisés.

### Lot 26 — valeurs implicites des composants de tableaux (LRM 3.2.1, 4.8)

- **Constat** (essai `defarr1`) : un tableau de records déclaré sans valeur initiale (`V : ARRAY (1 .. 3) OF R`, `R` à
  composants par défaut ou à discriminants) ne reçoit aucune valeur implicite ; de même un composant tableau d'un
  record et un tableau alloué (`new A`). c37208a (« ARR ») en dépend.
- **Proposition** :
  1. `CODE_INIT_IMPLICITE_TABLEAU (type tableau contraint, variable @données, variable longueur en octets)` :
     boucle à l'exécution sur les composants, `__INTn` (courant) jusqu'à `__INTn_F` (fin) ; pas = taille du
     composant **comme dans TYPES_DECLS** (`CD_IMPL_SIZE` arrondi à l'octet, sinon `<record>.size`), donc le même
     que l'indexation ; toutes dimensions confondues (le bloc de données est contigu) ;
  2. composant record : `INIT_RECORD_A (type, variable @record)`, extrait du corps du lot 25 : discriminants de la
     contrainte (valeur élaborée d'un sous-type nommé, `CODE_VALEUR_DISCRIMINANT`) ou par défaut, contrôlés, puis
     `CODE_INIT_IMPLICITE` ; le composant record d'un record passe désormais par la même procédure ;
  3. composant tableau contraint de taille statique : récursion (tableau de tableaux) ;
  4. `A_INIT_IMPLICITE_TYPE (type)` : record ou tableau contraint qui reçoit des valeurs implicites ; tableaux de
     records **dynamiques** exclus (pas statique inconnu ; TROU par ailleurs) ;
  5. sites : déclaration d'un tableau sans valeur initiale (après l'allocation, longueur `SIZ__ / 8`), composant
     tableau de taille statique d'un record (`INIT_UN`), allocateur `new A` d'un tableau contraint.
- **Hors lot** : composants d'accès (valeur `null`, LRM 3.2.1) d'un record ou d'un tableau, que rien n'écrit
  explicitement aujourd'hui ; ils valent `null` quand la mémoire est neuve, ce qui n'est pas garanti sur la co-pile.
- Témoin `defarr1` (tableau de records à défauts, à discriminants par défaut, de sous-type contraint dynamique,
  tableau de tableaux, deux dimensions, bornes dynamiques, composant tableau d'un record, `new A`).

**Fait (lot 26)** : comme proposé. T1m 761 → 762, T2 764 → 765, 0 perdu (c48004e). Un premier état produisait des
boucles vides pour les tableaux de records **représentés** (`TREE` de TLALOC : `LISTE_A_INIT` du lot 25 ne regardait
pas la clause de représentation, contrairement à `INIT_UN`) ; corrigé avant validation, en prenant le même critère
(`A_INIT_IMPLICITE_TYPE`) dans les deux. Effet sur le code engendré de TLALOC : +7 Ko.

### Lots 27 et 28 — tableaux de records dynamiques

- **Constat** : `PROCESS_CONSTRAINED_ARRAY_TYPE_SPEC` lève un TROU dès que le composant est un record dynamique
  (9 tests : c37213c/d/g/h, c37215c/d/g/h, c45264b). Formes rencontrées : `ARRAY (1 .. 5) OF CONS (1)`,
  `… OF CONS (IDENT_INT (0))` (composant contraint), `… OF CONS` (composant non contraint d'un type à
  discriminants par défaut, donc **mutable**), et c45264b (égalité de tableaux de `REC` à défauts). Beaucoup de ces
  tests vérifient surtout **quand** les contraintes sont évaluées et contrôlées.
- **Fait utile** : un objet dynamique est **auto-relatif** (OFS des descripteurs relatifs à l'objet) ; une copie
  octet à octet d'un objet initialisé est donc un objet valide, à n'importe quelle adresse.
- **Moment des contrôles** (lu dans les tests, conforme à LRM 3.6.1 et 3.7.2) :
  - composant **contraint** : la contrainte est élaborée et contrôlée avec le **type** tableau (c37213c attend
    `CONSTRAINT_ERROR` à la déclaration du type) ;
  - composant **non contraint** : rien n'est contrôlé au type (c37215d : « CONSTRAINT CHECKED TOO SOON ») ; les
    discriminants par défaut sont contrôlés à la création de **l'objet**.
- **Décisions de l'utilisateur (25 novembre)** : gabarit alloué une fois puis recopié ; deux lots (27 : élaboration,
  objets, indexation ; 28 : égalité, agrégats). Question posée sur la co-pile : le gabarit est alloué pendant
  l'élaboration du type, dans la région du cadre qui déclare le type, et rendu par l'`UNLINKR` de ce cadre, donc à la
  fin de vie du type ; seuls les cadres qui sortent par `UNLINK` (fonctions à résultat tableau ou record dynamique,
  blocs traversés par un `return`) le gardent jusqu'à la sortie de l'appelant, comme leurs autres données locales.

**Lot 27** :
1. *élaboration du type tableau* (`TYPES_DECLS`) : composant contraint → gabarit fabriqué par
   `CODE_OBJET_DYNAMIQUE` (contrainte élaborée et contrôlée ici), adresse dans `_GABARIT` du patron du type, pas
   `_COMP_SIZ` = 8 × `__TAILLE` ; composant non contraint → pas = taille **maximale** (`CODE_TAILLE_MAX`), sans
   gabarit ; le chemin dynamique existant calcule ensuite `SIZ__` ;
2. `CODE_TAILLE_MAX` est sortie de `CODE_OBJET_DYNAMIQUE` (procédure partagée) ; ses descripteurs sont évalués avec
   `BORNER` : un intervalle non vide est **ramené** dans le sous-type d'indice au lieu de lever. Le maximum porte
   ainsi sur les valeurs légales, et le contrôle réel est fait sur les discriminants effectifs. Cela corrige aussi
   les objets non contraints existants, dont le calcul du maximum pouvait lever pour une combinaison de bornes
   qu'aucune valeur légale n'atteint ;
3. *objet tableau* déclaré sans valeur initiale et *allocateur* `new A` : chaque composant reçoit une copie du
   gabarit (`BLKMOV` du pas entier ; pour un composant non contraint, gabarit aux défauts fabriqué et contrôlé à
   la création de l'objet), puis ses valeurs implicites (`CODE_INIT_IMPLICITE_TABLEAU` généralisé : paramètres
   `PAS_VAR`, `GAB_VAR`) ;
4. *indexation et sélection* `A (I).C` : inchangées (le pas est lu dans l'info) ; *affectation* `A (I) := X` :
   `CODE_COPIE_RECORD_DYNAMIQUE` (longueur `__TAILLE` de la source, contrôle des discriminants sauf composant
   mutable) ; copie de tableau entier `B := A` : `BLKMOV` de `SIZ / 8`, juste (objets auto-relatifs) ;
5. égalité et agrégats de tels tableaux : TROU explicite (« lot 28 ») au lieu d'un code faux.
- **Écart connu** : pour un composant non contraint, les expressions par défaut des **discriminants** sont évaluées
  une fois par objet (gabarit), non une fois par composant ; seul un défaut à effet de bord peut le révéler. Les
  valeurs par défaut des autres composants sont bien évaluées pour chaque composant.
- Témoins `tabdyn1` (objets, indexation, sélection, affectation, contrôle, allocateur) et `tabdyn2` (moment des
  contrôles : type, objet).

**Fait (lot 27)** : T1m 762, T2 765, 0 perdu, aucun verdict changé ; les 9 tests visés s'arrêtent au TROU « lot 28 ».

**Lot 28** :
1. *égalité* : nombres de composants égaux, puis `CODE_RECORD_EQUALITY` composant par composant (opérandes déjà
   en cellules : paramètres `A_CELL`, `B_CELL`), au pas lu dans l'info de l'opérande gauche, arrêt au premier
   composant différent ;
2. *agrégats* (`CODE_AGREGAT_TABLEAU_DYNAMIQUE`, une dimension) : composants rendus valides d'abord (gabarit pour
   un composant contraint, `__MUTABLE := 1` sinon), puis valeur de chaque composant comme par affectation, avec
   contrôle ; `others` d'abord ; agrégat nommé sans `others` : bornes propres, glissement, longueurs égales ;
   positionnel : longueur égale ; sites : affectation et valeur initiale (bornes et pas de l'info du type),
   opérande (contexte contraint) ;
3. écarts connus : avec `others` et des choix nommés, l'expression de `others` est aussi évaluée pour les
   composants nommés ; le gabarit d'un composant contraint est refabriqué à chaque agrégat.
- Témoin `tabdyn3` (égalité de tableaux contraints et mutables, agrégats nommés, positionnels, `others`,
  glissement, contrôles de longueur et de discriminant).
- **Fait (lot 28)** : T1m 762 → 763, T2 765 → 766 (c45264b), 0 perdu. Les 8 autres tests (c37213c/d/g/h, c37215c/d/g/h)
  s'arrêtent maintenant à `CHAMPS_REGULIERS` : composant record dynamique **dans un record**
  (`TYPE NREC IS RECORD C1 : CONS (1); END RECORD`), famille suivante.

### Lots 31 et suivants — composant record dynamique dans un record (`CHAMPS_REGULIERS`)

*Renumérotation : le lot 29 a été la concaténation hors ligne (note `conception_taille_concatenation.md`), le lot 30 les bornes et longueurs des tableaux. Les lots 29, 30, 31 proposés ci-dessous sont devenus les lots 31 et 32 (section « Lot 31 » plus bas).*

**Constat** (17 TROU « CHAMPS_REGULIERS : offset non statique » au lot 28). `CODE_RECORD_DECL` (TYPES_DECLS) range
le descripteur d'un composant **tableau** dépendant d'un discriminant (`EST_COMPOSANT_DYNAMIQUE`). En revanche, tout
autre composant de taille non statique arrête la disposition. Formes relevées dans les tests :
- A. **composant record dynamique contraint par un discriminant englobant** : `C : REC2 (D)` (c32114a),
  `D : REC (C)` (c48008a, c48009b), `R : VRTYPE (D)` (c61010a) ;
- B. **composant record dynamique non contraint, donc mutable** : `C : REC` (c32114a), `A, B : VARSTR` (c45272a) ;
- C. **composant record dynamique à contrainte fixe** : `C1 : CONS (1)` (c37213c/d/g/h, c37215c/d/g/h, avec
  `TYPE NREC IS NEW CONS (1)`) ;
- D. composant tableau à bornes non statiques sans discriminant (`ARR (2 .. C)` où `C` est un discriminant : déjà
  couvert ; reste à classer : c37009a, c43103a, c43204e, c52008b) — à recenser au début du lot.

**Principe.** Un composant record dynamique devient un **composant dynamique de l'option B**, comme un tableau
dépendant d'un discriminant :
1. *disposition* : dans la partie statique, un **descripteur de composant record** `OFS | TAILLE` (8 octets, aligné
   sur 4) ; l'objet composant, **auto-relatif**, est placé dans la zone dynamique à `objet + OFS`, aligné sur 8.
   Le record englobant devient dynamique (`EST_RECORD_DYNAMIQUE` : nouveau cas dans `EST_COMPOSANT_DYNAMIQUE`) ;
2. *taille* : `CODE_INIT_DESCRIPTEURS` traite ce composant comme les autres. OFS est le cumul courant. La taille
   est celle d'un objet composant fabriqué **en place** : discriminants (forme A, évalués avec l'objet englobant
   comme objet courant ; forme C, constantes ; forme B, défauts), puis ses propres descripteurs, par un appel
   récursif de `CODE_INIT_DESCRIPTEURS` sur l'adresse `objet + OFS`. Pour la forme B, la taille réservée est la
   **taille maximale** (`CODE_TAILLE_MAX`, bornes ramenées) et `__MUTABLE` vaut 1 dans le composant ;
3. *taille maximale de l'englobant* : `CODE_TAILLE_MAX` s'applique sans changement (il appelle
   `CODE_INIT_DESCRIPTEURS`, désormais récursif) ;
4. *accès* `R.C`, `R.C.X` : adresse = `objet + OFS` lu dans le descripteur (variante de `DESC_VERS_DONNEES`, sans
   doublet) ; ensuite les chemins des records dynamiques s'appliquent tels quels ;
5. *copie, égalité, agrégats de l'englobant* : la copie par `__TAILLE` reste juste (auto-relatif). L'égalité
   (`CMP_CHAMP`) compare le composant par l'égalité de records du lot 24 (récursion), pas par octets. Un agrégat de
   l'englobant écrit le composant comme une affectation de record dynamique (`CODE_AGGREGATE` ou
   `CODE_COPIE_RECORD_DYNAMIQUE` à `objet + OFS`), après avoir posé le composant ;
6. *affectation du composant* `R.C := X` : contrôle des discriminants (forme A ou C) ou composant mutable (forme
   B), comme pour un élément de tableau (lot 27) ;
7. *valeurs implicites* (lots 25 et 26) : `INIT_UN` reçoit l'adresse du composant par le descripteur au lieu de
   `LIVA`.

**Découpage proposé**, chaque lot validé complètement :
- lot 29 : formes A et C (contraintes), disposition, taille, accès, valeurs implicites, copie ;
- lot 30 : égalité et agrégats de l'englobant, affectation contrôlée du composant ;
- lot 31 : forme B (composant mutable, taille maximale) et forme D après recensement.

**Questions de validation.** (a) Le descripteur de composant record (OFS et taille dans la partie statique,
composant en zone dynamique) convient-il, plutôt qu'une allocation séparée du composant (écartée comme l'option
C) ? (b) Le découpage en trois lots convient-il ?

**Clauses de représentation et données cachées (remarque de l'utilisateur, 25 novembre au soir).**
- *État* : depuis l'étape 1, l'option B met des informations **propres à chaque objet** dans ses données :
  `__TAILLE`, `__MUTABLE` et un descripteur par composant dynamique (`SIZ | COMP_SIZ | FST_1 | LST_1 | OFS`).
  Elles dépendent des discriminants de l'objet, donc le patron du type ne peut pas les porter. Le patron
  (`use__info`, `SIZ__`, et `_GABARIT` du lot 27) reste séparé. Le descripteur proposé ci-dessus (`OFS | TAILLE`) est
  de même nature : il s'ajoute aux données de l'objet, pas au patron.
- *Interaction aujourd'hui* : un record **représenté** part dans `CODE_REPRESENTED_RECORD_DECL` avant tout traitement
  de l'option B ; les deux chemins sont disjoints. Un record représenté reste statique, donc il peut être composant
  d'un record dynamique sans conflit. Le cas d'une clause de représentation (ou de `'SIZE`) **sur un record qui
  serait dynamique** n'est pas traité explicitement : à vérifier en tête du lot 29.
- *Proposition* : refuser clairement, comme restriction d'implémentation (LRM 13.1), une clause de représentation ou
  de taille sur un record à composants dépendant des discriminants. Ainsi, aucune clause ne voit les données
  cachées. *Correction (remarque de l'utilisateur)* : la séparation n'impose pas le recalcul. Le
  recalcul à partir des discriminants est le choix de GNAT. Le modèle du doublet (pointeur vers le patron,
  pointeur vers les données), celui des tableaux de TLALOC et d'Ada/Ed (thèse de J.-P. Rosen), sépare nettement le
  patron des données : un patron par sous-type contraint élaboré, ou par objet, transporté avec l'adresse des
  données. Son coût ici : un record dynamique devrait circuler en doublet partout où son patron n'est pas connu
  statiquement (paramètres, valeurs d'accès, composants de tableau ou de record) ; un objet mutable changerait de
  patron à l'affectation ; un tableau de records mutables demanderait un patron par composant. Le bloc tas de Q1b
  (`[info][données]`, valeur d'accès = @données) en est déjà une forme. **Décision (25 novembre)** : ne pas
  remettre en cause ce qui marche maintenant, mais réexaminer à terme la représentation des composites
  (données cachées contre patrons séparés), notamment avec les clauses de représentation.
- *Question (c), réponse de l'utilisateur* : pas de clauses de représentation générales pour l'instant, seulement ce
  qu'il faut pour TLALOC (`TREE`) ; garder la question à l'esprit. En Ada 83, une clause de composant donne une
  position et un intervalle de bits **statiques** (LRM 13.4) : un composant de taille variable ne peut guère en
  recevoir. Une clause sur les autres composants reste légale, mais LRM 13.1 permet de refuser ce que
  l'implémentation ne traite pas simplement. Sans effet sur les lots 29 à 31 : les records représentés suivent un
  chemin séparé et restent statiques.

**Validé (25 novembre au soir)** : découpage en trois lots. Le premier, devenu le lot 31, a absorbé le second (voir ci-dessous).

### Lot 31 — composant record dynamique contraint (formes A et C)

**Recensement** (26 novembre, compilateur instrumenté, 17 TROU `CHAMPS_REGULIERS`) :
- composant contraint, 10 tests :
  - contraint par un discriminant englobant : c43103a, c48008a, c48009b, c52008b, c61010a ;
  - contrainte fixe : c37213c/g, c37215c/g, c37009a (ce dernier a aussi un composant mutable) ;
- composant mutable (`C : REC`), 6 tests : c32114a, c37213d/h, c37215d/h, c45272a ;
- composant tableau de taille non statique sans discriminant (forme D) : c43204e seul.

**Mécanisme retenu** (précision de la note, signalée à l'utilisateur) :
1. *taille, avant l'allocation* : `CODE_INIT_DESCRIPTEURS` (procédure locale `UN_RECORD`) fabrique une partie
   statique **temporaire** du composant dans le cadre. Il y pose les discriminants de la contrainte (l'englobant
   reste l'objet courant ; contrôle de gamme du sous-type du discriminant) et s'appelle récursivement. Il écrit
   ensuite `OFS` (déplacement courant) et `TAILLE` (`__TAILLE` du composant) dans le descripteur ;
2. *pose en place, après l'allocation* : `CODE_POSER_COMPOSANTS_RECORDS` pose chaque composant à `objet + OFS`
   (discriminants, descripteurs, `__MUTABLE = 0`, récursion). Les expressions de contrainte sont réévaluées sans
   effet de bord : un discriminant englobant y figure seul (LRM 3.7.1), le reste est une valeur élaborée au type
   (`CODE_VALEUR_DISCRIMINANT`). Cette double évaluation a été préférée à une liste de temporaires à recopier ;
3. *accès* : `CODE_SELECTED` rend `@descripteur + [OFS] − offset` (`DESC_REC_VERS_OBJET`) ; tout ce qui suit voit
   un objet record dynamique ordinaire ;
4. *contrainte fixe* : contrôlée à l'élaboration du type englobant par un objet d'essai (`CODE_OBJET_DYNAMIQUE`,
   puis `DROP`) ;
5. *valeurs implicites* : défaut du composant par affectation, sinon ses propres valeurs implicites ;
6. *égalité* : récursive (`CODE_RECORD_EQUALITY` sur cellules, lot 28) ; *agrégats* et *affectation* `R.B := X` :
   comme une affectation de record dynamique, discriminants contrôlés (`CODE_AGGREGATE`,
   `CODE_COPIE_RECORD_DYNAMIQUE`).

**Défauts voisins corrigés** : `TYPE N IS NEW R (C)` (patron aliasé sur lui-même, `RACINE_DERIVEE` ; alias de
`__TAILLE` et `__MUTABLE`) ; vue complète dans `DESTINATION_SELECTED` (composant de type privé) ; actuel sélecté de
sous-type record dynamique contraint (`SELARG`).

**Fait (lot 31)** : T1m 765 → 769 (c43103a, c48008a, plus c34006f et c64106c), 0 perdu, TROU 130 → 120 ; T2 :
768 → 772, mêmes gains, 0 perdu ; point fixe ; T2 grossit de 79 Ko (code source seul : mêmes sources compilées par le compilateur du
lot 30, même taille). Témoins `recdyn1`, `recdyn2`, `recdyn3`. Les autres tests de la famille avancent jusqu'à
d'autres défauts :
- c37213c/g, c37215c/g : moment d'évaluation d'une borne non discriminante (`MY_ARR (D3 .. F1)`, F1 non évalué
  à l'élaboration du type) ;
- c48009b : contrôle du discriminant d'un allocateur qualifié statique (`NEW TB'(A => 0, …)`) ;
- c61010a : `in out` scalaire de type privé ;
- c52008b : tableau de records dynamiques comme composant dynamique d'un record (`_AR_REC1._FST_1` introuvable).

Les lots 32 à 34 ont traité la forme B, puis le reste de la famille, sauf la forme D (c43204e) : sections suivantes.

### Lot 32 — composant record dynamique mutable (forme B) ; composants FLOAT

- *Taille* : la place réservée est la taille **maximale** (`CODE_TAILLE_MAX`, bornes ramenées). Rien n'est évalué ni
  contrôlé avant l'allocation.
- *Pose en place* : discriminants **par défaut**, évalués une fois par objet et contrôlés, puis descripteurs
  contrôlés : CONSTRAINT_ERROR à la création de l'objet, pas au type (c37215d). `__MUTABLE = 1` dans l'objet
  composant.
- *Affectation* `R.C := X` et agrégats : destination mutable, discriminants libres (`CODE_COPIE_RECORD_DYNAMIQUE`
  lit `__MUTABLE`).
- `R.C'CONSTRAINED` : lu dans l'objet composant (`CODE_CONSTRAINED`, préfixe `DN_COMPONENT_ID`). Approximation
  connue : le composant d'une constante devrait rendre TRUE.
- **Défaut préexistant corrigé** : un composant `FLOAT` d'un record recevait 4 octets alors que `FLOAT` est porté en
  double ; le champ suivant écrasait la moitié haute (c37009a). `STATIC_TYPE_SIZE_BITS` rend 64 pour `DN_FLOAT`,
  comme `COMP_SIZE_BITS` pour les tableaux. `FLOAT'SIZE` reste 32.
- Fait : T1m 769 → 774, T2 772 → 777 (c32114a, c34006l, c34007u, c37009a, c45272a), 0 perdu ; témoin `recdyn4`.

### Lot 33 — sous-types de records (frontal), discriminants hérités, `'CONSTRAINED` étendu

- **Frontal** (`idl-sem_phase-nod_walk.adb`, `DN_SUBTYPE_DECL`). La modification V.MORIN du 18/6/2025 posait
  `XD_SOURCE_NAME := SOURCE_NAME` sur le TYPE_SPEC de toute déclaration de sous-type. Pour `SUBTYPE S IS R` (sans
  contrainte), ce TYPE_SPEC est le nœud **même** de `R`, partagé : `R` était renommé `S`. D'où NOT VISIBLE BY
  SELECTION sur ses composants (c37206a, c37404a/b) et un mauvais nom de patron dans l'expanseur (c37213d). On ne
  renomme plus qu'un nœud nouveau, et pour un RECORD seulement. Pour un tableau ou un scalaire, l'expanseur nomme
  le patron du sous-type d'après ce nom, notamment dans une instance : cc3224a cassait avec une restriction
  générale. **Le fichier est en CRLF** : toute retouche doit les conserver (sinon le patch fait 3 000 lignes).
- `types_decls`, INSERE_LES_DISCRIMINANTS et TRAITER_LES_DISCRIMINANTS : `SM_DISCRIMINANT_S` du TYPE_SPEC au lieu de
  `AS_DSCRMT_DECL_S` de la déclaration, donc les discriminants hérités de `TYPE D IS NEW R` sont compris.
- `CODE_CONSTRAINED` : préfixe `P.ALL` → TRUE (LRM 4.8) ; préfixe `A (I)` → `__MUTABLE xor 1` d'un élément dynamique,
  FALSE pour un élément statique à discriminants par défaut, TRUE sinon. CODE_ATTRIBUTE aiguille `A (I)'CONSTRAINED`
  avant la garde « préfixe indexé (D10) ».
- Fait : T1m 774 → 780, T2 777 → 783 (c37215b, c37215d, c37404a, c37404b, c74203a, cc3236a), 0 perdu ;
  témoin `sub2`.

### Lot 34 — élaboration au type, variantes absentes, égalité à variantes, affectation contrôlée

1. *Bornes sans discriminant* (LRM 3.7, 3.6.1). Dans `C : T (F (5) .. D)`, la borne `F (5)` est évaluée une fois, à
   l'élaboration du record, et rangée dans `<record>.__BF_C` / `__BL_C`. Prédicat `BORNE_ELABOREE`, émission
   `ELABORER_BORNES` (CODE_RECORD_DECL, seulement si `SM_DERIVED = TREE_VOID`), lecture `BORNE_DISCR_OU_TYPE`
   (CODE_INIT_DESCRIPTEURS). Un dérivé lit les cellules de son parent (`RACINE_DISPOSITION` suit `SM_DERIVED`).
2. *Contraintes sans discriminant d'un composant record* : `C : R (D, F (3))`, l'expression est rangée dans
   `__DC_C_<discr>` (`DISCR_ELABORE` : expression non littérale, sans discriminant, d'une contrainte
   non élaborée au type, `MARQUE_ALIGNEMENT /= 1`). Lue par POSER_DISCRIMINANTS_COMPOSANT et INIT_RECORD_A (paramètres `COMP_ID`, `OWNER`).
   Pas de contrôle de gamme au type : il reste fait à la création de l'objet.
3. *Compatibilité à l'élaboration* (LRM 3.7.2) : `SUBTYPE S IS CC (1)` et `TYPE AC IS ACCESS CC (1)` d'un record
   dynamique construisent un objet d'essai (`CODE_OBJET_DYNAMIQUE` puis `DROP`).
4. *Variantes absentes* (LRM 3.7.3) : `CODE_TEST_VARIANTE` (choix statiques ; `others` = aucun choix des autres
   variantes). CODE_INIT_DESCRIPTEURS émet une voie active contrôlée et une voie inactive aux bornes ramenées
   (`BORNER_COURANT`) ; CODE_POSER_COMPOSANTS_RECORDS ne pose que la variante active. Les gabarits de tableaux de
   records dynamiques reçoivent les valeurs implicites (`CODE_OBJET_DYNAMIQUE (…, INITIALISER => TRUE)`, trois
   sites ; évaluées une fois par gabarit et non par composant, écart connu).
5. *Égalité* (LRM 4.5.2) : la disposition additive laisse des zones mortes, donc pas de BLKCMP global en présence de
   variantes. Tableau de records à variantes : élément par élément (`RECORD_A_VARIANTES`). Record sans variantes à
   composant à variantes : voie champ par champ (`CHAMP_A_VARIANTES`). Champ record à variantes : récursion sur
   cellules (COMPARER.CHAMP, EMIT_FIELD_CMP), au lieu de PROGRAM_ERROR.
6. *Affectation d'un record statique à discriminants dont la destination est contrainte* (LRM 5.2 ; sous-type
   contraint, objet désigné, type sans défauts) : `RECORD_CONTROLE`, `COPIE_RECORD_CONTROLEE` (INSTRUCTIONS) ;
   discriminants comparés avant toute écriture, agrégat construit dans un temporaire de cadre, puis BLKMOV.
7. `A_INIT_IMPLICITE` (LISTE_A_INIT) compte un composant record dynamique dont la base a des valeurs implicites.

Fait : T1m 780 → 795 (c37010b, c37206a, c37213b/c/d/f/g/h, c37215c/f/g/h, c52008a, c52009a/b), T2 783 → 798 (mêmes gains) ;
0 perdu ; TROU 114 → 114 ; point fixe (T2 : 8 617 968 octets, +105 Ko) ; témoin `elabd1`.

**Restes de la famille** :
- c52008b : tableau dynamique de records dynamiques en composant (`_AR_REC1._FST_1` introuvable) ;
- c37213a/e, c37215a/e : égalité dont un opérande est un agrégat de record dynamique (TROU « opérande agrégat
  taille non statique ») ;
- c37208a, c45264a ; c43204e (forme D, dette D6) ; c48009b (allocateur qualifié statique) ; c61010a (`in out`
  scalaire privé).
