# Passation — expanseur TLALOC, campagne ACVC

*4 décembre 2026, après le lot 90. Point de départ de la campagne : 415 PASSED. **1 559 PASSED** au lot 90 (T1 et T2). Point fixe 10 945 232 octets. Référence de l'ISA : `LLIR_hardware_support_V8.txt`.*

Cette passation reprend celle du lot 89. Le détail de chaque lot reste dans les `lotNN_blocs.md` livrés, et dans les notes de conception et de témoins du projet.

## 0. Pour reprendre dans une nouvelle session

### 0.1 Ordre de lecture

1. Cette passation.
2. Les scripts :
   - `claude/outils/scripts_session.md` ;
   - `claude/outils/scripts_session_complements.md` (29 novembre) ;
   - `claude/outils/scripts_session_lot68.md` (`temoin.sh` à unités préalables, `essai_acvc.py`, `essai_multi.sh`, `remp.py`) ;
   - `claude/outils/scripts_session_lot70.md` (`ed.py`) ;
   - `claude/outils/scripts_session_lot77.md` : `autocomp.sh` et `deux_compilateurs.sh` avec BIND, `tous_temoins.sh` sur le répertoire, `pile_t2.py` avec SIGSEGV, `faire_lot.sh`, `diff_vers_blocs.py` ;
   - `claude/outils/scripts_session_lot80.md` : `localise.py` et `trace_t1.sh`, pour grouper les plantages de l'expanseur.
3. Les dernières notes : `claude/conception_lot90.md` et `claude/temoins_lot90.md` ; avant elles, celles des lots 89, 88, 87, 86, 85, 84, 83, 82, 81, 80, 79, 78 et 77.

### 0.2 Remise en route

1. Remonter l'environnement (section 3), environ 25 minutes.
2. Vérifier les chiffres du dernier lot appliqué (section 1).
3. Repasser les témoins avec `tous_temoins.sh`.

### 0.3 Où en sont les lots (4 décembre)

- **Lots 1 à 76 : appliqués par l'utilisateur et poussés.** Le dépôt GitHub est à `45b7b5d` (« acvc C 1300 tests passés »), soit le lot 76. Résumé de chaque lot en section 1.
- **Lots 77 à 89 : appliqués par l'utilisateur** (3 et 4 décembre) ; commits locaux `0be575c`, `3aa62c4`, `294ad37`, `82eb9f0`, `62424c4`, `4316f45`, `0926198`, `4c19f79`, `b6f283d`, `920fe2f`, `2b0276c`, `e3455eb`, `655ad44`. Notes des lots 83 à 89 validées. Consigne du 3 décembre : passer les tests d'abord ; contrôler là où la sûreté l'exige ; omettre un test quand on prouve qu'il est inutile. Le lot 77 est poussé (`a450d7f`).
- **Harnais** (hors dépôt, dans `acvc_campagne/`) : `campagne_acvc.py` (règle du lot 78 : refus LRM 10.3 d'un test à `APPLICABILITY CRITERIA` → `NA_REJET`), `macros_tlaloc.dfs`, `fcndecl_tlaloc.ada`, aussi dans `claude/outils/`.
- **Lot 90, livré** : `lot90/lot90.patch` sur `655ad44` (lot 89), `lot90/lot90_blocs.md`, note `claude/conception_lot90.md`, témoins `claude/temoins_lot90.md`, commit local `7661546`.
  - Clauses de représentation, chapitre 13. Clause de record alignée (`EST_REP_ALIGNEE`, `DISPOSITION_ALIGNEE`) : disposition ordinaire aux octets de la clause ; `HAS_RECORD_REP` ne désigne plus que le modèle compact. Changement de représentation par conversion (LRM 13.6), copie composant par composant. `'SIZE` posé sur la vue complète d'un privé ; conversion non contrôlée vers un scalaire à `'SIZE` réduit (champ extrait). Collection à `'STORAGE_SIZE` (`ALLOCATEURS.ALLOUER`, `STORAGE_ERROR`). Instance déclarée dans une spécification générique : corps refait à la copie (`GEN_SUBS.RECOPIER_INSTANCE`).
  - Résultats : **1 559 / 1 559** (T1 `camp_90c` et T2 `camp_90ct2`, +22, 0 perdu), 172 témoins (+ `repalig1`, `taille1`, `collect1`, `geninst10`).
  - Point fixe 10 945 232 octets ; `T_b` = T2t, `T_a` ≠ T2t expliqué (un `SD` → `SQ`) ; fasmg 10 954 808 octets en 22 passes.
- **Suite** (plan de fin de série, convenu le 3 décembre) :
  1. plantages de l'expanseur restants (11 hors chapitre 13) : `conception_lot83.md` § 5 ;
  2. contrôles absents (« NOT RAISED », 44 au lot 85, `conception_lot84.md` § 8 moins c39006*) ;
  3. ~~représentation, chapitre 13~~ : fait au lot 90 ;
  4. traîne des résultats faux.
  Autres sujets en attente :
  - défaut chaîne d'un composant élaboré deux fois (symbole dupliqué, essai `strdef1`, c43106a) ;
  - restes des génériques (`conception_lot78.md` § 6) : `SUBTYPE S IS T` sans contrainte (`XD_SOURCE_NAME`), type dérivé d'un formel.

### 0.4 Principes rappelés par l'utilisateur

- Si l'ordre est indifférent, prendre la catégorie qui couvre le plus de tests.
- Un seul modèle uniforme plutôt que des cas particuliers (lot 70, lot 72).
- Deux mondes séparés (lot 51) : les patrons (use_info) portent l'information de patron, hiérarchique au besoin ; les données portent les données.
- **Règle d'amorçage du runtime** (lot 69) : le texte du runtime doit compiler avec le T2 du lot précédent, et marcher pour ce qu'en emploie TLALOC.
- **Formes à éviter dans les sources de TLALOC** (lot 77) :
  - `X.ACC.TAB (I)`, un tableau dans l'objet désigné par un composant accès ;
  - un objet désigné d'un type record déclaré d'abord incomplet, passé en paramètre (pas de doublet).

  Le T2 du lot 78 les code mal. Le lot 79 les corrige : elles restent interdites dans les sources du lot 79 (règle d'amorçage), et **deviennent permises à partir du lot 80**.

## 1. Le travail

**Objectif.** Compléter, fiabiliser et améliorer l'expanseur, hors tasking, en corrigeant les échecs de la campagne ACVC 1.11 (tests C).

### Lots 1 à 52 (résumé ; détail dans les `lotNN_blocs.md`)

1. agrégats ;
2. discriminants, option B, étapes 1 à 3 ;
3. accès contraints ;
4. accès à tableau non contraint (Q1b) ;
5. « petits morceaux » ;
6. contraintes élaborées une fois ;
7. littéraux réels basés et soulignés ;
8. `V_SUB` à opérandes égaux ;
9. constantes différées ;
10. vue pleine des types privés ;
11. sous-programmes dérivés ;
12. `"/="` implicite ;
13. contrôle des paramètres `in` ;
14. vue pleine dans `CODE_SELECTED` ;
15. instances de fonctions génériques ;
16. symboles introuvables ;
17. scalaires `out` / `in out` par copie ;
18. énumération dérivée contrainte ;
19. `INTEGER` premier type entier, `**` flottant négatif ;
20. conversion réel → entier arrondie ;
21. attributs du modèle flottant ;
22-23. conversion vers un type tableau ;
24. égalité des records à variantes ;
25-26. valeurs implicites des composants ;
27-28. tableaux de records dynamiques ;
29. concaténation hors ligne ;
30. bornes et longueurs des tableaux affectés ;
31. composant record dynamique contraint ;
32. composant mutable ;
33. sous-types de records ;
34. élaboration au type ;
35-36. agrégats multidimensionnels (D6) ;
37. nom de fichier vide, fichiers temporaires ;
38. terminateurs de TEXT_IO ;
39. `GET` / `PUT` numériques et énumérés ;
40. choix nommés avec `others` ;
41. `return` vers un sous-type contraint ;
42-43. fixes exacts ;
44. comparaisons x86-64 ;
45. small d'un delta puissance de 2 ;
46. débordements → NUMERIC_ERROR ;
47. nombres modèles des sous-types fixes ;
48. débordements des entiers étroits ;
49. compatibilité des records statiques ;
50. privés scalaires, agrégats ;
51. le patron dit la contrainte ;
52. D6 : littéral chaîne actuel d'un formel contraint.

### Lots 53 à 90

53. Dette D6, trois restes : sous-agrégat répété, composant 2-D en opérande, sous-type composant anonyme.
54. c52008b : tableau non contraint de records dynamiques en composant.
55. Composants dynamiques multidimensionnels.
56. Découpage d'`EXPANDER.EXPRESSIONS` en paquetages internes.
57. Contexte des agrégats en paramètre.
58. Affectation à un composant tableau (`CODE_INFO_COMPOSANT`, `CODE_COPIE_TABLEAU`).
59. Formes de nom d'une tranche ; fonction dérivée.
60. Clauses de représentation d'énumération (modèle des positions).
61-62. Attributs (`'VALUE`, `'WIDTH`, `'POSITION`, `'FIRST_BIT`…).
63-65. Génériques, temps 1, par copie : frontal (63), sous-programmes (64, 64 bis), paquetages (65).
66. Contrôles d'intervalle des flottants et des fixes, sous-types anonymes.
67. Restes du lot C des génériques.
68. Génériques de bibliothèque par copie (temps 2a).
69. Runtime générique par copie, paquetage `APPELS_SYSTEME` (temps 2b).
70. Plus de modèle partagé (temps 2c) ; `UNCHECKED_*` intrinsèques ; fasmg à `-p50`.
71. Runtime des fichiers : temporaires, exceptions, FLOAT sur 4 octets, `RESET`.
72. Clauses d'adresse générales (cellule-adresse) ; `A (I)'ADDRESS` ; `SYSTEM.TICK`. Harnais : macros ACVC, SPPRT13.
73. Valeurs statiques universelles (`CODE_VALEUR_STATIQUE`) ; `'BASE` d'un prédéfini ; littéraux chaîne ; `with` des sous-unités (`.WFINC`) ; NAME_ERROR de CREATE.
74. Espace des données d'un agrégat en paramètre effectif.
75. `TLALOC.X86_64LFAS` produit par BIND ; BIND dans `comp_TLALOC`.
76. Noms d'unité de 255 caractères (`IDL.NOM_DE_FICHIER`) ; tampons de noms du runtime.
77. Génériques imbriqués : générique déclaré dans une instance, instanciations modèles différées, sous-unités génériques ; opérateurs par nom développé ; chemins complets (types, objets d'instance).
78. Fin des génériques : greffe des sous-unités d'un corps générique ; correspondances formel / actuel (discriminants, `in out`, ordre d'évaluation) ; règle du harnais pour le refus LRM 10.3 non applicable.
79. `X.H.C` en contexte adresse (`H` d'accès) ; vues incomplètes : `CODI.VUE_COMPLETE` à la place des boucles « tant que privé ».
80. Plantages de l'expanseur, premières grappes : intervalles nommés (`CODE_DISCRETE_RANGE_BOUND` partout), préfixes tableau évalués (`A (I)'FIRST`…), `CODI.AGREGAT_NU`.
81. Plantages sur les vues partielles : `VUE_COMPLETE` sur les indices, composants, discriminants ; `FULL_TYPE_VIEW` pour la représentation ; `CODI.VALEUR_OU_VIDE`.
82. Patrons des sous-types anonymes, nommés d'après leur porteur (`_A__desig`, `_T__comp`, patron local d'allocateur).
83. Plantages isolés ; composants scalaires portés (`_T__comp` scalaire : contrôle de gamme, conversion vers tableau).
84. Contrôles absents, premières grappes : objet formel au sous-type actuel, désignés scalaires portés, allocateurs, fin de fonction, longueur d'agrégat.
85. Accès avant élaboration : drapeau par corps, testé à l'entrée (LRM 3.9).
86. Symboles introuvables, accès nul, discriminants : alias en avant (TARGET_CODE), `STANDARD` utilisateur, déréférence nulle, contraintes de discriminants.
87. Test d'élaboration omis, accès nuls implicites, `'VALUE`, compatibilité des intervalles, discriminants.
88. Bornes des littéraux chaîne et de « & », contraintes d'accès anonymes, tranches, recouvrements.
89. Qualification, « & » à composants non scalaires, paramètres tableau, agrégats contrôlés avant écriture.
90. **Clauses de représentation (chapitre 13) : records alignés, changement de représentation, `'SIZE`, `'STORAGE_SIZE`, instance dans une spécification générique.**

**Où se trouve quoi dans `EXPANDER.EXPRESSIONS` (depuis le lot 56).**

- `expander-expressions.adb` : le noyau. Lire sa tête d'abord.
- Paquetages internes : `-fixes`, `-controles`, `-agregats`, `-composites`, `-conversions`, `-appels`, `-allocateurs`, `-attributs`, `-code_indexed`.

**Notes de conception du projet** (à lire avant de toucher à ces zones) :

- option B : `conception_records_discriminants.md` ;
- Q1b : `conception_acces_tableaux.md` ;
- contraintes et niveaux : `conception_contraintes_elaborees.md`, `conception_cd_level.md`, `conception_copie_parametres.md`, `conception_derives_contraints.md`, `conception_conversion_tableaux.md` ;
- agrégats : `conception_agregats_multidim.md`, `conception_agregats_others.md` ;
- TEXT_IO : `conception_text_io_terminateurs.md`, `conception_text_io_numeriques.md` ;
- `conception_retour_contraint.md`, `conception_fixes_statiques_mul_div.md`, `conception_compatibilite_records_statiques.md`, `conception_formels_contraints_tableaux_composants.md`, `conception_attributs_flottants.md`, `conception_taille_concatenation.md`, `conception_composants_dynamiques_multidim.md`, `conception_remaniement_expressions.md`, `conception_representation_enumeration.md` ;
- génériques : `conception_generiques.md`, `conception_generiques_10.md`, `conception_generiques_temps2.md`, `conception_lot77.md`, `conception_lot78.md` ;
- `conception_lot79.md` (sélection d'accès, `VUE_COMPLETE`) ;
- `conception_lot80.md` (plantages : intervalles nommés, préfixes évalués, agrégats parenthésés) ;
- `conception_lot81.md` (plantages : vues partielles) ;
- `conception_lot82.md` (patrons des sous-types anonymes) ;
- `conception_lot83.md` (plantages isolés, composants scalaires portés ; reste des plantages, § 5) ;
- `conception_lot84.md` (contrôles absents ; reste des « NOT RAISED », § 8) ;
- `conception_lot85.md` (accès avant élaboration) ;
- `conception_lot86.md` (alias en avant, `STANDARD` utilisateur, accès nul, discriminants ; suite, § 7) ;
- `conception_lot87.md` à `conception_lot89.md` (contrôles) ;
- `conception_lot90.md` (représentation : modèle aligné, changement de représentation, collections ; limites, § 6) ;
- `conception_controles_intervalle.md` ;
- `conception_runtime_fichiers.md` (lot 71) ;
- `conception_macros_adresses.md` (lot 72) ;
- `conception_lot73.md`, `conception_lot74.md`, `conception_lot76.md`.

Les notes de témoins vont de `temoins.md` à `temoins_lot90.md`.

**Chiffres de référence** (PASSED, T1 et T2 identiques sauf mention) :

| Lot | 15 | 30 | 45 | 52 | 55-57 | 59 | 62 | 64 | 65 | 66 | 67 | 68 | 69 | 70 | 71 | harnais 72 | 72 | 73 | 74 | 75 | 76 | 77 | 78 | 79 | 80 | 81 | 82 | 83 | 84 | 85 | 86 | 87 | 88 | 89 | 90 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| PASSED | 635 | 765 | 933 | 974 | 979 | 1 021 | 1 063 | 1 114 | 1 177 | 1 214 | 1 243 | 1 252 | 1 258 | 1 265 | 1 296 | 1 332 | 1 364 | 1 375 | 1 377 | 1 377 | 1 383 | 1 406 | 1 416 | 1 420 | 1 434 | 1 443 | 1 448 | 1 452 | 1 466 | 1 471 | 1 479 | 1 496 | 1 517 | 1 537 | **1 559** |

Points fixes successifs, en octets :

| Lot | 62 | 66 | 69 | 70 | 71 | 72 | 73 | 74 | 75 | 76 | 77 | 78 | 79 | 80 | 81 | 82 | 83 | 84 | 85 | 86 | 87 | 88 | 89 | 90 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Point fixe | 9 918 608 | 10 135 144 | 10 249 216 | 9 911 184 | 9 945 992 | 9 942 688 | 10 004 016 | 10 009 312 | 10 009 312 | 10 018 024 | 10 045 424 | 10 088 624 | 10 079 400 | 10 100 256 | 10 105 496 | 10 145 608 | 10 196 784 | 10 255 712 | 10 362 896 | 10 408 424 | 10 484 504 | 10 720 168 | 10 828 424 | 10 945 232 |

Remarques sur les campagnes :

- **Lot 72.** 30 cd5* et c74401d, c85007e gagnés. Restaient parmi les cd5* : cd5003c/d/h (BIND), cd5003f, cd5003i, cd5011s.
- **Lot 73.** Gagnés : c24201a, c45232a, ca1107a, ca5003b, cd5003d, cd5003h, cd7101b, cd7103d, cd7104b, ce3102b, ce3107a. Non applicables légitimes : c96005b, ce2203a, ce2403a.
- **Lot 74.** Gagnés : cd5003c, cd5003f.
- **Lot 76.** Gagnés : c23003b/c/g/h/i/j.
- **Lot 77.** Gagnés : c41321a…c41328a, c45262d, c49024a, c83025c, c83030c, c83051a, c84008a, c86006a/b/c/d/g, ca2009d, cc1305b, cc3019a, cd5003i.
- **Lot 78.** Gagnés : c32107c, c64104n, c64104o, ca3011a, cc1111a, cc1204a, cc1307a, cc3123b, cc3407d, cc3606b. ca2009c et ca2009f deviennent `NA_REJET` (règle du harnais).
- **Lot 79.** Gagnés : c37006a, c38102b, c38102c, c38104a.
- **Lot 80.** Gagnés : c36205k, c36305a, c37008b, c41207a, c41403a, c42007g, c42007k, c43204f, c43205j, c43205k, c47002d, c64105e, c64105f, c74206a. Quinze tests ne plantent plus mais échouent autrement (contrôles surtout ; `conception_lot80.md` § 6).
- **Lot 81.** Gagnés : c34009a, c34009g, c38102a, c74207b, c74306a, c83031c, cd1009v, cd5011s, cd7202a. Sept tests ne plantent plus mais échouent autrement (`conception_lot81.md` § 4).
- **Lot 82.** Gagnés : c38002a, c38002b, c38201a, c41104a, c43214f. c48009h ne plante plus mais échoue (contrôle de la contrainte d'allocateur).
- **Lot 83.** Gagnés : c37007a, c43214a, c74302b, c83031a. c32117a et c34004c ne plantent plus mais échouent (contrôle de discriminant ; `T'BASE'FIRST` d'un fixe dérivé). T2 grandit de 0,5 % par le code ajouté (et non par des contrôles neufs : `T_a` = T2t ; correctif dans `conception_lot84.md` § 7).
- **Lot 84.** Gagnés : c32112a, c32112b, c34005c, c34005f, c34005l, c34005o, c48007c, c48009a, c48009h, c52013a, c65003a, c65003b, c74409b, cc3128a. Premier lot dont les contrôles neufs s'appliquent au code de TLALOC : `T_a` ≠ T2t (−32 968 octets, 1 161 levées de fin de fonction).
- **Lot 85.** Gagnés : c39006a, c39006b, c39006c, c39006d, c39006g. TLALOC : 1 165 drapeaux d'élaboration, +107 Ko.
- **Lot 86.** Gagnés : c34007m, c41105a, c41304a, c46053a, c47008a, c86003a, cb7003a, cc3127a. c32113a, c37209b, c37211c s'assemblent mais échouent (discriminants de privés). c32001e passe de FAILED à EXEC_EXCEPTION (objets multiples, défaut connu révélé).
- **Lot 87.** Gagnés : c34002a, c35503b, c35503c, c35503e, c36104a, c36104b, c36172a, c36172b, c36204c, c36301a, c37211a, c37211b, c37211c, c38005a, c38005b, c38005c, cc1221b. TLALOC : 1 090 drapeaux d'élaboration (1 165 au lot 86).
- **Lot 88.** Gagnés : c36204b, c36304a, c37210a, c37211e, c41204a, c42005a, c42006a, c42007a…e, c43205e, c45342a, c45344a, c48008b, c48008d, c52102a…d. Le prototype d'une correction en ligne des bornes de « & » faisait 13,1 Mo (+25 %) : correction déplacée dans `CONCAT_STRING`.
- **Lot 89.** Gagnés : c32117a, c37008a, c45343a, c45345a/c/d, c45347a…d, c46054a, c47007a, c48009e/f, c52012a/b, c61008a, c62009a, c64104c, c64105a.
- **Lot 90.** Gagnés : c46051c, cd1009a/h/i/n/o/p/q/x/y/z, cd3014f, cd3015e/f/k, cd4041a, cd4051a/b/c, cd4061a, cd7204c, cd7205c. Tous les tests `cd` à verdict passent, hors tasking, retirés et cd7101g.
- **Divergences T1/T2.** c36202c seul (gnat : `'VALUE` hors INTEGER). cc1304b et cc1018a alternaient entre FAILED et EXEC_EXCEPTION.

## 2. Règles de travail convenues

- **Format de livraison du code Ada 83.** Par défaut : texte d'ancre, bloc à remplacer éventuellement, bloc à insérer, dans un `.md` à sections titrées (par fichier, puis par sous-programme). Un module entier seulement si on en convient ponctuellement.
- **Mise en forme.** Tabulations équivalentes à 10 blancs, style aéré de l'utilisateur. Exception : le `GET` réel de `text_io.adb`, indenté en blancs.
- **Livrables d'un lot.**
  - Le `.md` ancre/blocs, un `.patch` relatif à l'état précédent, les témoins.
  - L'utilisateur applique et commite lui-même. **Ne jamais pousser sur GitHub.**
  - Dans la session, les lots sont commités localement dans le clone, sans pousser.
- **Ne jamais modifier les réglages du système.** Copies privées des exécutables (`patch_memsz.py`).
- **Critère d'acceptation d'un lot.**
  - Campagne ACVC complète, 0 PASSED perdu, sur T1 et sur T2.
  - Témoins repassés avec T1 et T2.
  - Point fixe T2 = T3.
  - « Mêmes sources, deux compilateurs » : `T_b` = T2t ; tout `T_a` ≠ T2t doit être expliqué.
  - fasmg assemble TLALOC entier (`-p50`).
- **Amorçage chez l'utilisateur.** Il compile les sources d'un lot (runtime compris) avec son T2 du lot précédent : pas de construction que ce T2 compile mal (§ 0.4).
- **Avant de coder une zone nouvelle,** une courte note de conception validée. Un prototype non livré peut mesurer le gain avant validation.
- **Contraintes Ada 83 du frontal.**
  - Déclarations d'objets avant les corps.
  - Pas de `**` dans les intervalles NATURAL.
  - Plusieurs choix d'un agrégat doivent être statiques.
  - Choix nommés avec `others` seulement dans certains contextes.

## 3. Remonter l'environnement

Disposition, avec `R=/home/claude` :

- `$R/tlaloc` : le clone ;
- `$R/outils` : les scripts ;
- `$R/campagne` : les exécutables ;
- `$R/camp_*` : les campagnes ;
- `$R/temoins` : les témoins ;
- `/tmp/autoroot*` : les autocompilations ;
- `$R/livraison/lotNN` : les livrables.

### 3.1 Installation

1. `sudo apt-get update` puis `sudo apt-get install -y gnat-13 gprbuild gdb` (Ubuntu 24.04).
2. Cloner le dépôt dans `$R/tlaloc` (`git clone --depth 30 https://github.com/Team-Ada-83-TLALOC/ada-83-tlaloc-compiler`).
3. Recréer `acvc_campagne/` (ignoré par git) avec les trois fichiers du harnais : `claude/outils/campagne_acvc.py`, `claude/outils/macros_tlaloc.dfs`, `claude/outils/fcndecl_tlaloc.ada`.
4. Recréer les scripts de `claude/outils/scripts_session*.md` dans `$R/outils` (les versions du lot 77 remplacent les anciennes de même nom).

### 3.2 Les scripts

| Script | Rôle |
|---|---|
| `build_essai.sh` | construit `$R/campagne/T1x.exe` (gnat, 30 s) ; copier sous un nom propre avant `prepare` |
| `autocomp.sh <T1.exe> [racine]` | T1 → T2t, T2 → T3, avec `BIND TLALOC` par chaque compilateur ; `cmp` (« POINT FIXE OK ») |
| `deux_compilateurs.sh <T2_ancien> <T2t> [racine]` | `T_a`, `T_b` (« mêmes sources, deux compilateurs »), avec BIND |
| `temoin.sh fichier.ada [UNITE] [nb_lignes]` | passe un témoin (`C=` campagne, `T1=` exécutable) ; compile d'abord les unités `<témoin>_0.ada`… |
| `tous_temoins.sh` | tous les témoins du répertoire `$R/temoins` (172 ; neuf fichiers sans verdict REPORT, voir `temoins_lot77.md`) |
| `essai_multi.sh UNITE f1.ada …` | compile, lie, exécute un essai dans `/tmp/multi_UNITE` |
| `essai_acvc.py <campagne> test…` | rejoue des tests ACVC sans toucher à `resultats.tsv` |
| `faire_lot.sh N "Titre"` | `lotN.patch` et `lotN_blocs.md` dans `$R/livraison/lotN` (blocs de `src/` et, depuis le lot 87, de `bin/`) ; puis `titres.py` ; `git add -N` pour les témoins nouveaux |
| `compare_camp.py ref.tsv nouv.tsv` | PASSED, verdicts, perdus, gagnés |
| `pile_t2.py` | chaîne d'appels d'un T2 (levée ou SIGSEGV), par gdb et la carte `CODE /MAP` |
| `localise.py <campagne> [tests]` | rejoue les plantages ; site gnat et message de l'expanseur, à trier par site (lot 80) |
| `trace_t1.sh <test> [campagne]` | pile gnat décodée d'un plantage de T1 sur un test ACVC (lot 80) |

Les témoins sont dans `tests_TLALOC/` du dépôt : copier `*.ada` dans `$R/temoins`. Un témoin attendant un comportement non conforme au LRM se récrit (lots 85, 88).

### 3.3 Campagnes

- `campagne_acvc.py --campagne <rep> prepare --tlaloc <exe>`, frais pour chaque compilateur. Ne pas employer `--t1`.
- Puis `lance`. Une campagne interrompue reprend avec `lance` : les tests déjà dans `resultats.tsv` sont gardés.
- **Piège.** `lance --refaire` réécrit `resultats.tsv` avec les seuls tests lancés.
- Un répertoire de campagne ne se supprime pas : prendre toujours un nom neuf.
- **Piège (lot 77).** `pkill -f "campagne camp_X lance"` tue aussi le `bash -c` qui enchaîne les campagnes.
- Durées sur 2 cœurs : environ 20 min pour une campagne T1, 25 min pour T2 ; autocompilation 1 min 30, deux compilateurs 3 min, fasmg 2 à 3 min.
- Commande fasmg : `cd /tmp/autoroot86k/bin/ADA__LIB ; ./fasmg -p50 ./TLALOC.X86_64LFAS ./T2f.exe`.
- `temoin.sh` et `essai_multi.sh` : `T1=` doit désigner une copie passée par `patch_memsz.py`. Sinon, ne pas passer `T1=` : l'exécutable de la campagne (`C=`) est déjà patché.

### 3.4 Pièges toujours valables

- `prepare` est à refaire à chaque compilateur, sinon la base de TEXT_IO est périmée (`lance` le refuse).
- Une campagne T2 a son propre `diana.bin` : passer les témoins avec `C=` d'une campagne préparée avec T2.
- Ne jamais lancer `lance` sur une campagne en cours.
- **Encodages.**
  - `sem_phase` est en CRLF (`idl-sem_phase.adb` lui-même est en LF).
  - Les fichiers de l'expanseur sont en LF, en UTF-8 pour la plupart (`file` le dit).
  - Python : lire et écrire en `latin-1` (aller-retour sans perte), toujours avec `newline=''`.
- `ulimit -s 1048576` avant un `CODE` à la main.
- Le compteur `T` d'`ADA__LIB.CTL` est à remettre avant chaque autocompilation (`autocomp.sh` le fait). **Il ne doit pas dépasser 32 767** : au-delà, l'estampille passe en nœud `DN_NUM_VAL` et les noms de fichiers `$$$` (3 caractères en base 32) bouclent ; tout `COMPILE` échoue alors (END_ERROR, discriminant check `idl.adb:652`, `'VALUE` illisible). Vu au lot 79 chez l'utilisateur, avec `T 32756` dans le `ADA__LIB.CTL` du commit `a450d7f` ; remède : remettre `T` à 1.
- `TLALOC.X86_64LFAS` est la sortie de `BIND TLALOC` (lot 75). Un T2 antérieur au lot 73 ne produit pas de `.WFINC` et ne peut plus relier TLALOC.
- Chaque sous-unité produit un `<unité>.WFINC` à côté de son `.FINC` (lot 73).
- Après une modification du runtime, compiler l'unité à la main et chercher `col `.
- Le pilote annonce « cannot open » pour **toute** NAME_ERROR d'une compilation.
- Noms de fichiers de bibliothèque : toujours `NOM_DE_FICHIER( base ) & extension` (lot 76).
- Étiquettes figées des primitives du corps de STANDARD (`CONCAT_STRING_L8`…) : pas de `NEW_LABEL` de plus avant elles.
- **Ada 83 dans les essais :** pas d'objet après un corps ni après une instanciation ; un actuel générique est une marque de type, pas une indication de sous-type.

## 4. Autocompilation et chaînes d'assemblage

- TARGET_CODE est la chaîne de référence pour T2 et le point fixe.
- fasmg assemble TLALOC entier en 21 ou 22 passes (`-p50` ; 22 depuis le lot 80). C'est la chaîne de `comp_TLALOC` chez l'utilisateur, plus stricte sur les namespaces (VARzone, lot 64 bis).
- `comp_TLALOC` continue après un échec de fasmg avec un ancien `T2.exe` : préférer `autocomp.sh`.
- La croissance de T2 mêle le code ajouté et le changement de génération : seul le second compte, d'où « mêmes sources, deux compilateurs ».
- **Un T2 qui plante alors que T1 passe** (lot 77) : soupçonner une forme mal codée par l'expanseur dans le code neuf (§ 0.4). `pile_t2.py` donne la routine, la carte et `objdump` l'instruction.

## 5. Connaissances techniques utiles

**Chaîne.** `COMPILE` (frontal + expanseur → `.FINC` en LLIR, macros fasmg ; WRITE_LIB après l'expanseur), puis `BIND`, puis `CODE` (TARGET_CODE ou fasmg).

**Génériques (lots 63 à 70, 77, 78).**
- Toute instance est une copie du corps (`GEN_SUBS.FAIRE_COPIE`) ; les corps génériques et leurs sous-unités ne sont jamais codés.
- Une fiche délimite les nœuds propres à un corps : intervalle syntaxique, intervalle sémantique, et depuis le lot 77 les intervalles `AUTRES` (copies différées d'instanciations modèles).
- La table de chaque instance copiée est gardée (`INSTANCES`) ; la copie d'un générique déclaré dans une instance prend le corps original, avec cette table comme parent (`TRADUIRE`).
- Une sous-unité d'un corps générique est greffée à la place de sa souche dans les copies ; un corps n'est copié qu'une fois toutes ses souches greffées (lot 78). Les sous-unités chargées pour la copie (`CHARGEE_POUR_COPIE`) sont sautées par `FIX_WITH_CLAUSES` et `CANCEL_TRANS_WITHS`.
- Contrôle de mise au point : `CONTROLE_COPIES` en tête du corps de `GEN_SUBS`.

**Clauses d'adresse (lot 72).**
- Un objet à clause d'adresse (`SM_ADDRESS`) est désigné par une cellule-adresse.
- Scalaire ou accès : `LIx` / `SIx lvl, X_disp, 0`. Le prédicat est `CODI.EST_INDIRECT`.

**Littéraux réels et valeurs statiques.**
- Un littéral est transmis tel quel (`LIF 16#F.FF#E+2`) et converti par `TARGET_CODE.LEX.CLASSIFY`.
- Une valeur statique passe par `FIXES.CODE_VALEUR_STATIQUE` (lot 73).

**Flottants.** `FLOAT` et `LONG_FLOAT` sont portés en double ; un FLOAT occupe 4 octets IEEE dans un fichier (lot 71). `CVTFI` tronque, `CVTFIR` arrondit.

**Contrôles de gamme (lot 66).** `CODE_RANGE_CHECK` ; un objet à contrainte écrite a son patron `_X__sta`.

**LLIR.**
- Chargements et rangements : `LI`, `LD` / `LID` / `LA`, `SA` / `SD`, `LVA` (`LVA , d` : sommet + d, **sans chargement**), `LIVA lvl, X, d` ([X] + d), `LIx` / `SIx`.
- Pile : `DUP`, `DROP`.
- Comparaisons et branchements : `CEQ` / `CNE` / `CLT` / `CGT`, `BT` / `BF` (octet bas seul).
- Blocs mémoire : `BLKMOV` (@DST, LEN, @SRC), `BLKCMP`.
- Allocation : `HEAP_ALLOC`, `CO_VAR`.
- Un paramètre composite est passé par l'adresse d'un doublet (`SELARG…_disp`, `__u`) ; l'appelé fait `LA 2, -P_ofs` puis `LA`.

**Patrons de tableaux.**
- Contraint : cellules `SIZ__`, `_COMP_SIZ`, `_FST_N`, `_LST_N`, `_SIZ_k`…, et `use__info`. Pas de `size`.
- Non contraint : `SIZ__ = −1`, et des déplacements `COMP_SIZ`, `FST_k`, `LST_k`, `SIZ_k`.
- Bornes d'un intervalle discret : toujours `CODE_DISCRETE_RANGE_BOUND` (trois formes : `L .. H`, `X'RANGE`, marque de sous-type ; lot 80). Agrégat éventuellement parenthésé : `CODI.AGREGAT_NU` (lot 80). Valeur statique d'une expression quelconque : `CODI.VALEUR_OU_VIDE` (lot 81).
- Vue d'un type : `CODI.VUE_COMPLETE` pour une vue partielle (privé, incomplet ; lot 79), `CODI.FULL_TYPE_VIEW` pour la représentation (suit aussi `SM_DERIVED` et l'accès contraint). Un sous-type d'indice se lit `D( SM_RANGE, CODI.VUE_COMPLETE( IDX ) )` (lot 81).
- Nom d'un patron : toujours `TYPE_INFO_STR`, jamais fabriqué à la main. Un sous-type anonyme tableau d'un type d'accès ou d'un composant porte le nom de son porteur (`_A__desig`, `_T__comp`, `CODI.SUFFIXE_PORTEUR`), posé par le frontal sur le nœud neuf de la contrainte ; `DECLARATIONS.ELABORER_PATRON` l'élabore (lot 82). Lot 83 : aussi le composant scalaire à intervalle écrit (`FST`, `LST`), lu par `CODE_RANGE_CHECK` et la conversion vers tableau. Lot 84 : énumérations, et désigné scalaire (`_A__desig`, élaboré par `CODE_ACCESS_DECL`).
- Corps de fonction : `CODE_BLOCK_BODY` émet la levée de `PROGRAM_ERROR` après les instructions et après les handlers (LRM 6.5), sauf corps en code machine (lot 84). Une fonction de TLALOC ou du runtime qui finit sans `RETURN` lève désormais.
- Accès avant élaboration (lot 85, LRM 3.9) : un sous-programme à déclaration séparée a un drapeau `<SP>_Ln__elab` (`CODI.DRAPEAU_ELABORATION`, même règle aux trois sites), testé à l'entrée du corps. Niveau : `CUR_LEVEL`, jamais `CD_LEVEL` de la déclaration (copie d'instance de générique de bibliothèque). **Un témoin ou un essai qui appelle une fonction avant l'élaboration de son corps est erroné** : il lève `PROGRAM_ERROR`.
- Trampolines du fichier principal (`BIND`) : `ce_raise_`, `ne_raise_`, `pe_raise_` (lot 85).
- Le `STANDARD` prédéfini se reconnaît par `CODI.EST_STANDARD_PREDEFINI` (sans région, ou de région `_STANDRD`), jamais par son seul nom : un paquetage utilisateur peut s'appeler `STANDARD` (lot 86).
- TARGET_CODE (lot 86) : une affectation `X = A.B` dont la cible est définie plus loin est différée et résolue dès que possible en P2 ; `STANDARD.x` est cherché d'abord depuis la racine.
- Déréférence : `EXPRESSIONS.CONTROLE_ACCES_NUL` là où la valeur d'accès est en sommet de pile (lot 86). Contrainte record : `CODE_RECORD_CONSTRAINT_CHECK` (lot 86).
- Un nom de type est à émettre avec `REGIONS_PATH` : sans chemin, il ne se résout que dans l'espace de noms du type (lot 77).

**Option B, Q1b, marques sur `CD_ALIGNMENT`, agrégats, information d'un composant, constantes différées, `SUBTYPE S IS T` scalaire** : inchangés, voir la passation du lot 76 et les notes de conception.

**Diagnostics.**
- « L'ATTRIBUT CD_LEVEL … N'EST PAS UN ENTIER » : nœud jamais compilé par l'expanseur.
- « PAS D ATTRIBUT X DANS [DN_…] » dans un `.FINC` : `D` sur un nœud d'un autre genre ; la trace gnat de T1 donne le site.
- Outils : `pile_m.sh`, `marquer.py`, `pile_t2.py`.

## 6. Directions, dans l'ordre

1. Famille la plus nombreuse, discriminants (c37, 11 tests) ; puis types dérivés (c34, 10) et agrégats (c43, 8). Contrôles absents restants (`conception_lot89.md` § 8) : composant de record à intervalle dynamique (c37005a) ; composant de variante absent (c41304b) ; sous-agrégat ou littéral positionnel dans un composant contraint (c42007f, c43205f, c43206a, c43004b/c) ; indices de 64 bits (c43215a/b, c36303a) ; valeur universelle hors du type d'un formel (c46014a) ; tranche cible hors bornes (c52104x, c52103x) ; discriminants (c37008c, c37209b, c32113a ; type incomplet c37214a, c37216a ; objets multiples c32001c/d/e, c37003a).
2. Plantages restants : accès dérivés (c34007d/g/p/s), `STORAGE_ERROR` sur débordement de pile (cb1010b/c/d), c37213l, c64103a/b ; conversions vers tableau à composants records (c46043a, c46044a) ; unités de bibliothèque nommées `STANDARD` (c86002a/b) ; `SUBTYPE S IS T` d'un formel (cc1301a, cc3605a).
3. Restes de la représentation, sans test ACVC en attente (`conception_lot90.md` § 6) : `PRAGMA PACK`, champs de bits hors du mot unique, changement de représentation d'un record compact ou composite.
4. Traîne des résultats faux : restes des records dynamiques, symboles introuvables, suites de la conversion vers un type tableau, égalité des records à trous.

## 7. Autres défauts connus

- **Révélés au lot 90.** Le nœud d'alignement d'une clause de record existe toujours, à expression vide sans `at mod` ; la dérivation recopie la clause d'un record (nœuds distincts : comparer composant par composant) ; le résultat scalaire d'une conversion non contrôlée était rangé à sa taille, l'appelant le lisant en 64 bits.
- **Révélés au lot 89.** `ACREC3 (R).D`, sélection sur une conversion : TROU `RECURSE_SELECTED` ; lire `D( SM_VALUE, E )` sur une expression quelconque fait planter l'expanseur — passer par `CODI.VALEUR_OU_VIDE`.
- **Révélés au lot 88.** Le frontal laisse `SM_EXP_TYPE` vide sur un littéral chaîne : le contexte est donné par chaque site de l'expanseur ; `CONCAT_STRING` garde `1 .. N` quand `L'FIRST < 1` ; un littéral nul hors d'une déclaration d'objet garde `1 .. 0`.
- **Révélés au lot 87.** ~~Le frontal perd la contrainte d'un sous-type d'accès anonyme~~ : faux diagnostic, c'était `FULL_TYPE_VIEW` qui suit l'accès contraint (corrigé au lot 88) ; bornes d'indice rangées sur 32 bits : un indice de 64 bits n'est pas contrôlé (c36303a) ; un intervalle `MARQUE RANGE L .. R` de choix d'agrégat ou de tranche est évalué deux fois (contrôle en tête, puis relecture).
- **Révélés au lot 86.** Unité de bibliothèque nommée `STANDARD` (c86002a/b) ; formel `in` d'accès déréférencé sans contrôle de nullité.
- **Révélés au lot 85.** Corps propre d'une sous-unité : pas de test d'élaboration ; instanciation d'un générique avant l'élaboration de son corps : pas de contrôle propre.
- **Révélés au lot 84.** Objet formel d'un type tableau formel : garde la base de l'actuel (l'étendre fait planter cc1224a) ; contrainte d'une indication d'accès dans un allocateur (c48008b/d).
- **Révélés au lot 83.** `T'BASE'FIRST` d'un fixe dérivé à contrainte (c34004c) ; `T'FORE` à bornes dynamiques (c34004a) ; formel privé à actuel tableau contraint : l'objet formel reçoit la base (c74409b) ; indexation d'une conversion `UA (X) (3)` : plantage dans `CODE_INDEXED` (`SM_DEFN` lu sur la conversion).
- **Révélés au lot 82.** Contrainte d'un allocateur non contrôlée contre le sous-type désigné (c48009h). Sous-types anonymes non tableaux (record ou accès contraint en désigné ou en composant) : pas de porteur, la règle s'étendrait de même.
- **Révélés au lot 81.** Objets multiples `R1, R2 : REC (F (1), G (1))` : contrainte non évaluée pour chaque objet (c32001c/d/e) ; SIGSEGV sur un accès dérivé d'un tableau non contraint (c34007d/g) ; `DELAY` non filtré par le harnais et non fait (c96001a, c96008a).
- **Révélés au lot 80.** Sous-type composant à bornes dynamiques : corrigé au lot 82 (c43214f), sauf pour des objets multiples (c32001b) ; symbole `PKG._PERSON` introuvable pour l'agrégat qualifié d'un privé limité (c47008a).
- **Révélé au lot 79.** Défaut chaîne d'un composant (`S : STRING (1 .. 4) := "ABCD"`) émis à chaque élaboration sous le même nom `ANON_l_c` : symbole dupliqué au CODE (essai `strdef1`, c43106a).
- **Révélés au lot 78.**
  - Discriminants d'un record affecté à l'initialisation d'un objet contraint : non contrôlés (essai `gin1`, cc3127a).
  - Valeur d'accès non contrôlée contre un sous-type désigné contraint (cc3128a).
  - Restes hors lot : cc1221b (`'WIDTH` dynamique) ; ca1022a, ca3006c/d, ca3009a (recompilation et bibliothèque).
- **Révélés au lot 77.**
  - TARGET_CODE déborde de la pile au lieu de signaler un `.FINC` inclus inexistant (vu sur ca3011a, corrigé au lot 78 pour ce cas).
  - Instance d'un générique déclaré dans une instance dont le corps n'est pas encore copié : refusée.
- **Révélés au lot 76.**
  - Une tranche en cible d'affectation n'est pas contrôlée (essai `sl1`).
  - Un programme principal de plus de 240 caractères aurait un exécutable au nom réduit, que le harnais ne cherche pas.
- **Clauses d'adresse.** Expression évaluée à la déclaration ; record dynamique ou tableau non contraint à clause d'adresse : TROU ; clauses d'adresse de sous-programme non faites.
- **Déréférence d'un accès nul.** Signal 11 au lieu de CONSTRAINT_ERROR (c34007m/p/s).
- **Concaténation.** Bornes de `S & ""` (c36304a) ; débordement non détecté (c45345a).
- **Frontal.** Paramètre de boucle d'un intervalle universel non typé INTEGER.
- **Agrégat de record construit en place.** Cible à moitié écrite si une exception survient en cours de route.
- **Symboles et TROU divers.** c36204a, c34005s, c41105a ; `F'RANGE` évalue deux fois ; `P.ALL := V` sur un sous-type anonyme.
- **TEXT_IO.** ce3208a ; `FIXED_IO.GET` inexact ; `FLOAT_IO.PUT` au-delà de 15 chiffres.
- **`SUBTYPE S IS T` sans contrainte.** Renommage de `XD_SOURCE_NAME` du nœud partagé (cc1224a, cc1301a, cc3605a, cc3240a).
- **Type dérivé d'un formel** (cc1227a, c35003b, c38102e) : re-dériver dans la copie, au frontal.
- **Divers.** `RETURN T'POS (X)` (PROGRAM_ERROR) ; `'WIDTH` d'un sous-type à bornes dynamiques (c35503b).
- **Agrégats et copies.** Choix valeur d'un sous-agrégat sans contrôles ; `others` évalué aussi pour les choix nommés (tableau de records dynamiques) ; agrégat qualifié vide multidimensionnel (c52103s sur T2) ; `X := P.V` non contrôlé ; taille maximale d'un record mutable à composant 2-D énorme.
- **Arithmétique universelle (`univ_ops`).** `VECTOR` jamais initialisés au-delà de `L`.
- **Attributs.** `'BASE'FIRST` d'un flottant ou fixe dérivé (c34003c) ; appartenance à une marque réelle.
- **`RETURN T (H + 1)`,** `T` tableau de chaînes : TROU `CODE_RETURN`.
