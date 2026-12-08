# Passation — expanseur TLALOC, campagne ACVC

*7 décembre 2026, après le lot 108. **Harnais élargi au lot 104** (tests à lettre de section) : **1 879 PASSED** en série C (T1 et T2 ; 1 869 aux lots 106 et 107, 1 857 au lot 105, 1 825 au lot 104, 1 614 avec l'ancien harnais), série A 116 (112 au lot 107), série B **1 173 / 1 397 justes** (harnais du lot 107 ; inchangée au lot 108 ; 1 132 au lot 106). Point fixe 12 176 600 octets. Avant l'élargissement : série B 1 005 / 1 218 au lot 103 (968 au lot 102, 951 au lot 101, 906 au lot 100, 883 au lot 99, 858 au lot 98, 815 au lot 97, 784 au lot 96, 714 au lot 95, 607 et 104 plantages au lot 94). Référence de l'ISA : `LLIR_hardware_support_V8.txt`.*

Cette passation reprend celle du lot 103. Le détail de chaque lot reste dans les `lotNN_blocs.md` livrés, et dans les notes de conception et de témoins du projet.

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
   - `claude/outils/scripts_session_lot95.md` : `edc.py`, `trace_b.sh`, `trace_bl.sh`, `iter_b.sh` (série B) ;
   - `claude/outils/scripts_session_lot96.md` : `SRC=` pour `autocomp.sh` et `deux_compilateurs.sh`, `iter_b.sh` à motif, durées mesurées.
   - `claude/outils/scripts_session_lot98.md` : `faire_lot.sh` sur `bin/` et `tests_TLALOC/`, un nom de campagne par essai `iter_b.sh`, contrôles du frontal sur les sources de TLALOC.
3. Les dernières notes : `claude/conception_lot108.md` et `claude/temoins_lot108.md` ; avant elles, celles des lots 107, 106, 105, 104, 103, 102, 101, 100, 99, 98, 97, 96, 95, 94, 93, 92, 91, 90, 89, 88, 87, 86, 85, 84, 83, 82, 81, 80, 79, 78 et 77.

### 0.2 Remise en route

1. Remonter l'environnement (section 3), environ 25 minutes. Le harnais et les scripts sont dans le projet (`claude/outils/`), à recopier tels quels.
2. Vérifier les chiffres du dernier lot appliqué (section 1).
3. Repasser les témoins avec `tous_temoins.sh`.

### 0.3 Où en sont les lots (6 décembre)

- **Lots 1 à 76 : appliqués par l'utilisateur et poussés.** Le dépôt GitHub est à `45b7b5d` (« acvc C 1300 tests passés »), soit le lot 76. Résumé de chaque lot en section 1.
- **Lots 77 à 91 : appliqués par l'utilisateur** (3 et 4 décembre) ; commits locaux `0be575c`, `3aa62c4`, `294ad37`, `82eb9f0`, `62424c4`, `4316f45`, `0926198`, `4c19f79`, `b6f283d`, `920fe2f`, `2b0276c`, `e3455eb`, `655ad44`, `7661546`, `87cc446`. Notes des lots 83 à 92 validées ; lot 91 confirmé chez l'utilisateur (1 571 PASSED). Consigne du 4 décembre (lot 92 validé) : continuer jusqu'à épuisement des tests relevant de la série C. Consigne du 3 décembre : passer les tests d'abord ; contrôler là où la sûreté l'exige ; omettre un test quand on prouve qu'il est inutile. Le lot 77 est poussé (`a450d7f`).
- **Harnais** (hors dépôt, dans `acvc_campagne/`) : `campagne_acvc.py` (règle du lot 78 : refus LRM 10.3 d'un test à `APPLICABILITY CRITERIA` → `NA_REJET`), `macros_tlaloc.dfs`, `fcndecl_tlaloc.ada`, aussi dans `claude/outils/`.
- **Lot 91** (appliqué) : discriminants et contraintes des composants ; 1 571 (+12), 176 témoins ; note `claude/conception_lot91.md`.
- **Lot 92** (note validée) : types dérivés et agrégats ; 1 591 (+20), 181 témoins ; commit local `ea588fa`, note `claude/conception_lot92.md`.
- **Lot 93, livré** : `lot93/lot93.patch` sur `ea588fa` (lot 92), `lot93/lot93_blocs.md`, note `claude/conception_lot93.md`, témoins `claude/temoins_lot93.md`, commit local `70fda17`, harnais `claude/outils/campagne_acvc.py`.
  - Traîne de la série C, petites familles. `SUBTYPE S IS T` ne renomme plus aucun nœud partagé (frontal), `CODE_SUBTYPE_DECL` en enveloppe ; sous-type contraint d'un privé non complété ; discriminant d'un formel nommé par l'actuel (`NOM_DESIGNATEUR`) ; marques en nom développé (`NOM_SIMPLE`) ; agrégats : sous-type d'indice d'une définition contrainte, contrôle des choix en une dimension (`CONTROLE_1D_STATIQUE`), bornes relues dans un patron (`CODE_AGGREGATE_INFO`, `INFO_PATRON`), intervalle nul, chaîne parenthésée (`CONTROLE_BAS_PARENTHESE`), appel par renommage ; contrainte record avant la valeur initiale (`PRE_EVALUER_CONTRAINTE`) ; paramètres des englobants d'une sous-unité ; bornes fixes d'un flottant ; `'MANTISSA` d'un fixe (LRM 3.5.9) ; `P.'C'` ; `"And"` ; `P.C` composite en contexte adresse.
  - Résultats : **1 607 / 1 607** (T1 `camp_93h` et T2 `camp_93ht2`, +16, 0 perdu ; c24113w/x/y et c46012s en `NA_REJET` par le harnais), 184 témoins (+ `soustype2`, `agrindice1`, `divers93`).
  - Point fixe 11 269 904 octets ; `T_b` = T2t, `T_a` ≠ T2t expliqué (bornes d'indice lues dans les patrons ; `ATTR_NBR` ne renomme plus `LINE_IDX`) ; fasmg 11 279 608 octets en 23 passes.
- **Lot 93, confirmé chez l'utilisateur** (1 606 avec l'ancien harnais ; 1 607 avec celui du lot 93). Consigne du 4 décembre au soir : traiter les quatre points indispensables (code faux, CONSTRAINT_ERROR à tort, plantages des dérivés de formels, contrôle de variante), puis examiner les séries B et A. Le tasking viendra plus tard ; indices de 64 bits, énumérations de plus de 256 littéraux, unité `STANDARD`, bibliothèque et `DELAY` sont laissés de côté.
- **Lot 94, livré** : `lot94/lot94.patch` sur `70fda17` (lot 93), `lot94/lot94_blocs.md`, note `claude/conception_lot94.md`, témoins `claude/temoins_lot94.md`, commit local `e3fc9ec`, harnais `claude/outils/campagne_acvc.py` (`--serie a`, `.ads`/`.adb`) et `claude/outils/b_campagne.py` (série B, neuf).
  - Contraintes des composants dans l'ordre (`INSERE_LES_CHAMPS`) ; chemin complet des objets dans un namespace de paquetage (`DANS_PAQUETAGE`) ; une évaluation par objet (`ELABORER_ACCES_ANONYME`, `ELABORER_COMPOSANT_ANONYME`, `PRE_EVALUER_CONTRAINTE` pour une valeur d'appel, `CHOIX_DE_L_INTERVALLE`) ; dérivés de formels (frontal `COMPLETER_DERIVE_DE_FORMEL`, bornes entières lues dans le patron du formel, `'SMALL` flottant par le modèle) ; contrôle de variante (`CONTROLE_VARIANTE`) ; `'AFT` d'un fixe (frontal, LRM 3.5.10).
  - Résultats : **1 614 / 1 614** (T1 `camp_94n`, T2 `camp_94nt2`, +7, 0 perdu), 195 témoins (+ `ordre94`, `divers94`).
  - Point fixe 11 385 152 octets ; `T_b` = T2t, `T_a` ≠ T2t expliqué (59 contrôles de variante dans `IDL.PAR_PHASE`, un sous-type composant anonyme) ; fasmg 11 394 960 octets en 23 passes.
  - Série A (`camp_94n_a2`) : 92 / 99. Série B (`camp_94n`, `resultats_b.tsv`, `RAPPORT_B.txt`) : 599 + 8 justes, 61 arrêts syntaxiques, 1 refus à tort, 445 manques, 104 plantages du frontal (`conception_lot94.md` § 7).
- **Consignes du 5 décembre.**
  - Série B examinée (`conception_lot95.md` § 1 à 4). Ordre validé : plantages du frontal, puis concordance des actuels génériques, puis types privés.
  - **La campagne B entre dans le critère d'acceptation de chaque lot**, sur T1 seulement (`compare_b.py`, § 2).
- **Lot 95, livré** : `lot95/lot95.patch` sur `e3fc9ec` (lot 94), `lot95/lot95_blocs.md`, note `claude/conception_lot95.md`, témoins `claude/temoins_lot95.md`, commit local `d288925`, harnais `claude/outils/b_campagne.py` (plantage de l’expanseur = B_MANQUE) et `claude/outils/compare_b.py` (neuf), scripts `claude/outils/scripts_session_lot95.md`.
  - Plantages du frontal : `IDL.A_ATTRIBUT` ; gardes sur les définitions en erreur, les noms illégaux, UARITH ; erreurs signalées au lieu de lever ; instanciation circulaire (arcs d'instanciation) ; type circulaire.
  - Concordance des actuels génériques, LRM 12.3.2 à 12.3.5 : `INSTANT.VERIFIER_ACTUEL_TYPE`. Seuls les types de base et le caractère contraint sont contrôlés ; l'égalité des contraintes relève de l'instanciation.
  - Types privés avant leur déclaration complète, LRM 7.4.1 : `REQ_UTIL.EST_EN_ATTENTE`, en dix lieux.
  - Expanseur : composant d'article d'un type dérivé d'un privé hors du paquetage (`FULL_TYPE_VIEW`).
  - Résultats :
    - séries C et A : **1 614 / 1 614** (T1 `camp_95q`, T2 `camp_95qt2`, 0 perdu) ; série A 92 / 99 ;
    - série B : 704 + 10 justes, 442 manques, 0 plantage (+107 justes, −104 plantages) ;
    - 196 témoins (+ `legal95`).
  - Point fixe 11 447 984 octets ; `T_a` = T2t, `T_b` = T2t ; fasmg 11 457 744 octets en 23 passes.
- **Lot 95, appliqué et poussé par l'utilisateur** (5 décembre, commit `062874b`, « acvc série C fin série B début »). Les références du lot 95 ont été rejouées dans la session du lot 96 : `camp_95r` (C 1 614, B 704 + 10), `camp_95r_a` (A 92 / 99), point fixe 11 447 984 octets retrouvé.
- **Note du lot 96 validée** (5 décembre) : opérateurs (6.7), variable exigée (5.2, 6.4.1, 12.3.1), types limités (7.4.4), dans cet ordre.
- **Lot 96, livré** : `lot96/lot96.patch` sur `062874b` (lot 95), `lot96/lot96_blocs.md`, note `claude/conception_lot96.md`, témoins `claude/temoins_lot96.md`, commit local `acad516`, scripts `claude/outils/scripts_session_lot96.md`.
  - Tout dans le frontal. `NOD_WALK.VERIFIER_OPERATEUR` (6.7) ; `REQ_UTIL.EST_VARIABLE` aux affectations, aux actuels `out` / `in out` (`RED_SUBP.RESOLVE_SUBP_PARAMETERS`) et aux objets génériques `in out` ; articles limités par leurs composants, dans la vue du composite (`COMPOSANT_LIMITE_ICI`, LRM 7.4.2) ; `"="` prédéfini d'un composite limité par un privé en attente, jugé à l'emploi (`RED_SUBP.VERIFIER_EGALITE_LIMITEE`) ; paramètres `out` d'un type limité (`VERIFIER_PARAMETRES_OUT`) ; complétion d'un privé (`VERIFIER_COMPLETION`).
  - Résultats :
    - séries C et A : **1 614 / 1 614** (T1 `camp_96m`, T2 `camp_96mt2b`, 0 perdu) ; série A 92 / 99 ;
    - série B : **774 + 10 justes**, 372 manques, 0 plantage (+70 justes ; lignes `ERROR` manquées 2 866 → 2 077) ; **référence B du lot 97 : `camp_96m/resultats_b.tsv`, copie `claude/outils/resultats_b_lot96.tsv`** ;
    - 186 / 196 témoins avec T1 et T2 (+ `legal96` ; `der4`, `neq1`, `neq2`, `geninst5` récrits : ils étaient illégaux, LRM 6.7).
  - Point fixe 11 516 216 octets ; `T_a` = T2t, `T_b` = T2t ; fasmg 11 525 976 octets en 23 passes.
- **Lot 96, appliqué par l'utilisateur** (5 décembre, 17 h 43 : « patché ici et recompilé »). Consigne : poursuivre au lot 97 dans l'ordre proposé (`conception_lot96.md` § 11).
- **Lot 97, livré** : `lot97/lot97.patch` sur `acad516` (lot 96), `lot97/lot97_blocs.md`, note `claude/conception_lot97.md`, témoins `claude/temoins_lot97.md`, commit local `7881868`.
  - Frontal : conformité des parties formelles et discriminantes (`DEF_UTIL.IS_COMPATIBLE_EXPRESSION`, qui était un stub ; mode `in` écrit ou non ; partie discriminante répétée ; sous-unité contre sa souche, `NOD_WALK.CORPS_DE_SOUS_UNITE`) ; marque d'une conversion en actuel `out` ; renommage d'objet (objet exigé, `EST_VARIABLE (CONSTANTE_PERMISE)`) ; modes des renommages et des sous-programmes formels (`HOM_UNIT.MEMES_MODES`) ; sous-composant dépendant d'un discriminant (`REQ_UTIL.DEPEND_DE_DISCRIMINANT`, renommage et objet générique `in out`) ; choix statiques d'agrégat (`AGGRESO.CONTROLER_CHOIX`) ; types incomplets (`REQ_UTIL.INCOMPLET_EN_ATTENTE`).
  - `ERR_PHASE` : marge du `^ col` bornée à 300 (b22001a : 60 s → 70 ms).
  - Résultats :
    - séries C et A : **1 614 / 1 614** (T1 `camp_97n`, T2 `camp_97nt2`, 0 perdu) ; série A 92 / 99 ;
    - série B : **802 + 13 justes**, 341 manques, 0 plantage (+31 ; lignes `ERROR` manquées 2 077 → 1 557) ; **référence B du lot 98 : `claude/outils/resultats_b_lot97.tsv`** ;
    - 187 / 197 témoins avec T1 et T2 (+ `legal97`).
  - Point fixe 11 619 200 octets ; `T_a` = T2t, `T_b` = T2t ; fasmg 11 628 976 octets en 23 passes.
- **Lot 97, appliqué par l'utilisateur** (5 décembre : « la recompilation passe, les tests sont en cours en local ; tu peux avancer sur la suite »).
- **Lot 98, livré** : `lot98/lot98.patch` sur `7881868` (lot 97), `lot98/lot98_blocs.md`, note `claude/conception_lot98.md`, témoins `claude/temoins_lot98.md`, commit local `3c46041`.
  - Frontal : `goto`, étiquettes, `exit`, `return` (`NOD_WALK.CONTROLER_GOTO`, LRM 5.7 à 5.9) ; lecture d'un paramètre `out` (`REQ_UTIL.VERIFIER_LECTURES`, 6.2 ; renommages suivis ; `'CONSTRAINED` sans déréférencement implicite) ; expressions statiques au sens de 4.9 (`CHK_STAT.EST_STATIQUE`, `VALEUR_STATIQUE`, `INTERVALLE_STATIQUE`) exigées aux choix de `case` et de variante, aux nombres nommés, aux bornes, `delta` et `digits` des types, aux choix d'agrégat. `SM_VALUE` ne change pas.
  - Sources rendues conformes à 6.2 : `bin/text_io.adb` (`DIV_MOD`), `expander-declarations-types_decls.adb` (`STATIC_BOUND_VALUE`), témoins `d6fin1`, `recdyn2d1`.
  - Résultats :
    - séries C et A : **1 614 / 1 614** (T1 `camp_98g`, T2 `camp_98ht2`, 0 perdu) ; série A 92 / 99 (`camp_98h_a`) ;
    - série B : **845 + 13 justes**, 298 manques, 0 plantage (+43 ; lignes `ERROR` manquées 1 557 → 1 241) ; **référence B du lot 99 : `claude/outils/resultats_b_lot98.tsv`** (`camp_98f`) ;
    - 188 / 198 témoins avec T1 et T2 (+ `legal98`).
  - Point fixe 11 690 240 octets ; `T_a` = T2t, `T_b` = T2t ; fasmg 11 700 112 octets en 23 passes.
  - Défaut révélé (expanseur, antérieur) : renommage d'un formel tableau non contraint, bornes lues au hasard (`conception_lot98.md` § 8).
- **Lot 98, vu par l'utilisateur** (5 décembre au soir : « on poursuit sur le lot 99 suivant ton plan »).
- **Lot 99, livré** : `lot99/lot99.patch` sur `3c46041` (lot 98), `lot99/lot99_blocs.md`, note `claude/conception_lot99.md`, témoins `claude/temoins_lot99.md`, commit local `70e3b6c`.
  - Frontal : usage des types privés formels sans discriminants (12.3.2, AI-00037 : `REQ_UTIL.MARQUER_USAGE_FORMEL`, `CONTROLER_ACTUEL_NON_CONTRAINT`, instanciations en attente du corps, propagation aux formels englobants et aux copies d'instance) ; paquetage générique interne sans corps exigé (`GEN_SUBS.EXIGE_UN_CORPS`) ; composants et désignés comparés au sous-type actuel (12.3.4, 12.3.5 : `INSTANT.SOUS_TYPES_ACTUELS`) ; `others` d'un agrégat tableau selon le contexte (4.3.2 : `REQ_UTIL.CONTROLER_OTHERS`, `H.RETURN_SUBTYPE`, agrégat retourné résolu au sous-type du résultat), contrainte statique avec d'autres choix, choix nul seul.
  - Expanseur : renommage d'un formel tableau, bornes lues dans son doublet (`CODE_RENAMES_OBJ_DECL`).
  - Témoins : `aggoth1` récrit (bornes dynamiques avec `others` et d'autres choix, illégal), `legal99` nouveau.
  - Résultats :
    - séries C et A : **1 614 / 1 614** (T1 `camp_99m`, T2 `camp_99mt2`, 0 perdu) ; série A 92 / 99 (`camp_99m_a`) ;
    - série B : **870 + 13 justes**, 274 manques, 0 refus à tort, 0 plantage (+25 ; lignes `ERROR` manquées 1 241 → 1 030) ; **référence B du lot 100 : `claude/outils/resultats_b_lot99.tsv`** (`camp_99l`) ;
    - 189 / 199 témoins avec T1 et T2 (+ `legal99` ; `aggoth1` récrit).
  - Point fixe 11 748 624 octets ; `T_a` = T2t, `T_b` = T2t ; fasmg 11 758 416 octets en 23 passes.
  - Défauts anciens révélés (expanseur) : objet formel nommé dans un agrégat ou un allocateur qualifié de la spécification d'une instance ; `NEW T'(X)` composite ; `RETURN A (1)` d'un tableau formel de composites (`conception_lot99.md` § 8).
- **Lot 99, vu par l'utilisateur** (5 décembre au soir : « d'accord pour le lot 100 »).
- **Lot 100, livré** : `lot100/lot100.patch` sur `70e3b6c` (lot 99), `lot100/lot100_blocs.md`, note `claude/conception_lot100.md`, témoins `claude/temoins_lot100.md`, commit local `df6226a`.
  - Frontal : marque déjà contrainte, accès à désigné contraint ou d'accès (3.3.2, 3.8 : `RESOLVE_SUBTYPE_INDICATION`) ; type accès en préfixe d'un attribut de tableau ; incomplets complétés dans la même partie (3.8.1 : `REQ_UTIL.VERIFIER_INCOMPLETS`), incomplet refusé en actuel générique ; parent dérivé ou numérique de la même partie visible (3.4 : `NOD_WALK.PARTIES_VISIBLES`, `VERIFIER_PARENT_DERIVE`) ; attributs de tableau sur une vue privée, `T'CONSTRAINED` pour un type privé seulement (7.4.2).
  - Expanseur et frontal, défauts d'instance du lot 99 : agrégat d'article à composant d'un type formel (`AGGRESO.GET_SUBTYPE_OF_ID`) ; `NEW T'(X)` d'un article contraint ; `RETURN` d'un composant de sous-type tableau contraint.
  - Résultats :
    - séries C et A : **1 614 / 1 614** (T1 `camp_100i`, T2 `camp_100it2`, 0 perdu) ; série A 92 / 99 (`camp_100i_a`) ;
    - série B : **893 + 13 justes**, 251 manques, 0 refus à tort, 0 plantage (+23 ; lignes `ERROR` manquées 1 030 → 857) ; **référence B du lot 101 : `claude/outils/resultats_b_lot100.tsv`** (`camp_100i`) ;
    - 190 / 200 témoins avec T1 et T2 (+ `legal100`).
  - Point fixe 11 786 776 octets ; `T_a` = T2t, `T_b` = T2t ; fasmg 11 796 584 octets en 23 passes.
  - Défauts révélés (expanseur, anciens) : `PT'CONSTRAINED` d'un formel instancié par un article non contraint à discriminant par défaut vaut TRUE ; retour d'un composant d'un formel tableau à composant formel dans une instance (`conception_lot100.md` § 5, 6). Corrigés au lot 101.
- **Lot 100, appliqué par l'utilisateur** (6 décembre : « le lot 100 est patché, en cours de vérification ; on continue sur la suite »).
- **Lot 101, livré** : `lot101/lot101.patch` sur `df6226a` (lot 100), `lot101/lot101_blocs.md`, note `claude/conception_lot101.md`, témoins `claude/temoins_lot101.md`, commit local `796bb3d`, harnais B `claude/outils/b_campagne.py` (retouché).
  - Frontal : sous-type non contraint pour une variable (même initialisée), un composant, un allocateur (3.6.1, 3.7.2 : `REQ_UTIL.EXIGER_CONTRAINT`) ; formels génériques (12.1 : `NOD_WALK.VERIFIER_FORMEL`) ; masquage des homonymes dans la spécification d'un sous-programme, d'une entrée, d'une instanciation, dans la partie formelle d'un `ACCEPT` (8.3(16) : `VIS_UTIL.DESIGNATEUR_MASQUE`, `EST_MASQUE`), noms d'association compris ; homographe d'un sous-type ; formel nommé dans une valeur par défaut de sa partie formelle (6.1 : `VIS_UTIL.PARTIE_FORMELLE`, `CONTROLER_FORMEL`) ; famille d'entrées surchargée (9.5) ; type privé hors de la partie visible, privé non complété, type complet non contraint (7.4, 7.4.1 : `VERIFIER_PRIVES`, `SOUS_TYPE_INDEFINI`).
  - Expanseur et frontal : `T'CONSTRAINED` d'un type à discriminants non contraint (FALSE) ; sous-type contraint d'un formel tableau associé à l'actuel dans l'instance (`FORMELS_TYPES_A_L_ACTUEL`).
  - Sources de TLALOC : `DEFINTERP_TYPE` et `TYPEINTERP_TYPE` ne dérivent plus de `TREE` (type complet non contraint, illégal en Ada 83) : articles à un composant. Cinq témoins illégaux en Ada 83 corrigés (`temoins_lot101.md`).
  - Résultats :
    - séries C et A : **1 614 / 1 614** (T1 `camp_101l`, T2 `camp_101lt2`, 0 perdu) ; série A 92 / 99 (`camp_101l_a`) ;
    - série B : **929 + 22 justes**, 206 manques, 0 refus à tort, 0 plantage (+45 ; lignes `ERROR` manquées 857 → 623) ; **référence B du lot 102 : `claude/outils/resultats_b_lot101.tsv`** (`camp_101m`) ;
    - 191 / 201 témoins avec T1, 191 / 201 avec T2 (+ `legal101`).
  - Point fixe 11 835 672 octets ; `T_a` = T2t, `T_b` = T2t ; fasmg 11 845 368 octets en 23 passes.
  - Défaut révélé (expanseur, ancien) : type privé complété dans la partie privée par un dérivé d'un sous-type article contraint (`TYPE P1 IS NEW CREC`) : plantage `CODE_CONSTRAINED_RECORD_DECL` (`conception_lot101.md` § 7). Corrigé au lot 102.
- **Lot 101, appliqué par l'utilisateur** (6 décembre, 15 h 56 : « Lot101 patché ok. On continue »).
- **Lot 102, livré** : `lot102/lot102.patch` sur `796bb3d` (lot 101), `lot102/lot102_blocs.md`, note `claude/conception_lot102.md`, témoins `claude/temoins_lot102.md`, commit local `bfbf5a7f`.
  - Frontal : corps exigés dans la même partie déclarative ou dans le corps du paquetage (3.9, 7.3, 9.1 : `REQ_UTIL.VERIFIER_CORPS`, `NOTER_CORPS`) ; constantes différées : même paquetage, conformité de la marque, emploi avant la déclaration complète hors valeurs par défaut de composant ou de paramètre, constante jamais complétée (7.4.3 : `NOTER_DIFFEREE`, `CONFORMER_DIFFEREE`, `VIS_UTIL.DEFAUT_PERMIS`, `CONTROLER_DIFFEREE`) ; choix d'un `case` et d'une partie variante : `OTHERS` seul et dernier, sans chevauchement, couverture du domaine statique (3.7.3, 5.4 : `REQ_UTIL.CONTROLER_CHOIX_DISCRETS`, `DOMAINE_DU_CASE`).
  - Expanseur : privé complété par un dérivé d'un sous-type article contraint (`RACINE_DERIVEE`, records dérivés intermédiaires élaborés, patron nommé de l'objet).
  - Résultats :
    - séries C et A : **1 614 / 1 614** (T1 `camp_102l`, T2 `camp_102lt2`, 0 perdu) ; **série A 94 / 99** (`camp_102l_a`, +2 : a71004a, a74105b) ;
    - série B : **945 + 23 justes**, 189 manques, 0 refus à tort, 0 plantage (+17 ; lignes `ERROR` manquées 623 → 538) ; **référence B du lot 103 : `claude/outils/resultats_b_lot102.tsv`** (`camp_102m`) ;
    - 192 / 202 témoins avec T1, 192 / 202 avec T2 (+ `legal102`).
  - Point fixe 11 918 696 octets ; `T_a` = T2t, `T_b` = T2t ; fasmg 11 928 368 octets en 23 passes.
  - **Constat sur le harnais** (`conception_lot102.md` § 7) : les tests dont la section contient une lettre (`c35a02a`, `c54a42a`, `b54a01a`…) ne sont pas inventoriés. 314 tests C (210 PASSED, une soixantaine d'échecs hors tasking) et 154 tests B ne sont jamais lancés. Décision à prendre avant d'élargir.
  - Étude de la reprise après erreur de syntaxe (§ 6) : 91 tests B, 678 lignes ; proposition d'une reprise en détection seule dans `PAR_PHASE`.
- **Note 102 lue par l'utilisateur** (6 décembre, 17 h 18) : reprise « vérification seule » sans toucher à la grammaire, validée ; une reprise plus complète (à la manière d'Ada Minus, Delft, thèse de Van Katwijk) est une amélioration éventuelle pour plus tard. Pas encore de décision sur l'élargissement du harnais.
- **Lot 103, livré** : `lot103/lot103.patch` sur `bfbf5a7` (lot 102), `lot103/lot103_blocs.md`, note `claude/conception_lot103.md`, témoins `claude/temoins_lot103.md`, commit local `3422e1d6`.
  - Analyseur (`IDL.PAR_PHASE`, seul fichier modifié) : après la première erreur de syntaxe, plus d'arbre (actions sémantiques sautées, pile sémantique figée) ; saut jusqu'après `;` ou un mot clé de structure ; pile remise à la borne (copie prise au début de la construction fautive, avant les réductions par défaut) ; reprise sur l'état le plus haut qui accepte le lexème ; erreurs en cascade tues (moins de trois lexèmes depuis la reprise, fin de texte, `END` après `;`, nom après `END`). Tables et grammaire inchangées.
  - Résultats :
    - séries C et A : **1 614 / 1 614** (T1 `camp_103l`, T2 `camp_103lt2`, 0 perdu) ; série A 94 / 99 (`camp_103l_a`) ;
    - série B : **980 + 25 justes**, 175 manques, 38 arrêts syntaxiques (61 au lot 102), 0 refus à tort, 0 plantage (+37 ; lignes jamais examinées 678 → 257) ; **référence B du lot 104 : `claude/outils/resultats_b_lot103.tsv`** (`camp_103f`) ;
    - 192 / 202 témoins avec T1, 192 avec T2.
  - Point fixe 11 932 336 octets ; `T_a` = T2t, `T_b` = T2t ; fasmg 11 942 072 octets en 23 passes.
- **Lot 103, appliqué par l'utilisateur.** Consigne du 6 décembre (18 h 30) : terminer ce qui peut l'être sur les séries A, B et C, **sans toucher au système de bibliothèque ni à une reprise d'erreur sophistiquée** ; ces deux domaines seront repris à part (une session distincte travaille sur la reprise d'erreur, `claude/etude_reprise_erreur.md`). Plan accepté (18 h 56) : élargir le harnais, corriger c54a04a, puis finir par familles.
- **Lot 104, livré** : `lot104/lot104.patch` sur `3422e1d` (lot 103), `lot104/lot104_blocs.md`, note `claude/conception_lot104.md`, témoins `claude/temoins_lot104.md`, commit local `2b8b7518`, harnais `claude/outils/campagne_acvc.py` et `claude/outils/b_campagne.py` (élargis).
  - Harnais : les noms à lettre de section (`c35a02a`, `b54a01a`…) sont inventoriés : +314 tests C, +27 A, +154 B. **Nouvelle référence**, compilateurs du lot 103 : C 1 824 (T1 `camp_103w`, T2 `camp_103wt2`), A 112 (`camp_103w_a`), B 1 061 + 29 (`camp_103wb`, `claude/outils/resultats_b_lot103w.tsv`).
  - Frontal : domaine d'un `case` ou d'une partie variante sur un type privé complété par un sous-type discret (`REQ_UTIL.VUE_SCALAIRE`) ; c54a04a était refusé à tort depuis le lot 102, invisible faute d'être lancé.
  - Résultats : C **1 825** (T1 `camp_104l`, T2 `camp_104lt2`, 0 perdu, +1) ; A 112 (`camp_104l_a`) ; B 1 061 + 29 justes, 234 manques, 0 refus à tort, 1 plantage (bd2a01c, déjà là) ; **référence B du lot 105 : `claude/outils/resultats_b_lot104.tsv`** (`camp_104a`) ; 192 / 202 témoins avec T1 et T2.
  - Point fixe 11 935 112 octets ; `T_a` = T2t, `T_b` = T2t ; fasmg 11 944 848 octets en 23 passes.
  - Divergence T1/T2 : neuf c35a* (virgule fixe) échouent avec T1 et plantent à la compilation avec T2.
  - **Écartés, convenu** : bibliothèque (ca1022a, ca1105b, ca3006c/d, ca3009a, ca5006a, c86002a/b, tests B du chapitre 10 ; à vérifier : a39005g, ae2101c/h) ; reprise d'erreur au-delà de la vérification seule ; tasking et `DELAY` (c96*).
- **Lot 105, livré** : `lot105/lot105.patch` sur `2b8b7518` (lot 104), `lot105/lot105_blocs.md`, note `claude/conception_lot105.md`, témoins `claude/temoins_lot105.md`, commit local `aa5d5083`.
  - Famille c35a* (attributs des types fixes) : les 39 passent avec T1 et T2. Expanseur : valeurs hors de 64 bits (double exact, `MODELE_RAPPORT` par `ENTIERS_EXACTS`), 'LARGE dynamique en contexte fixe (`RAPPORT_SMALLS`), `STANDARD."*"` préfixé (`FIXES.NOM_OPERATEUR`). Frontal : attributs d'un formel fixe pliés dans la copie d'instance (`ATT_WALK.REPLIER_ATTRIBUT`, appelée par `GEN_SUBS.SUBSTITUTE`), 'FORE d'après la plus grande borne, small d'implémentation sous 2 ** (-63).
  - **2 ** N à l'exécution** (base littérale 2) codé `(2 SHL N) SHR 1` : l'ancien `2 SHL (N - 1)` rendait 0 pour N = 0, y compris dans TLALOC autocompilé (`ENTIERS_EXACTS.PUISSANCE_2 (0)`, d'où c35a06d faux avec T2 seulement). Trouvé en compilant `ENTIERS_EXACTS` isolé par gnat et par TLALOC.
  - Résultats : C **1 857** (T1 `camp_105l`, T2 `camp_105lt2`, 0 perdu, +32) ; A 112 (`camp_105l_a`) ; B identique (`camp_105lb`, **référence B du lot 106 : `claude/outils/resultats_b_lot105.tsv`**) ; 193 / 203 témoins avec T1 et T2 (+ `fixe105`).
  - Point fixe 11 974 360 octets ; `T_b` = T2t, `T_a` ≠ T2t expliqué (30 sites `2 ** N`, seules différences des `.FINC`) ; fasmg 11 984 336 octets en 23 passes.
  - Divergence T1/T2 : seule c36202c, ancienne.
- **Lot 105, appliqué par l'utilisateur** (6 décembre, 21 h 27 : « on est d'accord pour le lot 106 »).
- **Lot 106, livré** : `lot106/lot106.patch` sur `aa5d5083` (lot 105), `lot106/lot106_blocs.md`, note `claude/conception_lot106.md`, témoins `claude/temoins_lot106.md`, commit local `75748fef`.
  - Frontal, clauses de représentation (LRM 13.1 à 13.5) : occurrences forçantes (`REQ_UTIL.FORCER`, `EST_FORCE`, table de hachage des types forcés ; `RESOLVE_EXP` devient une enveloppe de `RESOLVE_EXP_NU` qui appelle `FORCER_PAR_EXPRESSION`) ; préfixe d'une clause (`REP_CLAU.PREFIXE_DE_CLAUSE` : type, déclaré en entier, même partie déclarative, ni formel ni dérivé d'un formel) ; une clause par aspect et par type ; `SIZE` : contraintes statiques et taille minimale ; clause de record : position statique, une clause par composant, composant statique, pas de recouvrement ; entrée d'interruption à paramètres `in` ; `T'SIZE` d'un dérivé d'un privé (`NOTER_TAILLE`).
  - Expanseur : `A (I)'FIRST`, `A (I)` accès à un tableau non contraint (chemin Q1b) ; `'SIZE` d'un composant à sous-type anonyme (niveau du patron) ; borne d'un fixe à un small au-delà d'un champ étroit.
  - Résultats : C **1 869** (T1 `camp_106l`, T2 `camp_106lt2`, 0 perdu, +12) ; A 112 (`camp_106l_a`) ; B **1 103 + 29** (+42, `camp_106lb`, **référence B du lot 107 : `claude/outils/resultats_b_lot106.tsv`**), 0 plantage ; 194 / 204 témoins avec T1 et T2 (+ `legal106`).
  - Point fixe 12 111 848 octets ; `T_a` = T2t, `T_b` = T2t ; fasmg 12 121 720 octets en 23 passes.
  - Restent dans la famille : cd1c04e (clause de record générale d'un dérivé), bd2b03a, bd2d03a, bd4003a (clause après un corps : arrêt syntaxique), bd5002a/f (`SYSTEM` non nommé par un `with` : bibliothèque).
- **Lot 106, appliqué par l'utilisateur** (7 décembre, 5 h 03 : « tout est ok, tu peux engager le lot 107 »).
- **Lot 107, livré** : `lot107/lot107.patch` sur `75748fef` (lot 106), `lot107/lot107_blocs.md`, note `claude/conception_lot107.md`, témoins `claude/temoins_lot107.md`, commit local `0f5bf2e1`, harnais `claude/outils/b_campagne.py` (ligne `-- OPTIONAL ERR MESSAGE` : erreur permise, non exigée).
  - Lexeur : littéral numérique mal formé lu en entier, signalé hors de la reprise syntaxique (`LEX.NOMBRE_FAUTIF`, `PAR_PHASE.GET_TOKEN`) et rendu comme `0` ; littéral suivi de `_`.
  - `case` (LRM 5.4) : type formel générique refusé (`REQ_UTIL.TYPE_FORMEL`, déplacée de `REP_CLAU`) ; universal_integer, `OTHERS` exigé ; objet formel `in out`, domaine du type de base ; pas de cascade après une expression ambiguë.
  - Étiquettes, noms de boucle et de bloc (LRM 5.1, 8.3) : homographes d'une déclaration de la région (`CHECK_UNIQUE_DEF`), distincts dans tout le corps (`CONTROLER_GOTO.NOTER_NOM`), étiquette cachée par un paramètre de boucle ; fonction homographe d'un littéral d'énumération (`LITTERAL_HOMOGRAPHE`).
  - Résultats : C 1 869 (T1 `camp_107l`, T2 `camp_107lt2`, verdicts identiques) ; A 112 (`camp_107l_a`) ; B **1 146 + 27** (+41 contre `camp_106h`, le lot 106 rejoué avec le harnais du lot 107 ; **référence B du lot 108 : `claude/outils/resultats_b_lot107.tsv`**, `camp_107bb`) ; 195 / 205 témoins avec T1 et T2 (+ `legal107`).
  - Point fixe 12 140 200 octets ; `T_a` = T2t, `T_b` = T2t ; fasmg 12 150 208 octets en 23 passes.
  - Restent : b54a01j/k (reprise), b54b06a, et une vingtaine de b83 (`conception_lot107.md` § 7).
- **Lot 107, appliqué par l'utilisateur** (7 décembre : « impeccable, on engage le lot 108 »).
- **Lot 108, livré** : `lot108/lot108.patch` sur `0f5bf2e1` (lot 107), `lot108/lot108_blocs.md`, note `claude/conception_lot108.md`, témoins `claude/temoins_lot108.md`, commit local `942ba413`, résultats B `claude/outils/resultats_b_lot108.tsv`. **Le runtime change** (`bin/_standrd.adb`, `bin/text_io.adb`) : refaire `prepare` pour toute campagne.
  - Série A :
    - `__base` d'un privé complété (a74106a) ; tranche d'une vue privée (a74205e) ;
    - images d'énumération par rang, `db REP mod 256` (ad1a01b, c35106a) ;
    - taille d'un article représenté sans `'SIZE`, `SM_SIZE` testé avant lecture (a39005g) ;
    - `SEQUENTIAL_IO` et `DIRECT_IO` d'un type non contraint refusés comme restriction d'implémentation (`INSTANT.RESTRICTION_ES`, ae2101c/h en `NA_REJET`).
  - Série C :
    - nombre nommé typé par le contexte entier et contrôlé en paramètre (c46014a) ; bornes de boucle hors d'INTEGER (c55b08a) ;
    - division flottante par zéro, NUMERIC_ERROR (`CODE_FLOAT_ZERO_DIVIDE_CHECK`, c4a012a/b, c4a013a) ; comparaison statique de réels universels pliée (c4a010a) ;
    - attribut d'un incomplet (c38102e) ; `P.F` renommant un littéral (c87b50a) ; AI-00048 dans `TEXT_IO` (ce3208a) ; `'LENGTH` à bornes 64 bits sans plantage (c36202c).
  - Résultats :
    - C **1 879** (T1 `camp_108f`, T2 `camp_108t2`, +10, 0 perdu, aucune divergence T1/T2) ;
    - A **116** (`camp_108e`, +4) ;
    - B 1 146 + 27, aucune transition (`camp_108d`, **référence B du lot 109 : `claude/outils/resultats_b_lot108.tsv`**) ;
    - 196 / 206 témoins avec T1 et T2 (+ `legal108`).
  - Point fixe 12 176 600 octets ; `T_b` = T2t ; `T_a` ≠ T2t expliqué (−736 octets : le T2 du lot 107 n'émet pas les nouveaux contrôles) ; fasmg 12 186 656 octets en 23 passes.
  - Restent : `conception_lot108.md` § 6 (indices 64 bits, représentation générale, `PACK`, instances cc1224a/c83027c, résolution c87b37f).
- **Lot 108, appliqué par l'utilisateur** (7 décembre, 8 h 53 ; rapports concordants : C 1 879, A 116, B 1 146 + 27). **Pause des campagnes ACVC** décidée par l'utilisateur. Deux pistes de réflexion à venir : (1) amélioration du système de bibliothèque et constructeur de programme simple à la manière de gnatmake ; (2) le tasking. Reprise d'erreur laissée en l'état.
- **Suite (ancienne, plan de fin de série C du 3 décembre)** :
  1. plantages de l'expanseur restants (11 hors chapitre 13) : `conception_lot83.md` § 5 ;
  2. contrôles absents (« NOT RAISED », 44 au lot 85, `conception_lot84.md` § 8 moins c39006*) ;
  3. ~~représentation, chapitre 13~~ : fait au lot 90 ;
  4. traîne des résultats faux.
  Autres sujets en attente :
  - défaut chaîne d'un composant élaboré deux fois (symbole dupliqué, essai `strdef1` ; le cas d'agrégat c43106a est réglé au lot 92) ;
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

### Lots 53 à 108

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
90. Clauses de représentation (chapitre 13) : records alignés, changement de représentation, `'SIZE`, `'STORAGE_SIZE`, instance dans une spécification générique.
91. Discriminants et contraintes des composants : affectations et valeurs initiales contrôlées, composants à intervalle dynamique, compatibilité avec la marque.
92. Types dérivés et agrégats : attributs des dérivés, fixes à bornes dynamiques, compatibilité des dérivés et des accès à tableau, bornes des sous-agrégats (parenthésés, dynamiques, dimension nulle).
93. Traîne de la série C : sous-types sans contrainte (aucun nœud renommé), sous-types d'indice et bornes des agrégats, ordre d'élaboration, réels, noms et opérateurs.
94. Ordre d'élaboration des contraintes, homographes dans un paquetage, une évaluation par objet, dérivés de formels génériques, contrôle de variante, `'AFT` ; harnais des séries A et B.
95. Série B : plus aucun plantage du frontal ; concordance des actuels génériques (12.3.2 à 12.3.5) ; types privés avant leur déclaration complète (7.4.1).
96. Série B : déclarations d'opérateurs (6.7) ; variable exigée (5.2, 6.4.1, 12.3.1) ; types limités (7.4.2, 7.4.4).
97. Série B : conformité (6.3.1) ; renommages (8.5, 12.3.6) ; sous-composants dépendant d'un discriminant (8.5, 12.3.1) ; choix d'agrégat (4.3.2) ; types incomplets (3.8.1).
98. Série B : `goto`, `exit`, `return` (5.7 à 5.9) ; lecture d'un paramètre `out` (6.2) ; expressions statiques (4.9).
99. Série B : usage des types formels (12.3.2), composants et désignés des formels (12.3.4, 12.3.5), `others` selon le contexte (4.3.2) ; renommage d'un formel tableau (expanseur).
100. Série B : contraintes et accès (3.3.2, 3.8), incomplets (3.8.1), parent dérivé (3.4), vues privées des attributs (7.4.2) ; défauts d'instance de l'expanseur.
101. Série B : sous-types non contraints (3.6.1, 3.7.2), formels génériques (12.1), masquage dans une spécification (8.3), partie formelle et familles d'entrées (6.1, 9.5), types privés (7.4) ; `T'CONSTRAINED` et formel tableau contraint dans une instance (expanseur).
102. Série B : corps exigés (3.9, 7.3, 9.1), constantes différées (7.4.3), choix d'un case et d'une variante (3.7.3, 5.4) ; privé complété par un dérivé contraint (expanseur).
103. Reprise après erreur de syntaxe, en vérification seule (`PAR_PHASE`).
104. Harnais élargi aux tests à lettre de section, nouvelle référence ; domaine d'un case sur un type privé.
105. Attributs des types fixes (famille c35a*) ; 2 ** 0 à l'exécution.
106. Clauses de représentation (cd1*, cd2*, bd1* à bd5*) : occurrences forçantes, préfixes, tailles, clauses de record.
107. Série B : littéraux mal formés, `case`, étiquettes et noms de boucle ; harnais B (lignes optionnelles).
108. **Série A et C isolés : énumérations par rang, articles représentés sans `'SIZE`, restriction `SEQUENTIAL_IO`/`DIRECT_IO`, valeurs statiques hors d'INTEGER, division flottante par zéro, comparaisons statiques réelles, AI-00048.**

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
- `conception_lot91.md` (discriminants, composants à intervalle dynamique, compatibilités ; suite c37, § 9) ;
- `conception_lot92.md` (types dérivés, fixes à bornes dynamiques, sous-agrégats ; suite, § 8) ;
- `conception_lot93.md` (traîne de la série C ; reste de la série C classé, § 8) ;
- `conception_lot94.md` (quatre points indispensables ; séries A et B, § 7 ; suite, § 8) ;
- `conception_lot95.md` (série B : classement, plantages, actuels génériques, types privés ; suite, § 8) ;
- `conception_lot96.md` (série B : opérateurs, variable exigée, types limités et leur vue ; suite, § 11) ;
- `conception_lot97.md` (série B : conformité, renommages, dépendance des discriminants, agrégats, incomplets ; suite, § 10) ;
- `conception_lot98.md` (série B : `goto`, `exit`, `return`, lecture d'un `out`, expressions statiques ; défaut du renommage d'un formel tableau, § 8 ; suite, § 10) ;
- `conception_lot99.md` (série B : usage des formels, sous-types des formels, `others` ; renommage d'un formel tableau ; défauts d'instance, § 8 ; suite, § 9) ;
- `conception_lot100.md` (série B : contraintes, accès, incomplets, dérivés, vues privées ; défauts d'instance corrigés, § 5 ; suite, § 8) ;
- `conception_lot101.md` (série B : sous-types non contraints, formels génériques, masquage, parties formelles, entrées, types privés ; sources de TLALOC rendues conformes à 7.4.1, § 8 ; suite, § 10) ;
- `conception_lot102.md` (série B : corps exigés, constantes différées, choix ; reprise syntaxique étudiée, § 6 ; tests jamais lancés par le harnais, § 7 ; suite, § 9) ;
- `conception_lot103.md` (reprise après erreur de syntaxe : principe, mise au point, cascades ; suite, § 7) ;
- `conception_lot104.md` (harnais élargi, nouvelle référence ; état des séries hors périmètre exclu, § 5 ; suite, § 6) ;
- `conception_lot105.md` (attributs des types fixes, famille c35a* ; 2 ** 0 à l'exécution, § 7) ;
- `conception_lot106.md` (clauses de représentation : occurrences forçantes, préfixes, tailles, clauses de record ; expanseur, § 7) ;
- `conception_lot107.md` (série B : littéraux mal formés, `case`, étiquettes et noms de boucle ; harnais, § 6) ;
- `conception_lot108.md` (série A, C isolés, c4a* ; restes classés, § 6) ;
- `conception_controles_intervalle.md` ;
- `conception_runtime_fichiers.md` (lot 71) ;
- `conception_macros_adresses.md` (lot 72) ;
- `conception_lot73.md`, `conception_lot74.md`, `conception_lot76.md`.

Les notes de témoins vont de `temoins.md` à `temoins_lot108.md`.

**Chiffres de référence** (PASSED, T1 et T2 identiques sauf mention) :

| Lot | 15 | 30 | 45 | 52 | 55-57 | 59 | 62 | 64 | 65 | 66 | 67 | 68 | 69 | 70 | 71 | harnais 72 | 72 | 73 | 74 | 75 | 76 | 77 | 78 | 79 | 80 | 81 | 82 | 83 | 84 | 85 | 86 | 87 | 88 | 89 | 90 | 91 | 92 | 93 | 94 | 95 | 96 | 97 | 98 | 99 | 100 | 101 | 102 | 103 | 104 | 105 | 106 | 107 | 108 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| PASSED | 635 | 765 | 933 | 974 | 979 | 1 021 | 1 063 | 1 114 | 1 177 | 1 214 | 1 243 | 1 252 | 1 258 | 1 265 | 1 296 | 1 332 | 1 364 | 1 375 | 1 377 | 1 377 | 1 383 | 1 406 | 1 416 | 1 420 | 1 434 | 1 443 | 1 448 | 1 452 | 1 466 | 1 471 | 1 479 | 1 496 | 1 517 | 1 537 | 1 559 | 1 571 | 1 591 | 1 607 | 1 614 | 1 614 | 1 614 | 1 614 | 1 614 | 1 614 | 1 614 | 1 614 | 1 614 | 1 614 | 1 825 (harnais élargi) | 1 857 | 1 869 | 1 869 | **1 879** |

Points fixes successifs, en octets :

| Lot | 62 | 66 | 69 | 70 | 71 | 72 | 73 | 74 | 75 | 76 | 77 | 78 | 79 | 80 | 81 | 82 | 83 | 84 | 85 | 86 | 87 | 88 | 89 | 90 | 91 | 92 | 93 | 94 | 95 | 96 | 97 | 98 | 99 | 100 | 101 | 102 | 103 | 104 | 105 | 106 | 107 | 108 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Point fixe | 9 918 608 | 10 135 144 | 10 249 216 | 9 911 184 | 9 945 992 | 9 942 688 | 10 004 016 | 10 009 312 | 10 009 312 | 10 018 024 | 10 045 424 | 10 088 624 | 10 079 400 | 10 100 256 | 10 105 496 | 10 145 608 | 10 196 784 | 10 255 712 | 10 362 896 | 10 408 424 | 10 484 504 | 10 720 168 | 10 828 424 | 10 945 232 | 11 029 328 | 11 186 712 | 11 269 904 | 11 385 152 | 11 447 984 | 11 516 216 | 11 619 200 | 11 690 240 | 11 748 624 | 11 786 776 | 11 835 672 | 11 918 696 | 11 932 336 | 11 935 112 | 11 974 360 | 12 111 848 | 12 140 200 | 12 176 600 |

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
- **Lot 91.** Gagnés : c32113a, c35003a, c35003b, c37003a, c37005a, c37008c, c37207a, c37208b, c37209b, c37214a, c37216a, c37405a. Un essai de contrôle à l'élaboration du type faisait perdre c37213a/b/e/f/j/k : retiré.
- **Lot 92.** Gagnés : c34003a, c34003c, c34004a, c34004c, c34005u, c34007d, c34007g, c34007p, c34007s, c34011b, c43004b, c43004c, c43106a, c43205f, c43206a, c43208b, c43215b, c45332a, c45523a, c45622a. Un essai imprimait les réels pliés à 17 chiffres : T2 imprime la 17ᵉ autrement (`smallsub1` divergeait) ; remplacé par le quotient machine.
- **Lot 93.** Gagnés : c32001c, c35704a, c35704d, c35902b, c36004a, c36174a, c41320a, c42007f, c52101a, c64005d, c67002b, c74209a, c85013a, cc1301a, cc3240a, cc3605a ; c24113w/x/y et c46012s deviennent `NA_REJET` (harnais : rejet demandé par les critères d'applicabilité). Deux essais lisaient les bornes d'indice dans l'agrégat lui-même ou dans le bloc info d'un opérande : c43214a et c61008a perdus, corrigés (drapeau `INFO_PATRON`).
- **Lot 94.** Gagnés : c32001d, c32001e, c32107a, c37010a, c41304b, c83024a, cc1227a ; c38102e passe de COMPIL_PLANTE à FAILED. Un premier essai, `T1_94m`, sans le correctif de `'AFT`, donnait les mêmes 1 614.
- **Lot 95.** Série C inchangée (1 614, aucun test C n'était visé). Série B : 107 tests gagnés (liste par `compare_b.py camp_94n/resultats_b.tsv camp_95q/resultats_b.tsv`). Trois essais intermédiaires rejetaient des programmes légaux (17, toute la campagne, puis 23 tests C) : corrigés avant livraison (`conception_lot95.md` § 7).
- **Lot 96.** Série C inchangée (1 614). Série B : 70 tests gagnés (`compare_b.py camp_95r/resultats_b.tsv camp_96m/resultats_b.tsv`). Trois essais intermédiaires refusaient des programmes légaux (c74210a, c74409b ; c74401e, c74401q ; lignes OK de b74201a) : corrigés avant livraison (`conception_lot96.md` § 9).
- **Lot 108.** C +10, A +4, B inchangée. Un essai intermédiaire perdait c55b05a (`PRINT_NUM` écrit des zéros de tête : `INTEGER'FIRST + 1` jugé hors de 32 bits) : corrigé et campagne T1 rejouée (`camp_108f`). Piège de session : `deux_compilateurs.sh` efface sa racine, ne pas lui donner celle d'`autocomp.sh`.
- **Lot 107.** Série C inchangée. Série B : +41 (`compare_b.py camp_106h/resultats_b.tsv camp_107bb/resultats_b.tsv`) ; le harnais seul fait passer b33002a et b83e11a de `B_PASSED_PLUS` à `B_PASSED`. Deux essais intermédiaires perdants retirés (`conception_lot107.md` § 8).
- **Lot 106.** Gagnés : cd1c03h/i, cd1c04a, cd2a32c/g, cd2a52e/f/j, cd2a54e/j, cd2a81a, cd2a83a ; cd2a84a/e/i/j/o deviennent `NA_REJET` (taille d'accès de 8 bits, ligne `N/A => ERROR`). Un essai intermédiaire faisait perdre cd1009c (flottant `DIGITS 1` sur 16 bits refusé) : minimum corrigé. Série B : +42.
- **Lot 105.** Gagnés : 32 c35a* (attributs des types fixes ; les neuf divergents T1/T2 du lot 104 compris). Un essai intermédiaire de témoin (`fixe105`) testait `'FIRST < -'LARGE` au lieu de `'FIRST > -'LARGE` : témoin corrigé, le compilateur avait raison.
- **Lot 104.** Harnais élargi : nouvelle référence C 1 824, A 112, B 1 061 + 29 (compilateurs du lot 103). Gagné : c54a04a (refusé à tort depuis le lot 102). Aucun essai intermédiaire perdant.
- **Lot 103.** Séries C et A inchangées. Série B : 37 tests gagnés (`compare_b.py resultats_b_lot102.tsv camp_103f/resultats_b.tsv`). Quatre essais intermédiaires : reprise dans l'expression fautive (b95079a, bc1202e refusés à tort), opérande de `G_INFIX` lu comme action (trois plantages), copie de pile non initialisée (b91001d/e), filtre des `END` trop large (b29001a perdu) : corrigés avant livraison (`conception_lot103.md` § 5).
- **Lot 102.** Série C inchangée (1 614), série A 94 / 99 (+2). Série B : 17 tests gagnés (`compare_b.py resultats_b_lot101.tsv camp_102m/resultats_b.tsv`). Trois essais intermédiaires : `XD_BODY` posé sur les déclarations (copie générique, bc3011b), corps non appariés (TEXT_IO refusé), conformité des constantes différées trop stricte (c74307a perdu) : corrigés avant livraison (`conception_lot102.md` § 8).
- **Lot 101.** Série C inchangée (1 614). Série B : 45 tests gagnés (`compare_b.py resultats_b_lot100.tsv camp_101m/resultats_b.tsv`). Deux essais intermédiaires faisaient planter b83011a et b83012e (masquage), un troisième passait b38101d en B_PASSED_PLUS (privé non complété en cascade) : corrigés avant livraison (`conception_lot101.md` § 4, 6). L'autocompilation a révélé que les sources de TLALOC violaient la règle 7.4.1 (`DEFINTERP_TYPE is new TREE`) : corrigées.
- **Lot 100.** Série C inchangée (1 614). Série B : 23 tests gagnés (`compare_b.py resultats_b_lot99.tsv camp_100i/resultats_b.tsv`). Un essai intermédiaire faisait passer bc3302b en B_PASSED_PLUS (type formel pris pour un type de la partie visible) : corrigé avant livraison (`conception_lot100.md` § 7). b38003a/b et b38009a/b restent manqués par l'arrêt à la première erreur de syntaxe.
- **Lot 99.** Série C inchangée (1 614). Série B : 25 tests gagnés (`compare_b.py resultats_b_lot98.tsv camp_99l/resultats_b.tsv`), dont b43202b, seul B_REFUS_OK du lot 98. Deux essais intermédiaires faisaient passer bc3205f et b43203b en B_REFUS_OK (corps exigé à tort, `return` à choix nommés), deux autres refusaient bc3404b et bc3502g (sous-type actuel perdu) : corrigés avant livraison (`conception_lot99.md` § 7).
- **Lot 98.** Série C inchangée (1 614). Série B : 43 tests gagnés (`compare_b.py resultats_b_lot97.tsv camp_98f/resultats_b.tsv`). Un essai intermédiaire rendait indisponibles les génériques de TEXT_IO (corps de TEXT_IO lisant un `out`) : corrigé avant livraison (`conception_lot98.md` § 6, 7).
- **Lot 97.** Série C inchangée (1 614). Série B : 31 tests gagnés (`compare_b.py resultats_b_lot96.tsv camp_97n/resultats_b.tsv`). Quatre essais intermédiaires perdaient des tests (génériques de TEXT_IO indisponibles, ca2011b, cinq tests à contrainte de discriminant sur un incomplet) : corrigés avant livraison (`conception_lot97.md` § 7).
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
  - **Campagne B sur T1 (depuis le lot 95)**, pour tout lot : `compare_b.py` contre le `resultats_b.tsv` du lot précédent (lot 108 : `camp_108d`, harnais du lot 107, copié dans le projet sous `claude/outils/resultats_b_lot108.tsv` ; 1 146 + 27 justes). Série C : comparer aux `resultats.tsv` de `camp_108f` / `camp_108t2` (1 879), série A à `camp_108e` (116). b22001a ne frôle plus le délai depuis le lot 97. Aucun test ne quitte B_PASSED ou B_PASSED_PLUS, B_REFUS_OK ne croît pas, les plantages et dépassements de délai ne croissent pas. `--jobs 2` (avec 4, b22001a, 58 s, peut dépasser le délai de 60 s).
- **Amorçage chez l'utilisateur.** Il compile les sources d'un lot (runtime compris) avec son T2 du lot précédent : pas de construction que ce T2 compile mal (§ 0.4).
- **Avant de coder une zone nouvelle,** une courte note de conception validée. Un prototype non livré peut mesurer le gain avant validation.
- **Contraintes Ada 83 du frontal.**
  - Déclarations d'objets avant les corps.
  - Pas de `**` dans les intervalles NATURAL.
  - Plusieurs choix d'un agrégat doivent être statiques.
  - Choix nommés avec `others` seulement dans certains contextes.
  - Pas de lecture d'un formel `out` (lot 98 ; gnat l'accepte, TLALOC la refuse) : `in out` ou variable locale.
  - Pas de conversion, de forme de contrôle ni de test d'appartenance là où une expression statique est exigée (lot 98).
  - Pas de type dérivé (ou numérique) de la partie visible d'un paquetage pris comme parent dans cette même partie visible (lot 100, Ada 83 3.4 ; l'Ada 95 l'a levé, gnat l'accepte).
  - Pas de variable d'un sous-type non contraint, même initialisée (tableau non contraint, type à discriminants sans défaut) : constante ou sous-type contraint ; le type complet d'un privé sans discriminants est contraint, donc ni `is new TREE` ni dérivé d'un type à discriminant par défaut (lot 101, Ada 83 3.6.1, 3.7.2, 7.4.1 ; gnat l'accepte) ; index d'un formel tableau contraint : une marque de type.
  - `others` d'un agrégat tableau seulement dans un contexte contraint ; avec d'autres choix, contrainte statique ; choix nommés avec `others` seulement en paramètre, en résultat ou qualifiés (lot 99, déjà vrai de l'Ada 83).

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
| `tous_temoins.sh` | tous les témoins du répertoire `$R/temoins` (206 au lot 108, résultat attendu « 196 / 206 » : dix fichiers sans verdict REPORT, voir `temoins_lot77.md`) ; `C=` une campagne préparée |
| `essai_multi.sh UNITE f1.ada …` | compile, lie, exécute un essai dans `/tmp/multi_UNITE` |
| `essai_acvc.py <campagne> test…` | rejoue des tests ACVC sans toucher à `resultats.tsv` |
| `faire_lot.sh N "Titre"` | `lotN.patch` et `lotN_blocs.md` dans `$R/livraison/lotN` (blocs de `src/`, `bin/` et, depuis le lot 98, `tests_TLALOC/`) ; puis `titres.py` ; `git add -N` pour les témoins nouveaux |
| `compare_camp.py ref.tsv nouv.tsv` | PASSED, verdicts, perdus, gagnés |
| `campagne_acvc.py --serie a --campagne <rep> lance` | série A (lot 94), même protocole que la série C ; campagne à part, préparée comme une campagne C |
| `b_campagne.py --campagne <rep> lance [--motif RE] [--jobs N]` puis `rapport` | série B (lot 94) ; reprend `tlaloc_bin` et `base_tlaloc` d'une campagne C préparée ; `resultats_b.tsv`, `journaux_b/`, `RAPPORT_B.txt`. Lot 95 : un `.FINC` écrit pendant la compilation signale l'expanseur atteint, donc un plantage de l'expanseur, compté B_MANQUE. Lot 101 : une ligne de pur commentaire contenant `OPTIONAL` n'est pas une marque `ERROR` exigée |
| `compare_b.py ref.tsv nouv.tsv` | lot 95 : critère B (code de sortie 0 si tenu), transitions, gagnés, perdus |
| `trace_bl.sh <test> [campagne]`, `iter_b.sh <nom> <liste>` | lot 95 : pile gnat (fichier:ligne) d'un plantage de T1 sur un test B ; rejoue une liste de tests B avec `T1x` |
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

**Frontal, série B (lots 95 à 98).**
- Garde avant un `D()` incertain : `IDL.A_ATTRIBUT (AN, T)` (lot 95).
- Variable exigée : `REQ_UTIL.EST_VARIABLE (NOM, CONVERSION_PERMISE, SORTIE_PERMISE)`, sur un nom résolu ; il n'écarte que ce qui n'est sûrement pas une variable (lot 96).
- Caractère limité : `IS_NONLIMITED_TYPE` suit la vue (`GET_BASE_STRUCT`) ; un article est limité par ses composants ; un composite à composant privé limité dont le type complet est visible ici reste limité hors de sa région de déclaration ou s'il n'est pas déclaré dans le paquetage du privé (`COMPOSANT_LIMITE_ICI`, LRM 7.4.2 ; lot 96). `SM_IS_LIMITED` n'est jamais posé.
- `"="` prédéfini d'un composite limité : déclaré seulement s'il est limité par un privé en attente (`EST_EN_ATTENTE`), jugé à l'emploi (`RED_SUBP.VERIFIER_EGALITE_LIMITEE`) (lot 96).
- Un renommage est une déclaration de base (Ada 83) : jamais après un corps, dans un témoin comme ailleurs.
- Conformité (lot 97) : `IS_COMPATIBLE_EXPRESSION` sur des arbres résolus, `SM_DEFN` des noms, symboles comparés par leur texte ; le corps d'une sous-unité n'est pas jugé contre la déclaration (`CORPS_DE_SOUS_UNITE`).
- Objet, variable, dépendance d'un discriminant : `REQ_UTIL.EST_VARIABLE` (`CONVERSION_PERMISE`, `SORTIE_PERMISE`, `CONSTANTE_PERMISE`) et `DEPEND_DE_DISCRIMINANT` (lot 97).
- Statique au sens de l'Ada 83 : `CHK_STAT.EST_STATIQUE`, `VALEUR_STATIQUE`, `INTERVALLE_STATIQUE` ; `SM_VALUE` reste la valeur pliée, plus large (conversions, qualifications, `and then`…), dont l'expanseur se sert (lot 98).
- Lecture et écriture d'un nom : `REQ_UTIL.VERIFIER_LECTURES (E, ECRITURE)` ; instructions d'un corps : `NOD_WALK.CONTROLER_GOTO`, deux passes, appelé pour chaque `DN_BLOCK_BODY` (lot 98).
- État d'une compilation dans le frontal : variables du corps de `REQ_UTIL` ou d'`INSTANT` (paquetages internes de `SEM_PHASE`, réélaborés à chaque `COMPILE`) ; une `SEQ_TYPE` ne range que des nœuds (pas de position source). Le sous-type actuel d'un formel type n'est pas dans `NODE_HASH` (base seulement) : `INSTANT.SOUS_TYPE_ACTUEL` (lot 99).
- `H.RETURN_SUBTYPE` : sous-type du résultat de la fonction englobante (lot 99) ; tout agrégat `H_TYPE` doit le nommer (`FIX_WITH`, `SEM_GLOB`).
- Vue d'un type : `GET_BASE_STRUCT` rend la spec privée quand le type complet n'est pas visible ici ; c'est le test à employer avant de déplier un privé (`SM_TYPE_SPEC`), qui est vide pour un formel (lot 100).
- Analyseur (lot 103) : après la première erreur de syntaxe, `PAR_PHASE` continue en vérification seule (pas d'arbre, pas de sémantique) ; `BORNE`, `PILE_BORNE`, `ACCEPTE`, `REPRENDRE` dans `PARSE_COMPILATION`. Une action sémantique `G_INFIX`/`G_UNARY` occupe deux cases de table. Le harnais B compte toujours « non examinées » les lignes manquées après la première erreur de syntaxe (la sémantique n'a pas tourné).
- Corps vus : `REQ_UTIL.NOTER_CORPS` (liste du corps de `REQ_UTIL`), jamais un attribut ajouté à l'arbre : `GEN_SUBS` copie tout ce qu'un nœud désigne. Position d'une erreur « en fin de partie déclarative » : première instruction (`FIN_DES_DECLARATIONS`) ; « en fin de corps de paquetage » : fin du dernier élément (`FIN_DU_PAQUETAGE`) ; l'arbre ne garde ni le `BEGIN` ni le `END` (lot 102).
- Masquage d'un désignateur dans une spécification : `VIS_UTIL.DESIGNATEUR_MASQUE` (posé par `WALK_HEADER_MASQUE`), testé par `EST_MASQUE` sur les identificateurs ; partie formelle en cours : `VIS_UTIL.PARTIE_FORMELLE` (posée par `FINISH_PARAM_S`) ; partie formelle générique : `NOD_WALK.DANS_FORMELS_GENERIQUES` (lot 101).
- `DUMP /FORMAT=PRETTY` (après `COMPILE /STOP_PHASE=SEMANTICS /PROJECT=…`, lancé depuis un répertoire qui contient `diana.bin`) écrit l'arbre dans `$$$_TREE.TXT` du répertoire courant : utile pour voir un attribut non posé (lot 100).

**Option B, Q1b, marques sur `CD_ALIGNMENT`, agrégats, information d'un composant, constantes différées, `SUBTYPE S IS T` scalaire** : inchangés, voir la passation du lot 76 et les notes de conception.

**Diagnostics.**
- « L'ATTRIBUT CD_LEVEL … N'EST PAS UN ENTIER » : nœud jamais compilé par l'expanseur.
- « PAS D ATTRIBUT X DANS [DN_…] » dans un `.FINC` : `D` sur un nœud d'un autre genre ; la trace gnat de T1 donne le site.
- Outils : `pile_m.sh`, `marquer.py`, `pile_t2.py`.

## 6. Directions, dans l'ordre

0. **Lot 108 appliqué ; campagnes ACVC en pause** (bibliothèque et constructeur de programme, puis tasking, à l'étude par l'utilisateur). Le plan « finir par familles » (hors bibliothèque, reprise sophistiquée et tasking) est parcouru : c35a* au lot 105, représentation au lot 106, série B b2a/b54/b83 au lot 107, isolés C, série A et c4a* au lot 108. Suite à convenir avec l'utilisateur. Chantiers restants : `conception_lot108.md` § 6.
1. Reste de la série C hors tasking (43 → 36 échecs ; `conception_lot93.md` § 8, moins le lot 94) : indices et longueurs de 64 bits (c41106a, c43215a, c52103x, c52104x) ; énumération de plus de 256 littéraux (c35106a, format de la table d'images lu par le runtime) ; unité nommée `STANDARD` (c86002a/b) ; génériques (cc1224a, dérivé d'un formel c37213l, c38102e) ; contrôles (c46014a, c45524a/b) ; divers (c83027c, c64103a/b, cb1010b/c/d, c46043a, c46044a, c36204a) ; c96* (`DELAY`) ; bibliothèque (ca1022a, ca3006c/d, ca3009a, ca1105b, ca5006a) ; ce3208a.
2. Plantages restants : voir le point 1.
3. Restes de la représentation, sans test ACVC en attente (`conception_lot90.md` § 6) : `PRAGMA PACK`, champs de bits hors du mot unique, changement de représentation d'un record compact ou composite.
4. Traîne des résultats faux : restes des records dynamiques, symboles introuvables, suites de la conversion vers un type tableau, égalité des records à trous.

## 7. Autres défauts connus

- **Révélés au lot 102.** Le harnais n'inventorie pas les tests à lettre dans la section (314 C, 154 B) ; l'analyseur s'arrête à la première erreur de syntaxe (91 tests B, 678 lignes) ; `XD_BODY` n'était posé que sur le nom du corps, pas sur la déclaration qu'il complète.
- **Révélés au lot 101.** Type privé complété dans la partie privée par `NEW CREC` (`CREC` sous-type contraint d'un article à défauts) : l'expanseur lit `CD_LEVEL` sur le `DN_RECORD` de base, non élaboré (`CODE_CONSTRAINED_RECORD_DECL`) ; hors partie privée, la même déclaration passe. Les sources de TLALOC dérivaient un type complet d'un type à discriminant par défaut (`DEFINTERP_TYPE is new TREE`, corrigé) ; cinq témoins déclaraient des variables de sous-type non contraint ou un formel tableau à index intervalle (corrigés). Le harnais B exigeait une ligne de commentaire `-- ERROR MESSAGE OPTIONAL` (corrigé).
- **Révélés au lot 100.** `PT'CONSTRAINED`, `PT` formel privé instancié par un article à discriminant par défaut non contraint, vaut TRUE (LRM 7.4.2 : FALSE) ; retour d'un composant d'un formel tableau à composant formel dans une instance : copie du sous-type formel non élaborée (`CD_LEVEL`, `CODE_INDEXED`) ; `GET_SUBTYPE_OF_ID` dépliait un formel privé en vide (corrigé) ; `IS_PRIVATE_TYPE` répond aussi pour une tâche ou un tableau de privés.
- **Révélés au lot 99.** Objet générique formel nommé dans un agrégat d'article ou un allocateur qualifié de la spécification d'un paquetage générique : `SM_DEFN` vide dans l'instance (`CODE_USED_OBJECT_ID : DN_VOID`, essai `genrec`) ; `NEW T'(X)`, `T` formel composite : TROU `CODE_QUALIFIED_ALLOCATOR` ; `RETURN A (1)`, `A` d'un formel tableau de composites : `CODE_INDEXED` lit un attribut non entier ; `EXIGE_UN_CORPS` tenait tout générique interne pour une demande de corps (corrigé) ; `return` d'un agrégat à choix nommés et `others` refusé à tort (corrigé).
- **Révélés au lot 98.** Renommage d'un formel tableau non contraint (`R : TAB RENAMES T`, `T` formel) : bornes lues dans le patron du type non contraint, valeurs quelconques, écritures hors de l'objet (`CODE_RENAMES_OBJ_DECL` ; `conception_lot98.md` § 8) ; `C.T := (OTHERS => X)`, `C.T` composant d'un formel `out` à bornes dépendant d'un discriminant : TROU `CODE_ARRAY_AGGREGATE_OPERAND` ; TEXT_IO et l'expanseur lisaient un formel `out` (corrigé).
- **Révélés au lot 97.** `IS_COMPATIBLE_EXPRESSION` était un stub (aucune conformité jugée) ; `SM_DEPENDS_ON_DSCRMT` n'est jamais posé ; `ERR_PHASE` écrivait des millions de blancs pour une ligne de plus de 256 caractères (corrigé) ; une spécification lue dans la bibliothèque porte des `DN_TXTREP` : comparer les symboles par leur texte ; après une erreur, un corps peut s'apparier au mauvais homographe (bc1014a).
- **Révélés au lot 96.** La conversion d'une variable en actuel `out` / `in out` (`SORTIE (INTEGER (N))`, `N` dérivé d'`INTEGER`) produit un code qui plante, déjà au lot 95 (essai `convout1`, `temoins_lot96.md` ; voisin de c64103a/b) ; un type dérivé d'un composite limité est jugé dans sa propre région au lieu d'hériter du caractère limité du parent (b74409a, ligne 26) ; `SM_IS_LIMITED` n'est jamais posé (un article n'était jamais limité : corrigé, `IS_NONLIMITED_TYPE` ne le lit plus pour les articles) ; quatre témoins étaient illégaux (`"="` explicite d'un type non limité) et ont été récrits.
- **Révélés au lot 95.** L'expanseur plantait sur un article dont un composant est d'un type dérivé d'un privé hors du paquetage (corrigé) ; `IS_NONLIMITED_COMP_LIST` appelle `LIST` sur un `DN_COMP_LIST` (inatteint jusqu'ici ; `EST_EN_ATTENTE` traverse correctement) ; un formel `(N : INTEGER) IS PRIVATE` instancié avec un discriminant `NATURAL` lève CONSTRAINT_ERROR à l'instanciation, comme pour les sous-types composants d'un formel tableau (cc3407a, qui passe) ; à vérifier contre le LRM.
- **Révélés au lot 94.** `'AFT` plié sur le small et non sur le delta (corrigé) ; un nom simple d'objet englobant pouvait se résoudre dans le namespace d'un paquetage (corrigé) ; la borne d'un choix intervalle d'agrégat alloué était évaluée trois fois (corrigé) ; `INC'MANTISSA`, `INC` incomplet complété par un dérivé de formel flottant, plié avec `LONG_FLOAT` à l'analyse du générique (c38102e) ; le frontal plante sur 104 programmes illégaux de la série B et en accepte trop (§ 7 de la note).
- **Révélés au lot 93.** La mise en majuscules des symboles d'opérateur (`MAGIC = 'A' - 'A'`) ne faisait rien depuis une conversion du source en majuscules ; une marque en nom développé (`STANDARD.INTEGER`) en indice ou en discriminant faisait planter l'expanseur ; le bloc info d'un opérande agrégat est rempli par ses choix, il ne dit pas la contrainte (c61008a) ; `BORNES_CHOIX` levait CONSTRAINT_ERROR sur une valeur au-delà de 32 bits (c64103c).
- **Révélés au lot 92.** `AGREGAT_NU` ôtait les parenthèses d'un sous-agrégat sans le noter (bornes `S'FIRST ..` perdues) ; un composant de sous-type contraint d'un privé était copié comme un scalaire (`SD` de l'adresse) ; le témoin `plant1` attendait un glissement interdit (LRM 4.3.1) ; `FLOAT_IO.PUT` de T2 diffère de gnat à la 17ᵉ décimale.
- **Révélés au lot 91.** Agrégat d'un sous-type contraint de privé jamais construit (objet à zéro) ; défaut d'un composant de sous-type tableau anonyme rangé comme un scalaire ; `A, B : T RANGE L .. F` partagent leur nœud de sous-type : le contrôle de `A` lit les bornes de `B`.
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
- **`SUBTYPE S IS T` sans contrainte.** ~~Renommage de `XD_SOURCE_NAME` du nœud partagé~~ : réglé au lot 93 (cc1301a, cc3605a, cc3240a) ; reste cc1224a (formel tableau dont l'actuel sert à deux formels).
- **Type dérivé d'un formel** : scalaires complétés dans la copie au lot 94 (`COMPLETER_DERIVE_DE_FORMEL`, cc1227a) ; restent c38102e (vue incomplète pliée à l'analyse) et c37213l (formel privé, actuel record dynamique).
- **Divers.** `RETURN T'POS (X)` (PROGRAM_ERROR) ; `'WIDTH` d'un sous-type à bornes dynamiques (c35503b).
- **Agrégats et copies.** Choix valeur d'un sous-agrégat sans contrôles ; `others` évalué aussi pour les choix nommés (tableau de records dynamiques) ; agrégat qualifié vide multidimensionnel (c52103s sur T2) ; `X := P.V` non contrôlé ; taille maximale d'un record mutable à composant 2-D énorme.
- **Arithmétique universelle (`univ_ops`).** `VECTOR` jamais initialisés au-delà de `L`.
- **Attributs.** Appartenance à une marque réelle (`'BASE'FIRST` d'un flottant dérivé : réglé au lot 92).
- **`RETURN T (H + 1)`,** `T` tableau de chaînes : TROU `CODE_RETURN`.
