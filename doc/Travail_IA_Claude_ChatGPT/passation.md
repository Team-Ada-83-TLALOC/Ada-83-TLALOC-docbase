# Passation — expanseur TLALOC, campagne ACVC

*26 novembre 2026. État : le dépôt GitHub contient les lots 1 à 19 (commit `51cb312b`, 714 PASSED sur T2). Les lots 20 à 23 ont été appliqués par l'utilisateur (753 sur T2, vérifié de son côté). Les lots 24 à 28 ont été appliqués par l'utilisateur. Le lot 29 (concaténation hors ligne) a été appliqué par l'utilisateur. Les **lots 30 et 31** (26 novembre) sont livrés et restent à appliquer **dans l'ordre** : `lot30.patch` relatif à l'état du lot 29 (il change `bin/_standrd.adb` : **régénérer `bin/ADA__LIB`**), puis `lot31.patch` (expanseur seul). Documents `lotNN_blocs.md` ; témoins `bornes1`, `recdyn1`, `recdyn2`, `recdyn3`. Chiffres : **769 PASSED** sur T1m, **772** sur T2 ; T2 fait 8,49 Mo. Point de départ de la campagne : 415 PASSED.*

## 0. Pour reprendre dans une nouvelle session

1. Lire cette passation, puis `claude/outils/scripts_session.md` et `claude/temoins.md`.
2. Remonter l'environnement (section 3) : clone à jour, T1m par `rebuild_t1m.sh`, campagnes T1m et T2 avec `prepare` frais (`--t1` compris si l'on veut les piles des plantages). Le 25 novembre, le remontage complet (apt, clone, scripts, T1m, autoracine, deux campagnes) a pris environ 45 min, dont 12 pour T1m et 25 pour T2.
3. Vérifier 769 / 772 (lots 20 à 31 appliqués ; 765 / 768 jusqu'au lot 30) et les témoins ; T2 doit faire environ 8,5 Mo.
4. Reprendre aux directions de la section 6. **Décision de l'utilisateur (25 novembre)** : achever d'abord les records dynamiques (option B), et laisser les génériques pour la fin, peut-être pour une autre session, car c'est la partie la plus délicate. Énumération dérivée faite (lot 18) ; copie des paramètres faite (lot 17) sauf pour les génériques. Restent aussi c41328a, `"="` passé à une instanciation générique, et la note sur le modèle d'exécution des génériques (cause 2 de la famille CD_LEVEL).

## 1. Le travail en cours

**Objectif.** Compléter, fiabiliser et améliorer l'expanseur, hors tasking, en corrigeant les échecs de la campagne ACVC 1.11 (tests C).

**Lots livrés, dans l'ordre :**
1. corrections d'agrégats ;
2. discriminants, option B, étapes 1 à 3 ;
3. accès contraints (`DN_CONSTRAINED_ACCESS`) ;
4. accès à tableau non contraint (Q1b, en-tête de bornes) ;
5. « petits morceaux » (appartenance non scalaire, déréférences implicites, agrégats en paramètre) ;
6. contraintes élaborées une seule fois (point 2, étapes 1 et 2) ;
7. **littéraux réels basés et soulignés**. `FLOAT_IO.GET` depuis une chaîne, dans `bin/text_io.adb`, accepte :
   - les bases 2 à 16, avec `#` ou `:` comme délimiteur ;
   - les chiffres étendus ;
   - les soulignés, dans la mantisse et dans l'exposant ;
   - un exposant appliqué à la base.

   Le lot corrige aussi `LONG_INTEGER'FIRST` dans `TARGET_CODE.LEX.CLASSIFY`, par un cumul négatif.
8. **`V_SUB` à opérandes égaux** (arithmétique universelle, `idl-sem_phase-univ_ops.adb`). L'égalité de records `VECTOR` comparait aussi les chiffres non initialisés au-delà de `L`, puis la boucle soustrayait `A` du zéro. Ce défaut latent du source n'apparaissait qu'avec T2, selon le contenu résiduel de la pile : c'était la cause de c44003d. Le lot branche aussi `SYMBOLS.DUMP_MAP` sous `CODE /MAP` (carte des symboles de TARGET_CODE, outil de diagnostic de T2).
9. **Constantes différées** : `CD_LEVEL` et `CD_COMPILED` sont recopiés sur `SM_FIRST` à la fin de `CODE_VC_NAME`, pour toutes les sortes de type. La recopie propre à `COMPILE_RECORD_VAR` est retirée.
10. **Vue pleine des types privés** dans `OPER_SIZ_CHAR`, `LOAD_MEM` (deux boucles) et `STORE` : `FULL_TYPE_VIEW` remplace les boucles sur `SM_TYPE_SPEC`, qui donnaient `DN_VOID` pour un type privé dérivé hors de son paquetage.
11. **Appels de sous-programmes dérivés** : `SUBPROGRAM_ORIGIN` remonte aussi `DN_DERIVED_SUBPROG` (vers `SM_DERIVABLE`), donc on appelle le parent. Garde `TROU` en cas de changement de représentation (LRM 13.6), aujourd'hui impossible à exercer. Note `conception_sous_programmes_derives.md`.
12. **`"/="` implicite d'un `"="` utilisateur** (`DN_IMPLICIT_NOT_EQ`) : nouvelle fonction `ORIGINE_EGALITE` ; `CODE_PROCEDURE_CALL` appelle le `"="` d'origine puis émet `LI 1`, `OUX`. Couvre les formes directe, dérivée, renommée et `P."/="`.
13. **Contrôle des paramètres `in`** : dans `CODE_RANGE_CHECK`, l'élision « piège n° 80 » ne s'applique plus au premier sous-type d'un type à intervalle propre (`TYPE INT IS RANGE 1 .. 100`). Ce sous-type partage son `XD_SOURCE_NAME` avec sa base anonyme, mais c'est lui que le nom désigne (`SM_TYPE_SPEC`).
14. **Vue pleine dans `CODE_SELECTED`** : un composant de type privé à vue pleine scalaire est chargé par valeur (fonction locale `DESIG_TYPE`). Dans `CODE_FUNCTION_CALL`, un opérateur dont l'origine est une **fonction** (`"+" RENAMES G`) passe par la voie d'appel normale au lieu du prédéfini homonyme.
15. **Instances de fonctions génériques** (note `conception_enveloppes_generiques.md`) : l'enveloppe rapatrie le résultat scalaire ou d'accès du modèle partagé, après `DROP` de `GFP` si le modèle n'a pas de paramètre déclaré. Point fixe atteint sur les deux chaînes (fasmg et TARGET_CODE), vérifié le 24 novembre après élimination d'un artefact (voir la section 4).

16. **Symboles introuvables et voisins** (`lot16_blocs.md`, sept corrections) :
   - agrégat affecté à un formel tableau (`ARR := (ARR'RANGE => 10)`) : `@données` lues dans le doublet (famille c64109) ;
   - `ARR'FIRST` d'un formel de sous-type contraint dynamique : voie du doublet, plus `ARR__u` ;
   - `SUBTYPE STR IS STRING;` : patron `_STR` émis par `CODE_UNCONSTRAINED_ARRAY_DECL (…, MARQUER => FALSE)`, sans écraser `CD_LEVEL` de la base partagée (famille c36205) ;
   - sous-type d'accès contraint : patron complet (`use__info`, `SIZ__`, `DESIG__u`) ;
   - actuel `in` de forme `X.ALL` : `CODE_EXP` au lieu de `CODE_SELECTED` ;
   - `P.ALL := C` (tableau contraint nommé, source non agrégat) : BLKMOV ;
   - `T'FIRST` d'un type dérivé à contrainte dynamique : patron `_T._FST_n` (tableau), `_T.FST` (entier), `TROU` explicite pour l'énumération.

17. **Scalaires et accès `out` / `in out` par copie, côté appelant** (note `conception_copie_parametres.md`) : `CODE_PROCEDURE_CALL` range l'adresse de l'actuel dans `__CA<n>`, copie sa valeur dans `__CP<n>` (contrôlée contre le formel pour `in out`), passe `@__CP<n>`, puis après le `CALL` contrôle la valeur contre le sous-type de l'actuel et la recopie. Génériques, actuels convertis, renommages exclus. Corrige aussi l'**égalité des records à trous d'alignement** (`CODE_RECORD_EQUALITY`, `TROUS_DE_REMPLISSAGE`) : le `BLKCMP` total comparait un remplissage non initialisé ; défaut latent révélé par le changement d'occupation de la pile (c41301a).

18. **Énumération dérivée contrainte** (note `conception_derives_contraints.md`) : table des littéraux dans `_T__base` (règle de `TYPE_INFO_STR`, limitée aux énumérations), `_T` patron de sous-type ; `CODE_IMAGE` passe par `TYPE_INFO_STR`. Et `'BASE'FIRST` / `'BASE'LAST` suivent la base dans `NORMAL_FIRST_LAST`.

19. **`INTEGER` premier type entier de STANDARD** (`bin/_standrd.ads`, commentaire en tête des types entiers). `PRE_FCNS` prend le premier entier vu comme type de l'exposant de `"**"` et de l'opérande entier des `*`, `/` de fixes ; avec `SHORT_INTEGER` en tête, `INT ** N` était rejeté (82 « DESACCORD DE TYPE »). Plus : `**` flottant à exposant négatif = `1.0 / (A ** (-N))` dans l'expanseur (`FEXP` suppose `N >= 0` et bouclait 2**64 fois) ; `INTEGER_IMAGE` de `_standrd.adb` en `LONG_INTEGER` (l'image de `LONG_INTEGER` au-delà de 2**31 rendait 0, y compris dans T2, d'où des constantes de fixes fausses).

20. **Conversion réel → entier arrondie** (LRM 4.6(7) ; `lot20_blocs.md`). `CODE_CONVERSION` (bloc `INTEGER_TARGET`) émet `CVTFIR` au lieu de `CVTFI`. `CVTFIR` existait déjà sur les trois cibles et sous fasmg : au plus proche, pair en cas d'égalité (x86-64 `cvtsd2si`, AArch64 `fcvtns`, RISC-V `fcvt.l.d rne`). Effet de bord : `FLOAT_IO.PUT` (version fichier) extrayait les chiffres par `INTEGER (VAL)` en comptant sur la troncature ; plancher explicite ajouté (`if NUM (DIGIT) > VAL then DIGIT := DIGIT - 1`). Recensement fait sur le code généré de TEXT_IO : 6 `CVTFI`, dont 2 seulement dépendaient de la troncature (les `FLOOR_POS` étaient déjà écrits pour l'arrondi). La conversion fixe → entier (`CVTXI`) arrondissait déjà.

21. **Attributs du modèle flottant** (LRM 3.5.7, 3.5.8 ; note `conception_attributs_flottants.md`, étapes A et B ; `lot21_blocs.md`). `'MANTISSA`, `'EMAX`, `'EPSILON`, `'SMALL`, `'LARGE`, `'SAFE_*` rendaient les valeurs machine IEEE ; ils suivent maintenant le modèle (B = ⌈D·log₂10⌉ + 1). `SAFE_EMAX` = 125 (`FLOAT`, IEEE simple) ou 1021 (`LONG_FLOAT`, IEEE double), choix validé par l'utilisateur. Le premier traitement couvre les types non formels : constantes de la compilation (`UTILS.MODELE_FLOTTANT`), réels en littéraux de base 2. Le second couvre les formels `DIGITS <>` : chaque bloc d'info flottant porte après `LST` les entiers `NB_DIGITS`, `MANTISSA`, `SAFE_EMAX`, `BASE_DIGITS` et `BASE_MANTISSA` (`EMIT_FLOAT_MODEL_INFO`, `FLOAT_USE_INFO` de `_standrd.adb`) ; le corps générique les lit par `T__u_ofs` et construit les réels par `FEXP`. Le frontal (`att_walk`) plie désormais les mêmes valeurs dans les contextes statiques, et ses `MACHINE_*` s'alignent sur ceux de l'expanseur.

22. **Conversion vers un type tableau non contraint** (LRM 4.6, AI83-00313 ; note `conception_conversion_tableaux.md` ; `lot22_blocs.md`). `CONTROLE_CONVERSION_TABLEAU` : identité sur l'@doublet de l'opérande ; contrôle des contraintes de composants, ajouté d'après le texte du LRM ; pour chaque dimension non nulle, bornes de l'opérande dans le sous-type d'indice de la cible. Sous-types de composants anonymes à bornes dynamiques : TROU explicite.

23. **Conversion vers un sous-type tableau contraint** (`lot23_blocs.md`). `CIBLE_CONTRAINTE` : composants, longueurs égales par dimension (sauf opérande et cible tous deux sans composant), puis nouveau doublet `{ données de l'opérande, _T.use__info }` dans deux cellules de cadre : glissement des bornes vers celles de la cible pour tout consommateur. Remplace l'identité du chantier C1.

24. **Égalité des records à variantes, statiques et dynamiques** (LRM 4.5.2 ; `lot24_blocs.md` ; section « Lot 24 » de `conception_records_discriminants.md`). `BORNES_CHOIX` lit les bornes statiques d'un choix (valeur, intervalle, sous-type) ; `TEST_CHOIX` teste un choix sur le discriminant gouvernant, pour les deux voies. Voie dynamique (option B) : discriminants, sortie si différents, puis composants et variante active seule, récursivement (`CMP_LISTE`). Voie statique : intervalles dans les choix, champ tableau contraint de taille statique par `BLKCMP`. Agrégats : `VARIANT_MATCHES` accepte les intervalles.

25. **Valeurs implicites des composants de record** (LRM 3.2.1, 3.7.2, 4.8 ; `lot25_blocs.md`). `CODE_INIT_IMPLICITE (type, variable contenant @données)` dans `DECLARATIONS`, appelé par la déclaration d'objet, par les allocateurs `new R` / `new R (N)` (statiques et dynamiques) et récursivement pour un composant record. Variante **choisie** seule, par une cascade à l'exécution sur le discriminant lu dans l'objet ; composant record : discriminants de la contrainte ou par défaut, puis ses propres valeurs implicites ; objet courant restauré en sortie ; `A_INIT_IMPLICITE` évite tout code inutile. T2 grossit de 75 Ko : les records de TLALOC à composants par défaut sont désormais initialisés.

26. **Valeurs implicites des composants de tableaux** (LRM 3.2.1, 4.8 ; `lot26_blocs.md`). `CODE_INIT_IMPLICITE_TABLEAU` : boucle à l'exécution sur les composants, au pas de `TYPES_DECLS` ; composant record par `INIT_RECORD_A` (discriminants de la contrainte ou par défaut, puis `CODE_INIT_IMPLICITE`), tableau de taille statique par récursion. Sites : tableau déclaré sans valeur initiale, composant tableau d'un record, `new A`. `A_INIT_IMPLICITE_TYPE` sert de critère unique (les records représentés, comme `TREE`, sont exclus).

27. **Tableaux de records dynamiques : élaboration, objets, indexation** (`lot27_blocs.md` ; note, section « Lots 27 et 28 »). Composant contraint : gabarit fabriqué avec le type tableau (contrainte contrôlée à ce moment), pas = sa taille ; composant non contraint : pas = taille maximale, gabarit aux défauts fabriqué et contrôlé à chaque objet. `CODE_TAILLE_MAX` sortie de `CODE_OBJET_DYNAMIQUE`, bornes ramenées dans le sous-type d'indice (`BORNER`) au lieu de lever. Objets et `new A` : copie du gabarit dans chaque composant. `A (I) := X` par `CODE_COPIE_RECORD_DYNAMIQUE`. Décisions de l'utilisateur : gabarit alloué une fois sur la co-pile (rendu avec le cadre du type), deux lots.

31. **Composant record dynamique contraint dans un record** (`CHAMPS_REGULIERS`, formes contraintes ; `lot31_blocs.md` ; note, section « Lot 31 »). Descripteur `OFS | TAILLE` dans la partie statique, objet composant auto-relatif à `objet + OFS`. Taille calculée avant l'allocation sur une partie statique temporaire du composant (`UN_RECORD` dans `CODE_INIT_DESCRIPTEURS`), composant posé en place après l'allocation (`CODE_POSER_COMPOSANTS_RECORDS`), adresse `@descripteur + [OFS] − offset` dans `CODE_SELECTED`. Contrainte fixe contrôlée à l'élaboration du type englobant. Égalité, agrégats, `R.B := X` et valeurs implicites compris. En chemin : `TYPE N IS NEW R (C)` (patron aliasé sur lui-même, `RACINE_DERIVEE`), vue complète dans `DESTINATION_SELECTED`, actuel sélecté de sous-type record dynamique contraint.

30. **Bornes et longueurs des tableaux initialisés ou affectés** (LRM 3.2.1, 5.2.1 ; `lot30_blocs.md`). `CODE_COPIE_TABLEAU` : la valeur est convertie au sous-type de l'objet (longueurs par dimension, sauf deux tableaux vides ; bornes de l'objet), à l'initialisation d'un objet contraint et à l'affectation d'un objet ou d'un formel tableau. Exclus (copie non contrôlée d'avant) : agrégats, agrégats qualifiés (bornes non fiables d'un agrégat vide multidimensionnel, c52103s perdu sur T2 au premier état) et composants tableau en ligne. Une variable non contrainte initialisée par un littéral reçoit sa copie (elle partageait les données du littéral). **Étiquettes fixes des primitives de STANDARD** : déclarées en tête du corps de `_standrd.adb`, avant tout corps (`WIDTH_L3`, `INTEGER_IMAGE_L4`, `ENUM_IMAGE_L5`, `INTEGER_VALUE_L6`, `INTEGER_POW_L7`, `CONCAT_STRING_L8`) ; elles ne dépendent plus du code des corps. Une primitive nouvelle s'ajoute en fin de liste.

29. **Concaténation hors ligne** (note `conception_taille_concatenation.md` ; `lot29_blocs.md`). Tout `&` à composants d'un octet appelle `STANDARD.CONCAT_STRING` (fin de `_standrd.adb`, étiquette écrite en dur dans `CONCATENATION_OPERATOR` ; fixe depuis le lot 30, `CONCAT_STRING_L8`). T2 : 16,1 → 8,3 Mo, fasmg de nouveau possible (19 passes, 124 s). Défaut révélé et corrigé : le patron d'un **sous-type énuméré** prend la disposition de `_ENUM_USE_INFO` (`FST`, `LST` en D à +4 / +8, images du type de base à +16 / +24, `PARENT__u` à +32) ; `ENUMERATION_IO.GET` lève `DATA_ERROR` hors du sous-type, `PUT` contrôle `ITEM` (ce3905c, ce3906d ne passaient que par chance).

28. **Tableaux de records dynamiques : égalité, agrégats** (`lot28_blocs.md`). Égalité composant par composant (`CODE_RECORD_EQUALITY` sur cellules) ; `CODE_AGREGAT_TABLEAU_DYNAMIQUE` (une dimension : composants rendus valides, puis valeur par affectation contrôlée ; glissement et longueurs).

Les lots 1 à 6 sont dans `6fc847e` ; les lots 7 à 15 dans `03525651` ; les lots 16 à 19 dans `51cb312b` ; les lots 20 à 23 appliqués par l'utilisateur le 25 novembre.

**Notes de conception du projet** (à lire avant de toucher à ces zones) :
- `claude/conception_records_discriminants.md` (option B) ;
- `claude/conception_acces_tableaux.md` (Q1b) ;
- `claude/conception_contraintes_elaborees.md` (point 2, avec son état) ;
- `claude/conception_enveloppes_generiques.md` (lot 15, appliqué) ;
- `claude/conception_sous_programmes_derives.md` (lots 11 et 12 faits ; défauts voisins listés, dont la correction du 24 novembre sur la « visibilité ») ;
- `claude/conception_cd_level.md` (direction 2 : tri ; cause 1 faite au lot 9 ; vue privée au lot 10 ; défauts suivants listés) ;
- `claude/conception_copie_parametres.md` (copie des scalaires `out` / `in out`, côté appelant : appliquée au lot 17, génériques exclus) ;
- `claude/conception_derives_contraints.md` (énumération dérivée contrainte, patron `_T__base` : appliquée au lot 18) ;
- `claude/conception_conversion_tableaux.md` (conversion vers un type tableau, LRM 4.6 : appliquée aux lots 22 et 23 ; restes listés) ;
- `claude/conception_attributs_flottants.md` (attributs du modèle flottant, LRM 3.5.7 et 3.5.8 : appliquée au lot 21 ; annexe : défaut des fonctions locales dans les génériques).

**Chiffres de référence après le lot 31** (PASSED sur 1 795 tests lancés) :

| Compilateur | Lot 6 | Lot 7 | Lot 9 | Lot 10 | Lot 12 | Lot 13 | Lot 14 | Lot 15 | Lot 16 | Lot 17 | Lot 18 | Lot 19 | Lot 20 | Lot 21 | Lot 22 | Lot 23 | Lot 24 | Lot 25 | Lot 26 | Lot 27 | Lot 28 | Lot 29 | Lot 30 | Lot 31 | TROU |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| T1m (TLALOC construit par gnat) | 592 | 598 | 601 | 602 | 611 | 614 | 622 | 635 | 668 | 672 | 678 | 711 | 722 | 745 | 747 | 750 | 755 | 761 | 762 | 762 | 763 | 763 | 765 | **769** | 120 |
| T2 (TLALOC compilé par lui-même) | 518 | 597 | 601 | 602 | 611 | — | — | 635 | 668 | 672 | 678 | 714 | 725 | 748 | 750 | 753 | 758 | 764 | 765 | 765 | 766 | 766 | 768 | **772** | 120 |

- Les lots 8 et 11 n'ont pas de colonne : ils sont inclus dans les validations T2 groupées.
- Les lots 13, 14 et 15 ont été mesurés un par un sur T1m, chacun sans perte. Leur validation T2 a été faite en une seule campagne, contre la référence du lot 12, avec des bases fraîches des deux côtés : 611 → 635, 0 perdu, verdicts T1m et T2 identiques.

**T1m et T2 donnent les mêmes PASSED** du lot 15 au lot 18. Depuis le lot 19, T2 en a 3 de plus (c45531o, c45531p, c45532o), voir ci-dessous. Les catégories d'échec diffèrent un peu (au lot 15 : 254 plantages sur T1m contre 248 sur T2, CODE_KO 71 contre 67), car un même test peut planter plus tôt sur l'un que sur l'autre.

- Lot 31 : 0 perdu ; gagnés c43103a, c48008a (visés), c34006f, c64106c sur T1m comme sur T2 ; TROU 130 → 120. Les autres tests de la famille avancent jusqu'à d'autres défauts (section 7). T2 grossit de 79 Ko, code source seul : les mêmes sources compilées par le compilateur du lot 30 donnent un exécutable de même taille.
- Lot 30 : 0 perdu ; gagnés c46044b, c52104y sur T1m comme sur T2. Le premier état perdait c52103s sur **T2 seulement** (agrégat qualifié vide à deux dimensions, bornes lues dans une mémoire non initialisée) : agrégats qualifiés exclus du contrôle. Second enseignement : les étiquettes en dur des primitives de STANDARD se décalaient dès qu'un corps précédent émettait une étiquette de plus ; corrigé à la racine (déclarations en tête du corps).
- Lot 29 : 0 perdu, 0 gagné. Le premier état perdait ce3905c (plantage) puis ce3906d : changement de la mémoire résiduelle, qui révélait le défaut des patrons de sous-types énumérés ; corrigé dans le lot. Leçon (de nouveau) : un changement d'occupation de la pile révèle des lectures non initialisées ; chercher la vraie cause avant d'accepter une perte.
- Lot 28 : 0 perdu ; gagné c45264b sur T1m comme sur T2. Les 8 autres tests visés (c37213c/d/g/h, c37215c/d/g/h) s'arrêtent à `CHAMPS_REGULIERS` : composant record dynamique **dans un record**.
- Lot 27 : 0 perdu, 0 gagné, aucun verdict changé (calcul de taille maximale borné compris) ; les 9 tests visés passent au TROU « lot 28 ». Le lot 27 fait grossir T2 de 222 Ko et le lot 28 de 664 Ko : c'est le code source ajouté à l'expanseur (mêmes sources compilées par le T1 du lot précédent : même taille), environ 1 Ko de binaire par ligne de cet expanseur.
- Lot 26 : 0 perdu ; gagné c48004e sur T1m comme sur T2. Le premier état produisait des boucles vides pour les tableaux de `TREE` (record représenté) : la mesure « mêmes sources, deux compilateurs » l'a montré (+430 Ko de FINC dans `EXPANDER-EXPRESSIONS`) ; corrigé avant validation (+7 Ko seulement ensuite). c45264a alterne entre les sous-tests A2 et A3 d'un lot à l'autre sans rapport avec le lot (voir section 7).
- Lot 25 : 0 perdu ; gagnés c37217a, c37217b, c48004b, c48004c, c48004d, c48005a sur T1m comme sur T2. Le premier palier (variantes seules) ne gagnait rien en ACVC : l'essai `defvar2` a montré qu'un composant record et un objet alloué ne recevaient **aucune** valeur implicite ; le lot a été étendu à ces deux sites par une procédure commune avant validation. c37208a avance jusqu'aux tableaux de records (« ARR »), c32117a jusqu'à un TROU.
- Lot 24 : 0 perdu ; gagnés c34007r, c37304a, c37305a, c52001a, ce2201g sur T1m comme sur T2 ; TROU 137 → 130. Les égalités encore en TROU ont un opérande **agrégat** de record dynamique (c37213a/e, c37215a/e).
- Lot 23 : 0 perdu ; gagnés c46042a, c64103c, c64103d sur T1m comme sur T2. c46044a passe d'un plantage au TROU explicite des composants (TROU 136 → 137). Le prototype a été développé sur une copie (`protoC`) pendant la campagne T2 du lot 22, puis reporté. Un recensement sur tout le corpus, avec un compilateur instrumenté et `--garder`, a montré qu'aucune conversion vers une cible contrainte n'a d'autre forme d'opérande qu'objet ou appel.
- Lot 22 : 0 perdu ; gagnés c46041a, c46043b. TROU 147 → 136 : les tests débloqués avancent vers des défauts connus (`CODE_SLICE` d'un appel, concaténation de dérivés, D6). Piège : l'opérande est **déjà** l'@doublet, donc `LA , 8` (et non `LIA , , 8`, qui déréférence deux fois, comme dans `CODE_FIRST_LAST` où l'on part de l'adresse de la cellule).
- Lot 21 : 0 perdu sur T1m et sur T2 ; mêmes 23 gagnés des deux côtés (c35705a..k, c35802a..k, c24203b). Le lot a été mené par paliers, comme convenu (« au plus prudent ») : premier traitement en prototype mesuré seul (+11 sur 315 tests ciblés), puis le second par-dessus, puis la campagne complète de l'ensemble. Le frontal pliait des valeurs fausses dans les seuls contextes statiques (borne d'un type entier, `DIGITS` d'un type) : les nombres nommés, eux, sont évalués par l'expanseur. `flstat1` l'a montré, et `fltatt1` le couvre désormais.
- Lot 20 : 0 perdu sur T1m et sur T2 ; mêmes 11 gagnés (c46012a..k) des deux côtés. Pendant le prototype, une fonction locale `FLOOR_DIGIT (X : NUM)` dans `FLOAT_IO.PUT` faisait planter tout programme qui l'appelait : défaut préexistant des génériques (annexe de `conception_attributs_flottants.md`), contourné en écrivant le plancher en ligne. Leçon : avant de changer une sémantique (troncature → arrondi), recenser les dépendances sur le **code généré** du runtime (`grep CVTFI` dans les `.FINC` de la base), pas sur le source.
- Lot 19 : 0 perdu. **T1m et T2 ne donnent plus les mêmes PASSED** : T2 en a 3 de plus (c45531o, c45531p, c45532o), obtenus parce que TARGET_CODE compilé par TLALOC enroule en silence un littéral au-delà de 64 bits que la version gnat refuse ([Q4]). Le chiffre honnête est celui de T1m. Second enseignement : T2 est lui-même un programme compilé par TLALOC, donc un défaut du runtime (ici `LONG_INTEGER'IMAGE`) rend T2 faux là où T1m est juste. Leçon : les rejets du frontal (COMPIL_ERREUR) cachent des défauts de l'expanseur et du runtime ; quand une famille de rejets tombe, les tests débloqués révèlent la suite (ici `FEXP`).
- Lot 18 : 0 perdu. Les tailles de T2 mêlent deux effets : la génération de code et le code ajouté à l'expanseur. Pour isoler le premier, compiler les **mêmes** sources avec les deux compilateurs (lot 17 : +26 Ko seulement sur +191 Ko).
- Lot 17 : 0 perdu sur T1m et T2. Pendant le prototype, c41301a était perdu : défaut latent d'égalité de records (remplissage non initialisé), corrigé dans le lot. Leçon : un changement d'occupation de la pile (nouvelles cellules) peut révéler des lectures de mémoire non initialisée ; `eqtrou1` rend ce cas déterministe.
- Lot 16 : campagnes complètes avec `prepare` frais des deux côtés, 0 PASSED perdu ; les 16 TROU de plus sont des tests qui plantaient (ou échouaient au CODE) et avancent jusqu'à un TROU explicite.

- Les 6 TROU de plus (128 → 134) sont des tests qui plantaient plus tôt et avancent jusqu'à un TROU.
- La campagne T2 des lots 8 et 9 a été faite en une fois, contre la référence du lot 7 : 0 perdu. Le lot 8 seul n'a été mesuré que sur T1m (598 → 598).
- Chaque lot a été validé avec le point fixe T2 = T3 (`cmp` identique) et les témoins repassés.

## 2. Règles de travail convenues

- **Format de livraison du code Ada 83.** Par défaut : texte d'ancre, bloc à remplacer éventuellement, bloc à insérer, regroupés dans un `.md` à sections titrées (par fichier, puis par sous-programme). Le compilateur doit pouvoir être compris par la lecture. Un module entier peut être écrit seulement si on en convient ponctuellement.
- **Mise en forme.** Tabulations équivalentes à 10 blancs. Exception : le `GET` réel de `text_io.adb` est indenté en blancs ; on y respecte le style local.
- **Livrables d'un lot :** le `.md` ancre/blocs, plus un `.patch` relatif à l'état précédent, plus les témoins. L'utilisateur applique en local et commite lui-même. **Ne jamais pousser sur GitHub.**
- **Ne jamais modifier les réglages du système.** Utiliser des copies privées des exécutables (`patch_memsz.py`).
- **Critère d'acceptation d'un lot :**
  - campagne ACVC complète avec **0 PASSED perdu sur T1m et sur T2** ;
  - témoins repassés ;
  - autocompilation au point fixe T2 = T3.
- **Avant de coder** une zone nouvelle, rédiger une courte note de conception et la faire valider. Un prototype non livré, sur une copie des sources, peut servir à mesurer le gain avant validation (`protoA` le 25 novembre).
- **Contraintes Ada 83 du frontal TLALOC** :
  - déclarations d'objets avant les corps ;
  - pas de `**` dans les intervalles NATURAL.

## 3. Remonter l'environnement

Scripts : `claude/outils/scripts_session.md`, `claude/outils/campagne_acvc.py`, `claude/outils/LISEZMOI_campagne.md`. Témoins : `claude/temoins.md`.

1. Si gnat manque : `sudo apt-get update` puis `sudo apt-get install -y gnat-13 gprbuild gdb` (Ubuntu 24.04 ; sans `update`, le paquet est introuvable).
2. Cloner `https://github.com/Team-Ada-83-TLALOC/Ada-83-TLALOC-compiler` dans `$R/tlaloc`. Recréer `acvc_campagne/campagne_acvc.py` (ignoré par git) et les scripts de `$R/outils`. Les témoins sont dans `tests_TLALOC/` ; y manquent `sub1`, `agg2`, `agg3` (dans `temoins.md`).
3. Construire T1m avec `rebuild_t1m.sh` (environ 30 s).
4. Préparer et lancer les deux campagnes. **`prepare` doit être refait à chaque nouveau compilateur**, T1m compris. La bibliothèque de base (prédéfinis, `TEXT_IO`) est compilée par l'exécutable de la campagne. Si l'on remplace T1m sans refaire `prepare`, la campagne mesure le nouveau compilateur sur l'ancien code de `TEXT_IO` : une régression dans `TEXT_IO` reste invisible.
   - Le 24 novembre, 7 tests ce39xx perdus par le lot 15 n'ont été vus que par la campagne T2, qui refait toujours sa base.
   - Les mesures T1m des lots 9 à 14 ont été faites sur une base du lot 8 ; les validations T2, elles, étaient justes.
   - Depuis, `lance` refuse de tourner si l'exécutable est plus récent que la base (option `--base-perimee-ok` pour passer outre).
   - Ne jamais lancer `lance` sur une campagne en cours d'exécution : `resultats.tsv` serait réécrit.
   - **Rejeu T1** (`t1_bin`, `base_t1`, option `--t1` de `prepare`). Pour chaque plantage, le harnais rejoue la compilation avec T1m pour obtenir une pile symbolisée. Dans le rapport de l'utilisateur du 24 novembre, les 248 plantages tombaient tous sur une seule clé, `PROGRAM_ERROR @ idl-lib_phase.adb:960`. Cette ligne est le `raise` de « ENVIRONNEMENT PREDEFINI _STANDRD.DCL INTROUVABLE » : c'est le rejeu qui échoue, sur une `base_t1` périmée ou incompatible avec le T1 rejoué. Les verdicts ne sont pas touchés, seul le diagnostic des plantages l'est. Depuis, `lance` vérifie aussi `base_t1`.

```bash
cd $R/tlaloc/acvc_campagne
python3 campagne_acvc.py --campagne $R/camp_mod prepare --tlaloc $R/campagne/T1m.exe --t1 $R/campagne/T1m.exe
python3 campagne_acvc.py --campagne $R/camp_mod lance --refaire --jobs 2
cp $R/camp_mod/resultats.tsv $R/ref_T1m.tsv
# T2 : produit par l'autocompilation (section 4)
python3 campagne_acvc.py --campagne $R/camp_t2 prepare --tlaloc <T2.x86exe>
python3 campagne_acvc.py --campagne $R/camp_t2 lance --refaire --jobs 2
cp $R/camp_t2/resultats.tsv $R/ref_T2.tsv
```

   Durées sur 2 cœurs : environ 12 min pour T1m, 25 à 35 min pour T2 (2 jobs).

5. Vérifier qu'on retrouve les chiffres de référence, puis que les témoins passent (sauf `agg2` et `agg3`).
6. Comparer après chaque modification : `python3 compare.py ref.tsv nouveau.tsv`.

**Compléments du 24 novembre (lot 16)** aux scripts de `scripts_session.md` :
- `pile_m.sh` accepte `T1=<exécutable>` et `C=<campagne>` (comme `temoin.sh`) : remplacer `T1m.exe` par `${T1:-T1m.exe}` et `C=$R/camp_mod` par `C=${C:-$R/camp_mod}`.
- `compile_seul.sh` accepte `AdaC="T2 COMPILE "` pour la passe T2 → T3 : remplacer `AdaC="T1 COMPILE "` par `AdaC=${AdaC:-"T1 COMPILE "}`. Point fixe rapide, sans fasmg : T1 compile, `T1 CODE` donne T2t ; `cp T2t.exe T2.exe`, `patch_memsz.py T2.exe 4294967296`, `AdaC="T2 COMPILE " compile_seul.sh`, `T2 CODE` ; puis `cmp`.
- **Ne jamais lancer `rebuild_t1m.sh` pendant une campagne T1m** : il recopie T1m dans `camp_mod/tlaloc_bin`. Pour essayer une correction pendant une campagne, construire à part :

```bash
#!/bin/bash
# build_essai.sh : construit $R/campagne/T1x.exe (essai) sans toucher aux campagnes en cours
R=${R:-/home/claude}
mkdir -p $R/tlaloc/build_x && cd $R/tlaloc/build_x || exit 1
ADA="-aI../src/ada_comp -aI../src/cli -aI../src/communs -aI../src/par_phase -aI../src/sem_phase -aI../src/expander -aI../src/target_code -aI../src/pretty -I../bin/idl_tools"
gnatmake -q $ADA -D ./ -o $R/campagne/T1x.exe -gnat83 -g -O1 -aO./ ../src/ada_comp/tlaloc.adb -bargs -E 2>&1 | grep -v "^x86_64" | head -20
```

  puis une petite campagne `camp_try` (`prepare --tlaloc T1x.exe`, `lance --motif '^c6410' --refaire`).

**Compléments du 25 novembre :**
- `temoin.sh` lit l'exécutable dans `tlaloc_bin/EXE` de la campagne `C=` (au lieu de `T1m.exe` en dur) : `EXE=${T1:-./$(cat EXE)}`. On passe ainsi les témoins avec T2 par `C=$R/camp_t2n tous_temoins.sh`, sans copier T2 sous un autre nom.
- Prototype sur copie : `cp -r $R/tlaloc/{src,bin} $R/protoA`, build dans `$R/protoA/build` vers `T1a.exe`, campagne `camp_a`. La campagne prend toujours les prédéfinis dans `$R/tlaloc/bin` (dépôt du script).

```bash
#!/bin/bash
# tous_temoins.sh : passe les temoins de temoins.md (T1= et C= comme temoin.sh ; EXTRA="..." pour en ajouter)
cd /home/claude/temoins
for t in acc1 acc3 acct1 acct2 acct3 dflt1 discr1 discr2 discr3 discr4 discr5 discr6 discr7 discr8 discr9 elab1 elab2 morc1 sub1 reel1 reel2 vsub1 cdif1 priv1 privpar1 der1 der4 neq1 neq2 prmin1 hom1 hom2 hom3 hom4 gen1 aggfrm1 strsub1 accsub1 allarr1 derfst2 copie1 copie2 eqtrou1 derenum1 expo1 long1 arrfi1 fltatt1 fltatt2 convnc1 convc1 eqvar1 defvar1 defvar2 defarr1 tabdyn1 tabdyn2 tabdyn3 concat1 bornes1 recdyn1 recdyn2 recdyn3 $EXTRA; do
  r=$(/home/claude/outils/temoin.sh $t.ada 2>&1 | grep -E "^==== |^\*\*\*\* |PAS D'EXEC|raised|^!! TROU" | head -1)
  case "$r" in "==== "*PASSED*) echo -n "$t ok  ";; *) echo; echo "$t : $r";; esac
done; echo
```

**Pièges.**
- `ulimit -s 1048576` avant `./T1 CODE …`. Le harnais le fait seul.
- Un T2 attend son propre `diana.bin` : ne jamais mélanger une bibliothèque T1m avec T2.
- Relancer `rebuild_t1m.sh` après chaque modification de source.
- `temoin.sh` exige que le fichier soit présent dans le répertoire courant ou donné par un chemin valide. Un « include introuvable » au CODE signifie que le fichier source manquait, pas que le compilateur a échoué.
- Un témoin qui déclare un objet après un corps est rejeté par le frontal (« ERREUR DE SYNTAXE ») : règle de l'Ada 83, pas un défaut.

## 4. Autocompilation

- `./comp_TLALOC T1` : T1 (gnat) compile les sources. On obtient T2 assemblé par fasmg (`T2.exe`) et par TARGET_CODE (`T2t.exe`). Compilation 5 s, assemblage 2 à 6 min.
- `./comp_TLALOC` : T2 (`T2.exe`, après `patch_memsz.py T2.exe 4294967296`) compile les sources. On obtient T3 par fasmg (`T3f.exe`) et par TARGET_CODE (`TLALOC.x86exe`).
- Point fixe : `cmp T2t.exe TLALOC.x86exe`.
- **Piège du script (24 novembre).** Si fasmg échoue, par exemple « not enough memory » quand d'autres travaux lourds tournent en parallèle, `comp_TLALOC T1` continue. La seconde phase prend alors le `T2.exe` **déjà présent** : celui du dépôt, ou celui d'un essai précédent.
  - Le 24 au matin, cela m'a fait croire à une divergence entre fasmg et TARGET_CODE. En réalité, le T2 « fasmg » était l'ancien `T2.exe` du dépôt, antérieur au lot 7.
  - Refait seul : le lot 15 est au point fixe sur **les deux** chaînes. Le T2 fasmg compile les 75 unités comme T1 ; `T2 CODE` redonne `T2t` et fasmg redonne `T2f`, octet pour octet.
  - Parade proposée pour `comp_TLALOC` : `rm -f ./T2.exe ../T2.exe` avant l'appel à fasmg, et `|| exit 1` sur l'appel à fasmg. Vérifier la ligne « N passes, … bytes » dans le journal.
- **Écart de taille fasmg / TARGET_CODE (environ 336 Ko, 2,4 %).** Il est entièrement expliqué par les contrôles « V7 » que les macros fasmg (`codi_x86_64L.finc`) ajoutent et que l'émetteur x86-64 de TARGET_CODE n'émet pas :
  - 82 443 fois `jno +2 ; ud2` (débordement signé, « faute 129 ») après les opérations arithmétiques ;
  - 1 258 fois `cmp rcx, 63 ; jbe +2 ; ud2` (nombre de positions de décalage ≥ 64, « faute 137 »).

  Ensemble : 339 836 octets ; le reste (environ −3 Ko) tient à de petits choix d'encodage. Outil : `compare_cartes.py`, sur la carte fasmg (sortie `display` des `hexa_show`, sans `-v`) et la carte `CODE /MAP`.

  **Conséquence sémantique.** Un programme assemblé par fasmg s'arrête sur SIGILL en cas de débordement entier ; le même programme assemblé par TARGET_CODE (donc toute la campagne ACVC) continue avec une valeur enroulée. Aucun des deux ne lève l'exception Ada attendue (`NUMERIC_ERROR`, ou `CONSTRAINT_ERROR` selon l'AI-00387). C'est la question ouverte [Q4] de `LLIR_hardware_support_V3.txt` : comment une faute matérielle devient une exception Ada.
- On travaille dans une copie `/tmp/autoroot/{bin,src}`, avec le T1 de l'essai copié en `bin/T1.exe`. On prend `T2t.exe` comme T2 des campagnes. Le 25 novembre, le T2 produit depuis `51cb312b` était identique octet pour octet au `bin/T2t.exe` du dépôt.
- `bin/TLALOC.x86exe` et `bin/ADA__LIB` ont été régénérés par l'utilisateur après le lot 19.

- **26 novembre, lot 29** : la concaténation hors ligne ramène T2 à 8,3 Mo ; fasmg assemble de nouveau (19 passes, 124 s, 8,36 Mo). Le paragraphe suivant décrit la situation antérieure.
- **25 novembre au soir, après les lots 27 et 28** : fasmg ne peut plus assembler TLALOC (« not enough memory » :
  limite de ses pointeurs 32 bits, constat de l'utilisateur). **TARGET_CODE est désormais la seule chaîne capable de
  produire T2** (exécutable d'environ 15,4 Mo) ; le point fixe se vérifie sur elle seule. Le script `comp_TLALOC`
  continue après l'échec de fasmg : appliquer la parade (`rm -f ./T2.exe` avant, `|| exit 1` après), ou retirer
  l'étape fasmg. Piste : la croissance du lot 28 (+664 Ko pour environ 400 lignes de source) est à examiner, en
  mettant en commun les séquences émises répétées.

## 5. Connaissances techniques utiles

**Chaîne.**
- `COMPILE` : frontal + expanseur ; écrit le `.FINC` en LLIR, macros fasmg.
- `BIND`.
- `CODE` : TARGET_CODE ou fasmg.

**Littéraux réels.**
- L'expanseur transmet le texte du littéral tel quel (`LIF 16#F.FF#E+2`).
- C'est `TARGET_CODE.LEX.CLASSIFY` qui le convertit, avec `FLOAT_IO.GET` (chaîne).
- La valeur dépend donc du Text_IO **lié dans le compilateur** : celui de gnat pour T1m, `bin/text_io.adb` pour T2.
- Le `GET` réel de `text_io.adb` est exact : rationnel A/B multiprécision, arrondi au plus proche pair, sous-normaux compris.
- `TARGET_CODE.EMITS.DOUBLE_BITS` refuse un littéral sous-normal (« flottant hors du corpus »).
- Pour émettre une puissance de 2 exacte, un littéral de base 2 suffit : `LIF 2#1.0#E-73`, `LIF 2#0.111…1#E+72` (attributs flottants, lot 21).

**Flottants.**
- `FLOAT` et `LONG_FLOAT` sont tous deux portés en double à l'exécution, bien que `FLOAT'SIZE` = 32.
- Conversions : `CVTFI` tronque, `CVTFIR` arrondit au plus proche (pair en cas d'égalité), `CVTXI` (fixe → entier) arrondit au plus proche. Depuis le lot 20, la conversion Ada flottant → entier utilise `CVTFIR`.
- Attributs du modèle (lot 21) : `CODE_FLOAT_MODEL` ; `CODE_FLOAT_MANTISSA`, `_EMAX`, `_EMIN` ne servent plus qu'aux `MACHINE_*` (24/53, 128/1024, −125/−1021), et de repli. TEXT_IO n'utilise que les `MACHINE_*`.
- Info d'un type flottant : SIZ (0), FST (8), LST (16), `NB_DIGITS` (24), `MANTISSA`, `SAFE_EMAX`, `BASE_DIGITS`, `BASE_MANTISSA` (entiers de 4 octets), puis `PARENT__u` pour un sous-type.

**LLIR.**
- `LI`, `LD`/`LID`/`LA` (`LA -1, k` charge [sommet+k]), `SA`/`SD`/`S<c>`, `LVA` (`LVA , ofs` ajoute ofs au sommet), `LIVA`, `DUP`, `DROP`, `CEQ`/`CNE`/`CLT`/`CGT`, `ET`/`OUX`, `BT`/`BF`, `BLKMOV` (@DST, LEN, @SRC), `HEAP_ALLOC`, `CO_VAR`, `namespace`/`VAR`.
- **`BT` et `BF` ne testent que l'octet bas (AL).** Pour tester une adresse nulle : `LI 0 ; CEQ ; BT`.

**Option B (records dynamiques).**
- Descripteur : SIZ 0, COMP_SIZ 4, FST_1 8, LST_1 12, OFS 16 (`DESC_TAILLE` 20).
- Champs cachés `__TAILLE` et `__MUTABLE`. `CODI.DESC_VERS_DONNEES` passe du descripteur aux données.
- `EST_COMPOSANT_DYNAMIQUE` = `EST_COMPOSANT_DISCR` ou `EST_COMPOSANT_REGULIER`.

**Q1b (accès à tableau non contraint).**
- Bloc tas : [bloc info (SIZ, COMP_SIZ, FST_n, LST_n, …) aligné à 8][données].
- La valeur d'accès est @données, et info = @données − H (H = 16 pour 1 dimension, 32 pour 2, 40 pour 3).
- Prédicat : `EST_ACCES_TABLEAU_NC`.

**Marques de l'expanseur sur `CD_ALIGNMENT`** (attribut inutilisé autrement) :
- 1 = contrainte de discriminants élaborée (valeurs dans `<propriétaire>.__D_<d>`) ;
- 2 = composant tableau « régulier » à bornes non statiques élaborées au type.
- Toujours lire par `MARQUE_ALIGNEMENT`.

**Constantes différées.**
- Un usage désigne l'identificateur de la partie visible.
- `SM_FIRST` de l'identificateur complet y renvoie.
- Depuis le lot 9, la fin de `CODE_VC_NAME` recopie `CD_LEVEL` et `CD_COMPILED` vers `SM_FIRST`, pour toutes les sortes de type (voir `conception_cd_level.md`).

**Diagnostics.**
- « L'ATTRIBUT CD_LEVEL … N'EST PAS UN ENTIER » signifie que le nœud n'a jamais été compilé par l'expanseur.
- `pile_m.sh <test>` donne la pile symbolisée.
- `marquer.py` sert à bissecter un test qui échoue à l'exécution.
- `pile_t2.sh fichier.ada` : pile d'une levée dans T2, par gdb et la carte `CODE /MAP`.
- Le harnais de campagne n'utilise que l'exécutable nommé dans `tlaloc_bin/EXE`. Ne pas déposer d'autre exécutable dans une campagne.
- Pour réduire un test qui fait planter **T2 seulement** : un script de critère (« T1m compile proprement **et** T2 lève ») plus une suppression de lignes. Sans la première condition, la réduction dérive vers des programmes illégaux.
- Pour recenser ce qui dépend d'une instruction LLIR dans le runtime : `grep -c <INSTR> base_tlaloc/ADA__LIB/*.FINC`, puis remonter au `namespace` ou au label englobant de chaque occurrence.

## 6. Directions préconisées, dans l'ordre

1. **Faites** : écart T1m / T2.
   - Lot 7 : littéraux réels, une question de runtime et non de génération de code.
   - Lot 8 : `V_SUB`, un défaut latent du source révélé par la pile de T2.
   - Pour tout futur défaut propre à T2 : `pile_t2.sh` (voir `scripts_session.md`), qui donne la pile d'une levée dans T2 sans aucune recompilation. Si le défaut disparaît sous gdb, soupçonner une lecture non initialisée (dépendance au contenu résiduel de la pile).
2. **Faites** : attributs du modèle flottant (lot 21, +23) ; conversion vers un type tableau (lots 22 et 23, +5).
3. **Famille « CD_LEVEL n'est pas un entier »** (121 plantages au lot 7, environ 99 après le lot 9). Note `claude/conception_cd_level.md`.
   - Cause 1, constantes différées : faite (lot 9).
   - Couche suivante, vue pleine des types privés : faite (lot 10, gain c74407b).
   - **Deux défauts révélés par le lot 10, candidats aux prochains lots** :
     - *Sous-programmes dérivés* : faits (lots 11 et 12).
     - Les échecs c34014 attribués à la visibilité venaient de l'expanseur : réglés par les lots 14 et 15.
     - c34018a (paramètres `in`) : réglé par le lot 13.
     - *Paramètre `in` de type privé scalaire* (privpar1, c74305a) : réglé par le lot 14. c62003b (`out` / `in out` d'un actuel privé scalaire, copie en retour) reste ouvert.
     - Restent ouverts : c41328a (égalité prédéfinie de tableau en forme d'appel `P."="`) ; `"="` passé à une instanciation générique (c67002c/d, c67005a/b).
   - c62003a/b (copie des `out` / `in out` scalaires) : convention d'appel, réglée par le lot 17 (hors génériques).
   - Une dizaine d'autres sites percent la vue privée d'un seul pas sur `SM_TYPE_SPEC` (liste dans `conception_cd_level.md`). Les uniformiser sur `FULL_TYPE_VIEW` au cas par cas.
   - Cause 2, génériques (60 tests ou plus) : demande d'abord une note sur le modèle d'exécution des génériques (GFP, `GENERIC_BASE_LEVEL`, `_ofs`, `__inadr_ofs`, `ACTUAL_GENERIC_TYPE`). Y verser le défaut des fonctions locales de l'annexe de `conception_attributs_flottants.md` (`gennest2`).
4. **Finir les records dynamiques (option B)** (en cours, décision du 25 novembre) :
   - faits : égalité à variantes et choix d'intervalle (lot 24) ; valeurs implicites des composants de record, objets alloués compris (lot 25) ;
   - fait : valeurs implicites des composants de tableaux (lot 26) ;
   - faits : tableaux de records dynamiques (lots 27 et 28) ;
   - fait : composant record dynamique **contraint** dans un record (lot 31) ;
   - **lot suivant (32)** : composant record dynamique **mutable** (`C : REC` : c32114a, c37009a, c37213d/h, c37215d/h, c45272a ; 7 TROU `CHAMPS_REGULIERS`) et composant tableau de taille non statique sans discriminant (c43204e) ; recensement et mécanisme dans la section « Lot 31 » de `conception_records_discriminants.md` ;
   - composants d'accès d'un record ou d'un tableau : rien n'écrit `null` explicitement (LRM 3.2.1) ;
   - égalité dont un opérande est un agrégat de record dynamique (4 TROU) ;
   - c52008a, c52009a/b (discriminants à l'affectation), c37214a, c37216a ;
   - `agg2`, `agg3`.
5. **Agrégats et composants multidimensionnels (dette D6)** : 27 TROU `CODE_ARRAY_AGGREGATE_OPERAND`, plus c43103b.

6. **Symboles introuvables restants** (CODE_KO après le lot 16, 42 tests ; 44 au lot 19, dont 27 `SYMBOL_FAULT`). Recensement par `grep -ho "symbole introuvable : .*" journaux/*.log` :
   - `…use__info` d'un type privé, dérivé ou d'accès dans une autre région (c34006l, c34011b, c37209b, c37211a, c38004b, c38005c, c46053a, c86003a, cc3504g, cc3605a) : hétérogène, au cas par cas ;
   - c32113a : sous-type contraint d'un type privé à discriminants, déclaré avant la vue complète ; ses alias (`use__info = …_PRIVA.use__info`) désignent des symboles définis plus loin, que TARGET_CODE ne résout pas en avant (fasmg le ferait). À trancher : différer l'émission du sous-type, ou résoudre les alias en avant dans TARGET_CODE ;
   - génériques : `GFP_ofs` (c67002c, cc3011d, cc3606a, c83031e), `X_ofs` (c45112a/b) ;
   - `…elab` de sous-programmes (c67005d, c39007b, c86002a/b, ca1105b).
6 bis. **Suites du lot 19** : multiplication et division des fixes (c45531b, f, j, n FAILED ; c45532c/d/g/h/k/l, c45532a/e ; c45534a, c45652a plantent) ; valeurs de fixes hors 64 bits dans `CODE_STATIC_FIXED_VALUE` (c45531o/p, c45532o : CODE_KO sur T1m) ; plantages de types dérivés et de génériques débloqués (c34002a, c34003a, c34004a/c, cc32xx).
7. **Suites de la conversion vers un type tableau** (section 5 de `conception_conversion_tableaux.md`) : conserver à l'élaboration les bornes des sous-types de composants anonymes (c37007a, c46043a, c46044a) ; `CODE_SLICE` d'un appel de fonction ; concaténation de tableaux dérivés ; contrôle de longueur à l'affectation entre tableaux de sous-types dynamiques (c46044b).
8. **Égalité de records représentés à trous** (remarque de l'utilisateur du 24 novembre : les clauses de représentation créent aussi des trous ; « ne comparer le bloc que s'il est compact »). Aujourd'hui `CODE_RECORD_EQUALITY` refuse (`PROGRAM_ERROR`) un record représenté à trous ou multi-mots ; aucun test ACVC ne l'atteint pour l'instant. Étendre `TROUS_DE_REMPLISSAGE` et la comparaison champ par champ aux champs de bits.

**Autres familles FAILED repérées le 25 novembre** (Pareto du lot 19, 286 FAILED) : TEXT_IO 14.3 (43 FAILED, dont `FLOAT_IO.PUT` fichier qui, avec `EXP => 0`, écrit la mantisse normalisée sans exposant, donc une valeur fausse : 123.4 donne `1.234`) ; `CONSTRAINT_ERROR NOT RAISED` (12, dont cc3305a/b/c, cc3406a/b) ; c52102a..d « WRONG VALUES - I1 » ; c52104a/f/k/p « SUBTEST 10 » ; c52008a, c52009a/b (discriminants à l'affectation de record).

## 7. Autres défauts connus, hors directions

- Arithmétique universelle (`univ_ops`) : les `VECTOR` ne sont jamais initialisés au-delà de `L`. Toute comparaison de records entiers y serait fausse ; aucune autre n'a été trouvée (recherche du 23 novembre).

- `TEXT_IO` :
  - `FIXED_IO.GET` (chaîne et fichier) et `FLOAT_IO.GET` sur fichier accumulent en flottant (inexact) et ne lisent ni base ni souligné. À aligner sur le `GET` réel exact (le `GET` fichier peut collecter le lexème puis déléguer au `GET` chaîne).
  - `FLOAT_IO.PUT` n'est pas correctement arrondi au-delà d'une quinzaine de chiffres (4095.0 s'affiche 4.0950000000000006E+003 avec `AFT => 16`).
  - `FLOAT_IO.PUT` (fichier) ne traite pas `EXP => 0` : la mantisse normalisée est écrite sans exposant (123.4 donne `1.234`). La version chaîne (`PUT (TO, …)`) a sa propre logique.
- Affectation entre tableaux de sous-types à bornes dynamiques : pas de contrôle d'égalité des longueurs (c46044b, sous-tests A, C, E…).
- Génériques : une fonction locale d'une procédure de paquetage générique, dont le corps convertit une valeur du type formel (`INTEGER (X)`, `X : NUM`), fait planter l'exécutable (SIGSEGV, `gennest2` dans l'annexe de `conception_attributs_flottants.md`).
- TARGET_CODE : littéral réel sous-normal refusé (`DOUBLE_BITS`).
- Objets formels génériques de type tableau (`X_ofs`, c45112a/b) ; famille générique en général (`ACTUAL_GENERIC_TYPE`, `gen_subs.adb:300`).
- Appartenance à une marque réelle (`PROGRAM_ERROR` volontaire).
- Rep-clauses d'énumération (15 TROU) ; `'WIDTH`, `'VALUE` non entiers ; `'STORAGE_SIZE`, `'LAST_BIT`.
- `CODE_SLICE` forme de nom (11 TROU).
- Comptes d'évaluation des contraintes scalaires (c37003a).
- Égalité octet par octet restante : tableau de records à trous, record à variantes contenant un champ record à trous (lot 17, hors champ).
- Copie des paramètres : restent les corps génériques, les actuels convertis scalaires (`T (V)` en `out` passe aujourd'hui la valeur, pas une adresse : à vérifier) et les objets renommés.
- Comparaison d'un `X.ALL` tableau à bornes **dynamiques** (`Q.ALL /= "BCDE"` avec `STRING (1 .. IDENT_INT (4))`) : `CODE_ARRAY_OPERAND` lève « bornes non ré-émissibles ».
- `'BASE'FIRST` d'un flottant ou d'un fixe dérivé (c34003c, FAILED) : la branche `DN_FLOAT` de `NORMAL_FIRST_LAST` lit `_T.FST` (sous-type) ; même défaut de nommage que l'énumération avant le lot 18.
- `enumchek.ada` et `lencheck.ada` (support ACVC) ne compilent pas : TROU `ACTUAL_GENERIC_TYPE` sur `DN_PRIVATE`.
- Agrégat **qualifié** vide multidimensionnel (`A2'(3 .. 2 => (1 .. 3 => 1))`) : les bornes de son doublet ne sont pas fiables (c52103s sur T2, lot 30 ; même famille que c45264a). Il garde la copie non contrôlée à l'affectation.
- Copie d'un composant tableau en ligne (`X := R.C`, `X := T (I)`) : pas de contrôle de longueur (bornes non ré-émissibles en général dans `CODE_ARRAY_OPERAND`).
- Borne non discriminante d'un composant dépendant d'un discriminant (`C1 : MY_ARR (D3 .. F1)`) : `F1` n'est pas évalué à l'élaboration du type (c37213c/g, c37215c/g, révélés par le lot 31).
- Tableau de records dynamiques comme composant dynamique d'un record (`COMP5 : AR_REC1 (1 .. D4)`, c52008b) : symbole `_AR_REC1._FST_1` introuvable.
- Allocateur qualifié d'un record statique : discriminant hors sous-type non contrôlé (`NEW TB'(A => 0, R => 1)`, c48009b cas 1A).
- Appel d'un sous-programme d'**instance** : un paramètre `in` de sous-type formel n'est pas contrôlé (`ENUMERATION_IO.PUT` le fait désormais dans son corps) ; à traiter dans la session des génériques.
- Égalité de tableaux multidimensionnels **vides** (c45264a) : le sous-test en échec alterne entre A2 et A3 selon le compilateur et le lot ; lecture probable de mémoire non initialisée (bornes ou données d'un agrégat vide).
