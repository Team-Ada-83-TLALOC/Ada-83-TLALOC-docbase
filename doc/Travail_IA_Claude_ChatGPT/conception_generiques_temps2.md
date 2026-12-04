# Génériques, temps 2 — les génériques de bibliothèque par copie : note de conception

*30 novembre 2026, après le lot 67 (1 243 PASSED sur T1 et T2). Suite de `claude/conception_generiques.md` (§ 5 : programme validé, temps 2 « plus tard ») et de `claude/conception_generiques_10.md` (restes du lot C). Note à valider avant de coder.*

## 1. Où on en est

Depuis le lot 64, un générique **local** (déclaré dans un corps) est instancié par copie : le frontal copie le corps avec la table de l'instanciation, l'expanseur compile la copie comme du code ordinaire. Un générique **de bibliothèque**, ou déclaré dans un paquetage de bibliothèque, reste au modèle partagé : corps compilé une fois, bloc `GFP`, micro-procédures, enveloppes.

Ce qui en dépend, campagne du lot 67 (T1) :

| Ensemble | Tests | Passent |
|---|---:|---:|
| générique de bibliothèque écrit par le test | 23 | 10 (13 échouent, 12 plantent à la compilation) |
| instance de `INTEGER_IO`, `FLOAT_IO`, `FIXED_IO`, `ENUMERATION_IO`, `SEQUENTIAL_IO`, `DIRECT_IO` | 198 | 132 |
| TLALOC lui-même | 11 sources instancient des génériques du runtime (`SEQUENTIAL_IO (SECTOR)` dans `WRITE_LIB`, `INTEGER_IO`…) | — |

Les 66 échecs à instance d'E/S sont surtout des défauts du runtime (STATUS_ERROR, lectures fausses) ; certains tiennent au modèle partagé (`NUM'FIRST` d'un formel réel : ce3804d/e, ce3806c/f ; `ACTUAL_GENERIC_TYPE` non géré : ce2201f, ce2401f).

Le gain direct en tests est modeste au départ (environ 13, puis une partie des E/S). L'intérêt est ailleurs : un seul modèle de génériques, la fin du « second expanseur » des formels, et la possibilité de corriger deux défauts du frontal que le modèle partagé bloque (§ 6).

## 2. Ce qui existe déjà

- **La bibliothèque garde les corps** : `WRITE_LIB` écrit le DIANA d'un corps dans `<UNITE>.BDY` (onze dans `bin/ADA__LIB`, dont `TEXT_IO.BDY`). `WRITE_LIB` efface seulement les liens propres à une compilation (`XD_BODY`, `XD_STUB`, et `SM_BODY` d'un `generic_id` depuis le lot 63).
- **`LOAD_UNIT` charge une unité d'un bloc** : ses pages sont **contiguës** (`UNIT.PG` à `UNIT.PG + XD_NBR_PAGES − 1`), ses unités withées sont chargées d'abord (récursivement, une seule fois chacune), puis les pointeurs sont translatés. Pendant la translation, la phase relève déjà les `generic_decl` rencontrés (`GENERIC_LIST`).
- **`INTEGRER_EN_FERMETURE_DES_WITH`** ajoute une unité, et ses withées, à la fermeture transitive des with de l'unité compilée. C'est cette fermeture qui fixe les pages à ne pas recopier (`MARK_DONT_MOVE_PAGES`), la translation au rechargement, et l'ordre d'élaboration au BIND.
- **La copie** (lots 63 à 65) sait copier un corps à partir de `SM_BODY (generic_id)` et d'une fiche qui dit quels nœuds lui sont propres.

## 3. Proposition

### 3.1 Charger le corps du générique (LIB_PHASE)

Quand l'unité compilée contient au moins une instanciation (relevée dans l'arbre syntaxique, déjà construit), et qu'une unité withée déclare un générique, LIB_PHASE charge aussi `<UNITE>.BDY` par `LOAD_UNIT`. Le chargement se fait avant SEM_PHASE : ses pages tombent dans la plage « withée », que WRITE_LIB ne recopie pas.

- `SM_BODY` du `generic_id` est reposé sur le nœud du corps chargé (`AS_ALL_DECL` de l'unité, ou, pour un générique déclaré dans un paquetage, le corps de même nom dans le corps du paquetage).
- **Fiche de propriété par pages** : tout nœud situé dans les pages de l'unité `.BDY` est propre au corps, donc recopié d'office. Pas d'intervalles d'allocation à relever, contrairement au lot 63 : l'unité chargée est un bloc.
- **Sous-unités** (`IS SEPARATE` dans le corps générique) : chargées de la même façon (`.SUB`), une fiche par unité.

### 3.2 Dépendances

Le corps copié désigne, hors de lui-même, la spécification du générique (déjà withée) et les unités que le corps withe. L'unité qui instancie intègre donc à sa fermeture des with le `.BDY` et ses withées (`INTEGRER_EN_FERMETURE_DES_WITH`). Conséquences :
- recompiler le corps d'un générique rend obsolètes les unités qui l'instancient : c'est ce que permet le LRM 10.3 ;
- au BIND, le corps du générique et ses dépendances sont élaborés avant l'unité qui instancie.

### 3.3 Corps absent

Si le `.BDY` n'existe pas encore (générique instancié avant que son corps soit compilé) : pendant les étapes 2a et 2b, on reste au modèle partagé, donc aucune régression ; à l'étape 2c, on refuse avec un message, comme 10.3 le permet. Les quelques tests ACVC « corps compilé après l'instanciation » (ca2009f…) deviennent alors non applicables.

### 3.4 Le runtime : TEXT_IO, SEQUENTIAL_IO, DIRECT_IO

Leurs corps génériques sont écrits pour le modèle partagé. On y trouve du code machine (`MACHINE_CODE`) à déplacements de cadre figés « après le GFP » (`OFS => -24` dans `SEQUENTIAL_IO`, `DIRECT_IO`), et des astuces sur `GFP` dans `ENUMERATION_IO`. Une copie compilée comme du code ordinaire n'a plus de `GFP` : il faut réécrire ces corps en Ada simple (`T'IMAGE`, `T'VALUE`, `T'WIDTH` marchent depuis le lot 61), avec les déplacements du cadre ordinaire. `UNCHECKED_CONVERSION` et `UNCHECKED_DEALLOCATION` restent traités à part.

### 3.5 Amorçage

Chez toi, chaque lot est compilé par le T2 du lot précédent. Le découpage du § 4 garde ce chemin sûr :
- **2a** ne touche pas au runtime : le T2 du lot 67 compile les sources de 2a comme d'habitude (TLALOC n'a pas de générique de bibliothèque à lui) ;
- **2b** bascule le runtime. Les corps réécrits en Ada simple sont compilés par le T2 de 2a, qui sait déjà copier les génériques de bibliothèque. Les instances de `SEQUENTIAL_IO (SECTOR)` et des autres dans TLALOC passent alors par copie : le code produit de TLALOC change, attendu et à vérifier comme d'habitude (deux compilateurs, point fixe, fasmg).

## 4. Découpage

- **Lot 68 = 2a** : génériques de bibliothèque **hors runtime** par copie (§ 3.1 à 3.3). Le runtime garde le modèle partagé (liste des unités prédéfinies : TEXT_IO, SEQUENTIAL_IO, DIRECT_IO). Mesure attendue : les 13 tests à générique de bibliothèque, aucune régression.
- **Lot 69 = 2b** : réécriture des corps génériques de TEXT_IO, SEQUENTIAL_IO et DIRECT_IO en Ada simple, puis bascule du runtime (§ 3.4, 3.5). C'est le lot à risque : 198 tests instancient ces génériques, dont 132 passent. Je mesurerai d'abord sur un prototype, corps par corps.
- **Lot 70 = 2c** : retrait du modèle partagé (bloc `GFP`, micro-procédures, enveloppes, `IN_GENERIC_BODY`, `CODE_GENERIC_ACTUALS`), refus d'un corps absent (§ 3.3), puis les deux défauts du frontal du § 6.

Chaque lot : campagnes T1 et T2, témoins, point fixe, deux compilateurs, fasmg.

## 5. Questions

1. **Corps absent** à l'instanciation : refus avec message à partir de 2c (10.3), en gardant le modèle partagé comme repli pendant 2a et 2b ? (C'était la question 4 de la note de départ.)
2. **Dépendance au corps** : d'accord pour qu'une unité qui instancie un générique de bibliothèque dépende de son corps (recompiler le corps rend l'unité obsolète) ?
3. **Découpage** 2a / 2b / 2c, avec la réécriture du runtime au lot 2b ?
4. Pour 2b : la réécriture des corps de TEXT_IO, SEQUENTIAL_IO et DIRECT_IO se fait par **modules entiers** (beaucoup de code machine à déplacements de cadre à revoir) plutôt que par ancres et blocs ? Je proposerais les corps génériques réécrits entiers, le reste des fichiers par ancres.

## 6. Ce que le temps 2 débloque

- **Renommage de `XD_SOURCE_NAME` d'un nœud partagé** (`NOD_WALK`, lot 33) : `SUBTYPE S IS T` sans contrainte renomme le nœud de `T` lui-même, ce qui casse des instances (cc1301a, cc1224a) et le patron `_INTEGER`. Le modèle partagé de TEXT_IO s'appuie sur ce renommage (cc3224a) : on le retire en 2c.
- **Type dérivé d'un formel** (`TYPE D IS NEW FORM`, cc1227a, c35003b, c38102e) : re-dérivation dans la copie (frontal) ; indépendant, peut se faire en 2a si la mesure le justifie.

## 7. Réalisation du lot 68 (temps 2a)

*1er décembre 2026. Patch `lot68/lot68.patch` sur `1746a315`, blocs `lot68/lot68_blocs.md`, témoins `claude/temoins_lot68.md`. 1 243 → 1 252 PASSED sur T1 et T2, 0 perdu ; point fixe 10 212 816 octets ; `T_a` = `T_b` = T2t ; fasmg 10 222 088 octets.*

### 7.1 Ce qui est fait comme prévu

- **Chargement** (`LIB_PHASE.CHARGER_CORPS_GENERIQUES`, appelé après `PROCESS_WITH_CLAUSES`) : pour chaque unité de la fermeture des with qui est une unité générique **chargée du disque**, hors runtime, `LOAD_UNIT (<nom>.BDY)` puis `INTEGRER_EN_FERMETURE_DES_WITH`. Je charge sans regarder si l'unité contient une instanciation (§ 3.1) : le coût est faible, et l'unité qui withe le générique en dépend alors aussi. Corps périmé (estampilles) : `NAME_ERROR` rattrapé, pas de corps.
- **Fiche par pages** (`GEN_SUBS.NOTER_CORPS_CHARGES`, au début de SEM_PHASE) : `AST_DEB` = clé de la ligne 0 de la première page du `.BDY`, `AST_FIN` = clé de la dernière ligne de sa dernière page, intervalle sémantique vide. C'est juste parce que WRITE_LIB écrit l'unité par **recopie depuis le corps** (parcours en profondeur) : les pages du `.BDY` ne contiennent que des nœuds atteints depuis le corps et fabriqués par sa compilation ; ce qui vient d'autres unités (spécification du générique, STANDARD, unités withées) est resté dans leurs pages.
- **Dépendance** (§ 3.2) : le `.BDY` est dans la fermeture de l'unité qui instancie, écrite dans sa bibliothèque ; au rechargement de cette unité, le `.BDY` est rechargé avec elle.

### 7.2 Ce qui n'était pas prévu

- **Attributs de codage du `.BDY`.** L'expanseur a compilé le corps partagé avant WRITE_LIB : les nœuds du `.BDY` portent `CD_COMPILED = TRUE`, des étiquettes, des niveaux, des marques de `CD_ALIGNMENT`. Recopiés tels quels, ils faisaient sauter à l'expanseur les déclarations de la copie (« déjà compilé »). `REMETTRE_A_ZERO_LE_CODAGE` rend, dans les pages du corps chargé, l'état du frontal (`CD_COMPILED` faux, `CD_LEVEL` et `CD_LABEL` à 0, `CD_ALIGNMENT` à −1) ; `CD_IMPL_SIZE` et `CD_IMPL_SMALL`, calculés par le frontal, sont gardés. Rien d'autre ne lit ces nœuds dans la compilation ; l'ancêtre d'une sous-unité est exclu (`CORPS_ANCETRE`).
- **Défaut préexistant de WRITE_LIB** (vu sur ca1020e : deux instances du même générique dans une compilation). Deux unités d'une même compilation qui emploient un même nom de définition (`ZZ` dans deux paquetages suffit) partagent le symbole ; la première recopie son texte dans ses pages, la seconde pointe ensuite sur cette copie, alors que la première unité n'est pas dans sa fermeture : au rechargement, le pointeur n'est pas translaté (page 0) et `LIB_PHASE` lève `CONSTRAINT_ERROR` (`ENTER_USED_DEFINING_IDS`). Le lot 67 avait le même défaut (vérifié). Correction : un texte ou une valeur numérique déjà recopié par une unité **précédente** (page de la copie avant `PREMIERE_PAGE_UNITE`) est recopié de nouveau pour l'unité en cours. Témoin `memenom1`.
- **Corps qui withe sa propre spécification** (ca1106a) : son `.FINC` s'incluait lui-même sous la garde `if ~ definite <unité>` ; tant que le corps partagé était codé, le nom était défini plus loin et TARGET_CODE ne rouvrait pas le fichier. `INSERT_WITHED_UNIT` ne produit plus cette inclusion.

### 7.3 Écarts à la note (à valider)

1. **Plus de repli sur le modèle partagé pour une unité générique de bibliothèque** (§ 3.3 prévoyait le modèle partagé comme repli pendant 2a et 2b). Une unité générique de bibliothèque hors runtime est **toujours** instanciée par copie, et son corps partagé n'est **plus codé** (son `.FINC` ne définit que le nom de l'unité). Raisons : le corps partagé d'un paquetage générique de bibliothèque à variables dans la spécification plantait l'expanseur (c23006d, `CD_LEVEL` d'une variable de la spécification) ; un paquetage générique **sans corps** (c23006f) n'a rien à charger, sa copie est la spécification seule. Conséquence : une instance compilée **avant** le corps de son générique n'a pas de corps (spécification seule) ; aucun test ne passait dans ce cas (ca2009c FAILED avant comme après, ca2009f plante avant comme après). C'est le refus prévu pour 2c, sans le message. Si tu préfères garder le repli jusqu'en 2c, il faut recoder le corps partagé quand aucun `.BDY` n'est attendu — je ne le conseille pas : il ne sert qu'à des cas qui ne marchent pas.
2. **Génériques déclarés dans un paquetage de bibliothèque** : non faits (§ 3.1 prévoyait « le corps de même nom dans le corps du paquetage »). La fiche par pages ne convient pas : les pages du `.BDY` du paquetage contiennent aussi ses déclarations (variables, types du corps), qui seraient recopiées au lieu d'être partagées. Il faut un intervalle propre au corps du générique, que la bibliothèque ne conserve pas aujourd'hui (WRITE_LIB recopie en profondeur, l'ordre d'allocation est perdu). Ces génériques restent au modèle partagé (c83024e plante, comme avant).
3. **Sous-unités** d'un corps générique (§ 3.1, `.SUB`) : non faites (ca2009c/f, ca3011a).

### 7.4 Restes connus

- Générique imbriqué dans un paquetage générique de bibliothèque, instancié par l'instance copiée (cc3019a, `ITERATOR` de `QUEUES`) : pas de fiche pour le générique interne de la copie.
- Instanciation d'un autre générique **à l'intérieur** d'un corps générique chargé : WRITE_LIB efface `XD_BODY` de l'instance interne, la copie du corps externe n'a plus le corps copié de l'instance interne (plante, vérifié sur un essai à deux génériques de bibliothèque). Piste : garder `XD_BODY` des identificateurs d'instance dans la bibliothèque.
- Les supports `enumchek.ada` et `lencheck.ada` compilent désormais ; douze tests cd* passent de COMPIL_ERREUR à COMPIL_PLANTE sur `UNCHECKED_CONVERSION` tableau → privé formel (non géré), deux à TROU.

## 8. Réalisation du lot 69 (temps 2b)

*1er décembre 2026. Patch `lot69/lot69.patch` sur `5fe62494`, blocs `lot69/lot69_blocs.md`, témoins `claude/temoins_lot69.md`. 1 252 → 1 258 PASSED sur T1 et T2, 0 perdu ; point fixe 10 249 216 octets ; `T_a` (10 229 672) ≠ T2t, expliqué (instances du runtime dans TLALOC par copie), `T_b` = T2t ; fasmg 10 258 632 octets.*

### 8.1 Génériques déclarés dans un paquetage de bibliothèque

C'était l'écart 2 du § 7.3 (c83024e), et c'est le cas de `TEXT_IO.INTEGER_IO`, `FLOAT_IO`, `FIXED_IO`, `ENUMERATION_IO`.

- **Chargement.** LIB_PHASE charge le `.BDY` d'un paquetage de bibliothèque chargé du disque dont la spécification déclare un générique **dont le nom figure dans la compilation** (`GENERIQUE_MENTIONNE`, par `FIND_SYM`). Sans ce filtre, `TEXT_IO.BDY` (plus de 500 Ko) serait chargé par presque toutes les compilations.
- **Fiche par sous-arbre.** Les pages du `.BDY` d'un paquetage contiennent aussi ses déclarations, qu'une copie ne doit pas dupliquer (variables, sous-programmes, types du corps). WRITE_LIB écrit l'unité par recopie **en profondeur**, chaque nœud alloué à sa première visite, avant ses fils. Donc les nœuds visités pour la première fois sous le corps générique forment l'intervalle de clés `CLE (corps) .. FIN` ; ce que le corps désigne au dehors (déclarations qui le précèdent) a été visité avant lui, donc a une clé inférieure ; ce qui le suit n'est pas atteint depuis lui (une référence en avant n'existe pas en Ada 83, et WRITE_LIB efface les liens de compilation `XD_BODY`, `XD_STUB`, `SM_BODY`, `XD_FULL_TYPE_SPEC`). `FIN_DU_SOUS_ARBRE` retrouve `FIN` par un parcours depuis le corps limité aux nœuds des pages de l'unité de clé au moins `CLE (corps)`. Une fiche par corps générique de la partie déclarative du corps du paquetage.
- **Remise à zéro** des attributs de codage limitée à cet intervalle : le reste du corps du paquetage garde ses étiquettes et niveaux, que la copie emploie pour appeler les sous-programmes du corps (`LIRE_LEXEME`, `DEBUT_ELEMENT`…) et lire ses variables (`ETATS`). Témoin `genpaq1`.

### 8.2 Le runtime

- **SEQUENTIAL_IO, DIRECT_IO.** Le code machine de leurs corps fixait le niveau statique (`LVL => 2`) et la place du GFP (`OFS => -24` « après le GFP »). Une copie est compilée à la profondeur de l'instance (souvent dans un sous-programme, ce2xxx) : ces valeurs y sont fausses. Les appels système sont sortis dans un **nouveau paquetage de bibliothèque `APPELS_SYSTEME`** (non générique, fonctions de niveau 1 : `CREER`, `OUVRIR`, `FERMER`, `DETRUIRE`, `POSITIONNER`, `POSITION`, `TAILLE`, `LIRE`, `ECRIRE`), mêmes macros et même ordre d'empilement. Les corps génériques n'ont plus de code machine. Ajouts hors sources : `comp_PREDEFS`, `TLALOC.X86_64LFAS`, `PREDEFS` de `campagne_acvc.py`.
- **FLOAT_IO.** Dans une copie, `NUM` est le sous-type actuel, contrôlé : les calculs internes de `PUT` et de `CONVERTIR` en sortaient (`FL RANGE -3.0 .. 3.0`, ce3804a) ; ils se font en `LONG_FLOAT`, avec une conversion finale. `CONVERTIR` arrondit au double, comme les littéraux : `NUM'MACHINE_MANTISSA`, exact dans une copie, vaut 24 pour un type de 6 chiffres au plus, et la valeur relue différait de celle du littéral. `GET` sur chaîne change en DATA_ERROR la CONSTRAINT_ERROR de la conversion finale (valeur hors du sous-type, LRM 14.3.8).
- **Expanseur.** `'AFT`, `'FORE` d'un préfixe devenu l'actuel (`DEFAULT_FORE := NUM'FORE`) ; un corps copié du `.BDY` ne réémet pas la spécification de l'instance (il garde la région de bibliothèque du corps d'origine) ; `X'ADDRESS` d'un objet ou d'un paramètre de type privé à vue pleine scalaire (ce2201f, ce2401f).

### 8.3 Écart : ENUMERATION_IO reste au modèle partagé (amorçage)

Chez toi, le T2 du lot précédent compile le runtime du lot. Le corps réécrit d'`ENUMERATION_IO` (images par `ENUM'IMAGE`, prêt, gardé pour le lot 70) fait planter l'expanseur du lot 68 en compilation **partagée** (`'IMAGE` d'un formel). Il ne peut donc entrer qu'avec un compilateur qui ne plante plus dessus. Règle qui en découle, valable aussi pour le lot 70 : **le texte du runtime doit compiler, et marcher pour ce qu'en emploie TLALOC, au modèle partagé comme par copie.** C'est le cas des corps de ce lot (vérifié : le compilateur du lot 68 compile ce runtime, et une campagne partielle passe ; `T_b` = T2t).

Ce lot prépare le passage : en corps générique partagé, `'IMAGE` d'un formel discret donne l'image de position au lieu de planter (TLALOC n'emploie pas ENUMERATION_IO). Vérifié : avec le compilateur de ce lot, `TEXT_IO` muni du corps d'`ENUMERATION_IO` du lot 70 se compile et s'assemble. Au lot 70, le T2 du lot 69 compilera donc ce runtime ; `T_a` aura un ENUMERATION_IO faux, sans conséquence ; `T_b` sera juste.

De même, les contrôles explicites `NUM'FIRST` / `NUM'LAST` de `FLOAT_IO.GET` attendront le lot 70 : au modèle partagé ils rendent 0, et TLALOC lit ses littéraux réels par `FLOAT_IO.GET`.

### 8.4 Restes

- Défauts du runtime des fichiers, hors du modèle de génériques : environ 80 tests ce* échouent encore (STATUS_ERROR sur plusieurs ouvertures d'un même fichier, fichiers temporaires, `RESET`, valeurs relues de flottants : ce2201c, ce2401e…). Lot à part si tu le souhaites.
- Frontal : `for J in 0 .. IMG'LENGTH - 1` puis `DEBUT + J` (`DEBUT : INTEGER`) est refusé (DESACCORD DE TYPE) : le paramètre de boucle d'un intervalle universel n'est pas typé INTEGER. Contourné dans le corps d'ENUMERATION_IO du lot 70.
- Restent du § 7.4 : générique imbriqué dans un paquetage générique (cc3019a), sous-unités d'un corps générique, instance d'un générique dont le corps est compilé après elle, instanciation d'un autre générique dans un corps chargé.

## 9. Réalisation du lot 70 (temps 2c)

*1er décembre 2026. Patch `lot70/lot70.patch` sur `b7d58ef0`, blocs `lot70/lot70_blocs.md`, témoins `claude/temoins_lot70.md`. 1 258 → 1 265 PASSED sur T1 et T2, 0 perdu ; point fixe 9 911 184 octets (−338 032 : les corps génériques partagés ne sont plus codés) ; `T_a` (9 916 400) ≠ T2t, expliqué (le compilateur du lot 69 code encore le corps partagé d'ENUMERATION_IO dans TEXT_IO et ajoute ses micro-procédures d'actuels aux instances d'`UNCHECKED_CONVERSION` de TLALOC), `T_b` = T2t ; fasmg : 9 920 504 octets en **21 passes** (20 au lot 69, à la limite de `-p20` : `comp_TLALOC` passe à `-p50`).*

### 9.1 Mesure préalable

Prototype : ENUMERATION_IO par copie, et un TROU sur les deux chemins du modèle partagé (instance de sous-programme, instance de paquetage). Campagne T1 : 1 258 PASSED inchangés ; **10 tests seulement** passaient encore par le modèle partagé, tous déjà en échec : c83051a, ca2009f, cc1305b, cc3019a (génériques imbriqués, sous-unité), et six cd* où l'instance partagée était celle d'`UNCHECKED_CONVERSION` dans une copie d'`ENUM_CHECK` / `LENGTH_CHECK`. Le retrait ne pouvait donc rien faire perdre.

### 9.2 Le modèle partagé est retiré

- **Frontal.** Toute instance reçoit `FORMELS_TYPES_A_L_ACTUEL` (le type formel désigne l'actuel), `UNCHECKED_*` compris (`INSTANT.WALK_INSTANTIATION`). Une instanciation encore en attente de son corps à la fin de la compilation est **refusée** (LRM 10.3) : « CORPS DU GENERIQUE X NON DISPONIBLE POUR L'INSTANCIER » (`GEN_SUBS.SIGNALER_CORPS_ABSENTS`). Restent hors du refus : une instanciation modèle dans un corps générique, `UNCHECKED_CONVERSION` et `UNCHECKED_DEALLOCATION`, un paquetage générique qui n'exige pas de corps (`EXIGE_UN_CORPS`, LRM 7.1 : il ne déclare ni sous-programme, ni tâche, ni générique, ni paquetage qui en exige un).
- **Expanseur.** Un corps générique n'est jamais codé (seul le nom d'une unité de bibliothèque est défini, `DEFINIR_UNITE_SANS_CODE`). Une instance de sous-programme est une copie (`CODE_INSTANCE_COPIEE`) ou une intrinsèque (`CODE_INSTANCE_INTRINSEQUE`, § 9.4) ; une instance de paquetage est une copie ; tout autre cas est un TROU explicite.
- **Retirés** (environ 1 600 lignes) : le paramètre `GFP` et les accès par le cadre générique (`__u_ofs`, `__ld_ofs`, `__st_ofs`, `__inadr_ofs`, `__outadr_ofs`, `__call_ofs`) ; les micro-procédures d'actuels (`CODE_GENERIC_ACTUALS`) et le cadre des formels (`CODE_GENERIC_FRAME_OFFSETS`) ; l'enveloppe d'instance partagée ; la table des actuels (`SET_GENERIC_ACTUAL_TYPE`, `GENERIC_ACTUAL_TYPE_OF`) ; `IN_GENERIC_BODY`, `IN_GENERIC_INSTANTIATION`, `INSTANTIATION_MODEL_NAME`, `GENERIC_MODEL_DECL_SEQ`, `ENCLOSING_GENERIC`, `GENERIC_BASE_LEVEL`, `GFP_LEVEL` ; `IS_GENERIC_FORMAL_TYPE`, `_OBJECT`, `_SUBPROGRAM` ; le repli `'IMAGE` du lot 69.
- **Vérification du retrait.** Le retrait s'est fait en deux temps : bascule (les chemins partagés ne sont plus pris), puis suppression du code devenu mort. Les deux compilateurs donnent les **mêmes 28 724 `.FINC`** sur toute la campagne ACVC (deux écarts : le texte d'un message d'anomalie).

### 9.3 Le runtime

- **ENUMERATION_IO** par copie : le corps préparé au lot 69 (images par `ENUM'IMAGE`, doc `claude/prep70_enumeration_io.md`) remplace celui du modèle partagé. Plus de code machine sur le GFP dans le runtime.
- **FIXED_IO.GET** contrôle la valeur lue contre `NUM'FIRST` et `NUM'LAST` : DATA_ERROR, ITEM intact (LRM 14.3.8 ; ce3804e). Pour FLOAT_IO, la conversion finale vers `NUM` contrôle déjà le sous-type depuis le lot 69 : rien à ajouter.
- Amorçage : le T2 du lot 69 compile ce runtime (au modèle partagé pour ENUMERATION_IO, image de position ; TLALOC ne s'en sert pas).

### 9.4 UNCHECKED_CONVERSION et UNCHECKED_DEALLOCATION

Ce sont les seules instances qui ne sont pas des copies : leur corps est fabriqué par l'expanseur, comme un sous-programme ordinaire de la spécification de l'instance.
- `UNCHECKED_CONVERSION` : en plus de composite → composite et composite → scalaire, **scalaire → composite** et **scalaire → scalaire** (octets de la cellule du paramètre). Un **énuméré à clause de représentation** porte sa position à l'exécution (modèle du lot 60) ; la conversion non contrôlée est la frontière où son code devient observable : position → code pour la source, code → position pour la cible. C'était la « limite connue » de la note `conception_representation_enumeration.md` : cd1009m, cd1009w, cd3014c, cd3015c, cd3015h, cd3022a passent.
- `UNCHECKED_DEALLOCATION` : `X := null` (LRM 13.10.1 ; la place n'est pas rendue). L'instance faisait planter l'expanseur.

### 9.5 Écarts à la note

- **Renommage de `XD_SOURCE_NAME` d'un nœud partagé** (§ 6, `NOD_WALK`) : non retiré. Mesure : ne plus renommer que les nœuds neufs fait perdre cc3224a (sous-type d'un tableau formel, dérivé ensuite) sans rien gagner (cc1301a, cc1224a restent en échec). Le nommage des patrons de sous-types de tableaux dans l'expanseur en dépend encore ; à reprendre à part.
- **Type dérivé d'un formel** (§ 6) : non fait (indépendant du modèle).

### 9.6 Restes

- Génériques imbriqués : générique déclaré dans une instance (cc3019a `STR6_QUEUE.ITERATOR`, cc1305b), générique d'un paquetage de bibliothèque imbriqué (c83051a `APACK.BPACK.DO_NOTHING`), sous-unité d'un corps générique (ca2009f) : refusés (LRM 10.3) ou TROU, au lieu de planter.
- Représentation (hors génériques, révélés par les copies d'`ENUM_CHECK` / `LENGTH_CHECK`) : `PRAGMA PACK` et clauses de taille (cd1009a et voisins), clauses de représentation de records (cd4051*), anomalie de `GEN_SUBS.SUBSTITUTE` (cd3014f).
- Défauts du runtime des fichiers (§ 8.4).
