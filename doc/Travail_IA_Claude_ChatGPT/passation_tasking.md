# Passation — tasking de TLALOC (noyau N1–N3, expanseur E1–E5)

*9 décembre 2026, après le lot E5, `CALENDAR` et la conversion en paramètre effectif. Complément de `claude/passation.md` (règles de travail, expanseur, campagnes) et
de `claude/passation_bibliotheque.md` (ordres de TLALOC, catalogue, `MAKE`).*

## 0. Pour reprendre

1. `claude/passation.md`, `claude/passation_bibliotheque.md`, puis ce document.
2. Les notes, dans l'ordre : `etude_tasking.md`, `conception_tasking_etape1.md`, `conception_tasking_noyau.md`,
   `conception_tasking_n1.md`, `_n2.md`, `_n3.md`, `conception_tasking_expanseur.md` (plan des lots E1 à E5),
   `conception_tasking_e1.md`, `_e2.md`, `_e3.md`, `_e4.md`, `_e5.md`.
3. Règles : ne jamais pousser sur GitHub (l'utilisateur applique et commite) ; code livré en ancre / bloc à
   remplacer / bloc à insérer, modules entiers quand c'est convenu (le noyau et `expander-taches.adb` le sont) ;
   tabulations ; note de conception validée avant une zone nouvelle ; recette complète à chaque lot qui touche
   le compilateur.

**État.**

| Lot | Objet | Chez l'utilisateur |
|---|---|---|
| T1 | `SYS_CTX_SAVE` / `SYS_CTX_RESTORE` dans le codi x86-64 et TARGET_CODE, extension de `MACHINE_CODE` | commité |
| N1–N3 | noyau `TASKING` complet (LRM 9) | commité (`12858f0`) |
| E1 | `with` implicite, `delay`, fin de programme | commité avec E2 |
| E2 | tâches simples, entrées, accept, maîtres | commité (`500ccb5`) |
| E3 | select, abort, familles, priorités, `'STORAGE_SIZE` | commité |
| E4 | paquetages, composites, allocateurs, corps séparés, génériques | commité (`6408a5a`) |
| E5 | ouverture des 284 tests C et 23 tests A du chapitre 9 ; 281 et 23 passent | commité |
| CALENDAR | `TIME_ERROR` (`c96005d`, `c96005e`, `c96007a`) | commité |
| Conversion `T (V)` en `out` / `in out` | `c64103a`, `c64103b`, `c95084a` ; note `conception_conversion_parametres.md` | livré le 9 décembre |

Dans l'environnement de session, l'état livré de chaque lot est un commit **local** du clone (E5 : `5225451` ; CALENDAR : `2c7d43b` ; conversion : `bf8ff36`).

Le plan E1–E5 de `conception_tasking_expanseur.md` est achevé. Le chapitre 9 de la série C est complet (204 PASSED,
1 non applicable). Restent, hors plan : `cb1010a` et `cc1207b` (§ 3) et les deux refus du § 2.

## 1. Le modèle d'exécution, en bref

- Noyau `bin/tasking.ads`, `bin/tasking.adb`, en Ada 83, modèle de Rosen (thèse ENST 1986), conçu pour N
  processeurs, mis au point avec un seul. Une tâche = un bloc de contrôle + un « point » (contexte de 26 mots :
  bloc V8 de 24 mots, plus les deux cellules d'exception de niveau 0) + un bloc mémoire pris par `new`
  (131 072 octets par défaut, découpé en huitièmes : 5 pile de données, 1 pile de retour, 2 co-pile).
- Commutation par `SYS_CTX_SAVE` / `SYS_CTX_RESTORE` (services V8 16 et 17), en code machine dans le noyau. La
  LLIR n'est pas touchée (spécification `LLIR_hardware_support_V8` figée) ; le display matériel a 15 niveaux.
- `FIN_DU_PROGRAMME` doit rester le **premier** sous-programme déclaré dans `tasking.ads` : BIND l'appelle par
  `FIN_DU_PROGRAMME_L1`.
- Les sous-programmes visibles de `TASKING` ne sont pas surchargés (l'expanseur les cherche par leur nom).
- Le noyau attend une échéance (`delay`) en boucle active : un programme qui dort occupe un cœur.
- `ACTIVER` (E5) : si un patron de la liste n'a pas de corps élaboré, aucune tâche de la liste n'est activée,
  toutes sont terminées, `PROGRAM_ERROR`.

## 2. Ce que l'expanseur émet

Tout est dans `src/expander/expander-taches.adb` (paquetage `TACHES`, spécification dans `expander.adb`).

| Construction | Émission |
|---|---|
| source avec `task`, `delay`, `select`, `accept`, `abort` | `IDL.TASKING_VU` ; `LIB_PHASE` joint `TASKING` à la fermeture ; `SRC_PHASE` le note pour `MAKE` |
| appel du noyau | `CODI.APPEL_NOYAU (NOM)` : étiquette lue dans l'arbre de `tasking.ads` |
| objet tâche | un mot, représenté comme un accès (`CODI.EST_ACCES`) |
| type tâche ou tâche simple `N` | `N__patron` (un `TASKING.PATRON_DE_TACHE`, champs par déplacements symboliques), cellules de familles `N__fK_first/last/base` |
| type tâche dérivé (E5) | descripteur de type propre, patron de la racine (`RACINE` suit `SM_DERIVED`) |
| corps de tâche | `PRO _N` (ou `N`) le corps, `PRO _N__tache` l'enveloppe ; `patron.CORPS` rempli à l'élaboration du corps, lu par le noyau à l'activation ; `VAR moi__` := `MOI` (E5) |
| nom de l'unité tâche dans son corps (E5) | `CODE_NOM_D_UNITE` : `LQ niveau, chemin.moi__` |
| région déclarative | `OUVRIR_REGION` / `ACTIVER_REGION` / `FERMER_REGION` dans `CODE_BLOCK_BODY` ; liste d'activation cachée ; maître = bloc ou sous-programme déclarant un objet tâche, avec contexte de reprise propre ; `CODI.MAITRE_AT` pour `return`, `exit`, `goto` |
| activation (E5) | après l'empilement du contexte de traite-exceptions du bloc, avant ses instructions (LRM 9.3(3)) ; paquetage sans corps : différée à la fin de la partie déclarative englobante quand les corps y sont |
| appel d'entrée | par `CODE_PROCEDURE_CALL` ; tâche empilée sous les paramètres ; cadre vide `APPEL__n` dont la base est l'adresse des paramètres ; `APPELER` ou `APPELER_AVANT` ; indice de famille calculé avant les paramètres, cellule `nmr__<n>` (E5) |
| entrée renommée en procédure (E5) | cellules `ren__<label>_tsk`, `_num`, remplies à l'élaboration du renommage |
| accept | cellules de l'appelant recopiées, cadre `ACCEPT__n` dont les `PRM` sont les formels ; contexte de reprise → `FIN_DE_RENDEZ_VOUS_EN_EXCEPTION` ; bloc dans un accept : préfixe `ACCEPT__<n>.` inséré par `REGIONS_PATH` (E5) |
| select | `OUVRIR` par alternative ouverte, `SELECTIONNER`, aiguillage |
| abort | `DESIGNER` par nom, `AVORTER` |

Numéros d'entrées : simples d'abord (statiques), puis familles (base calculée à la déclaration).

Refus restants : allocateurs de tâches emboîtés dans une même expression ; entrées d'interruption.

## 3. Depuis E5

- Le harnais lance les tests du tasking : `--tasking {oui, non, seuls}` (défaut `oui`), `--delai-exec-tasking`
  (défaut 400 s). Seize tests demandent de 60 à 240 s ; les 284 cumulent environ 41 minutes d'exécution.
- À la livraison de E5 : 281 / 284 tests C, 23 / 23 tests A. Les trois échecs, de cause étrangère au tasking :

| Test | Cause | Famille |
|---|---|---|
| `c95084a` | conversion de type en paramètre effectif `in out` — **corrigé le 9 décembre** | `c64103a`, `b` |
| `cb1010a` | `STORAGE_ERROR` sur débordement de la pile d'une tâche | `cb1010b`, `c`, `d` |
| `cc1207b` | dérivé d'un formel privé à discriminants : `_NEW_R.size` manque | génériques |

- Diagnostic des trois (essais `conv1`, `der2` de la session) :
  - `c95084a`, `c64103a`, `b` : **corrigés le 9 décembre**. L'appelant empilait la valeur convertie alors que
    l'appelé attend une adresse ; la copie du lot 17 (`__CP<n>`, `__CA<n>`) est étendue à `T (V)` entre types
    scalaires distincts, avec `EXPRESSIONS.CONVERTIR_SCALAIRE` (extraite de `CODE_CONVERSION`) à l'aller et
    au retour. Témoin `conv_param1.ada`.
  - `cb1010a` à `d` : aucune détection du débordement de pile (contrôle explicite à l'entrée des
    sous-programmes, ou page de garde et `SIGSEGV` : choix de conception à faire).
  - `cc1207b` : dans l'instance, `type NEW_R is new R` n'émet aucun descripteur `_NEW_R` ; de plus le frontal
    refuse `NEW_VAR.D` (le dérivé n'hérite pas du discriminant du formel). `cc1224a` non analysé.
- `CALENDAR` (9 décembre) : `bin/calendar.adb` ne levait jamais `TIME_ERROR`. Ajouts : `CHECKED` (année du
  résultat dans 1901 .. 2099), contrôle du jour dans `TIME_OF`, `CONSTRAINT_ERROR` / `NUMERIC_ERROR` convertis
  dans les quatre opérateurs. Le corps est lié dans le compilateur (`tlaloc.adb` chronomètre) : le point fixe
  change. Témoin `calendrier1.ada`. 
- Défauts étrangers au tasking corrigés au passage (agrégat `others` affecté à un tableau non contraint,
  renommages de tableaux, attributs à préfixe d'accès nul, `goto` et paramètre de boucle par nom composé…) :
  `conception_tasking_e5.md`, § 5 ; témoin `divers_e5.ada`.
- Détail : `conception_tasking_e5.md`. Pour E4 : `conception_tasking_e4.md` (liste d'activation d'un mot,
  `NOUVELLE_TACHE`, paquetages, descripteur `_T`, types accès `N__mtr` / `N__niv`, corps séparés).

## 4. Environnement de session

`R=/home/claude`. Clone : `$R/tlaloc` (lien vers `team-ada-83-tlaloc/ada-83-tlaloc-compiler` : après `cd
$R/tlaloc`, `..` n'est **pas** `$R` ; écrire les chemins en absolu). gnat-13.

| Script (`$R/outils`) | Rôle |
|---|---|
| `build.sh T1x` | compilateur par gnat → `$R/campagne/T1x.exe` |
| `base.sh camp /abs/exe` | campagne neuve, runtime du dépôt recompilé (toujours après un changement du noyau ou de `machine_code.ads`) ; chemin absolu |
| `essai_tk.sh f.ada` (`C=` campagne, `D=` délai) | compile, lie, exécute un essai |
| `essai_acvc.py camp tests…` (`DX=` délai, `SERIE=a`) | un ou plusieurs tests ACVC hors campagne |
| `temoin.sh`, `tous_temoins.sh` (`C=`) | un témoin, tous les témoins de `$R/temoins` |
| `autocomp.sh T1.exe racine` | T1 → T2t → T3, point fixe |
| `deux_compilateurs.sh T2_ancien T2t_nouveau racine` | mêmes sources, deux compilateurs |
| `recette.sh camp T1.exe` (`E4=` T2t du lot précédent) | tout : point fixe, deux compilateurs, C (T1, T2), B, A, témoins (T1, T2). **Reprenable** : relancer la même commande après une interruption. Compter deux à trois heures sur 2 cœurs |
| `diff_vers_blocs.py patch titre sortie.md` | blocs ancre / insertion, sur `git diff --no-prefix` |
| `titrer_blocs.py patch sortie.md depot` | titre chaque bloc du nom du sous-programme englobant, sortie UTF-8 |

`recette.sh` et `titrer_blocs.py` sont joints à la livraison E5 (les scripts de `$R/outils` ne survivent pas
toujours à une session).

Comparer les campagnes par `cut -f1,4` de `resultats.tsv` (C, A) et par `compare_b.py` (B).
T2 pour `prepare` : copie de `T2t.exe` nommée `.x86exe`, rendue exécutable. `make_TLALOC` : dans une racine
neuve, bibliothèque vidée, `./T2.exe < make_TLALOC` doit redonner T2t.

Arbre DIANA d'un essai : `COMPILE /STOP_PHASE=SEMANTICS f.ada` puis `DUMP /FORMAT=PRETTY` ; la sortie est dans
`$$$_TREE.TXT`, dans le répertoire du compilateur.

## 5. Chiffres

| État | Point fixe (octets) | C (T1 et T2) | A | B | Témoins |
|---|---|---|---|---|---|
| `a8582f9` (bibliothèque finie, N3) | 12 563 920 | 1 884 | 116 | 1 153 + 27 | 204 / 214 |
| E1 | 12 578 488 | 1 886 | 116 | 1 153 + 27 | 206 / 216 |
| E2 (`500ccb5`) | 12 750 904 | 1 886 | 116 | 1 153 + 27 | 207 / 217 |
| E3 | 12 894 128 | 1 886 | 116 | 1 153 + 27 | 208 / 218 |
| E4 (`6408a5a`) | 12 959 320 | 1 886 | 116 | 1 155 + 28 | 210 / 220 |
| E5 (`5225451`) | 13 124 224 | 2 167 (dont 281 du tasking) | 139 (dont 23) | 1 155 + 28 | 212 / 222 |
| CALENDAR (`2c7d43b`) | 13 124 912 | 2 170 | 139 | 1 155 + 28 | 213 / 223 |
| Conversion `T (V)` | 13 135 032 | 2 173 | 139 | 1 155 + 28 | 214 / 224 |

Témoins du tasking : `points1`, `taches1` à `taches7`, `fin1` (« déjà expansés », recette du noyau) ; `delai1`,
`vtaches1` à `vtaches5` (vrai Ada 83). `vtaches1` a été récrit en E5 (il attendait que `TASKING_ERROR`
d'activation échappe au bloc). Les dix témoins qui ne passent pas sont antérieurs au tasking.

## 6. Pièges rencontrés

- `TERMINATE` est un mot réservé (paramètre nommé `TERMINAISON`).
- Les niveaux de display : procédures de paquetage au niveau 1 ; `CREER_TACHE` doit être appelée directement
  par le créateur (le display est photographié là).
- `raise;` nu recharge l'identité depuis le contexte du traite-exception : pour lever une exception connue par
  son identité, `LEVER` en code machine (`ASM_OP_R`, `BRA STANDARD.exc_raise_`).
- Un paramètre `out` ne se relit pas (Ada 83) ; pas de déclaration après un corps ; un renommage est une
  déclaration de base (pas après un corps non plus).
- Recompiler `machine_code.ads` ou `tasking.ads` rend le runtime obsolète : refaire une base.
- `TACHES` n'est pas visible du corps de `UTILS` (la table des blocs d'accept est dans `UTILS`) ;
  `EXPRESSIONS.CODE_VC_ID` est privée.
- Un `DN_USED_NAME_ID` n'a pas de `SM_EXP_TYPE`.
- Sources en encodages mêlés (LF / CRLF, latin-1 / UTF-8) : `expander-instructions.adb` et
  `expander-expressions.adb` contiennent de l'UTF-8 ; éditer par `remp.py` ou en respectant l'encodage.
- Un correctif d'agrégat appliqué trop largement (`PREPARER_BORNES` sans `A_OTHERS`) n'a été vu que par la
  campagne complète : ne pas se contenter de rejouer les tests visés.
- Une instanciation dans une partie déclarative s'exécute avant l'activation des tâches de cette partie : un
  appel d'entrée fait là est une étreinte légitime.
- L'environnement de session redémarre et tue les travaux de fond : campagnes reprenables seulement.
- Les quatre `essai_*.sh` du chantier bibliothèque (`scripts_session_lot114.md`) n'ont pas été recréés ; à
  rejouer si `LIB_PHASE` ou `SRC_PHASE` sont de nouveau touchés (E5 touche `CHARGER_SOUS_UNITES` ; la recette et
  `make_TLALOC` passent).
- fasmg ne peut plus assembler TLALOC (mémoire 32 bits) ; seul TARGET_CODE le fait.
