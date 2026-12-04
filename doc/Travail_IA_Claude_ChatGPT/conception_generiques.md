# Note de conception — les génériques de TLALOC (LRM 12)

*30 novembre 2026, après le lot 62 (1 063 PASSED). Note d'analyse, soumise à discussion avant tout code.*

## 1. Le modèle actuel : code partagé

Le modèle a été conçu pour TEXT_IO et pour TLALOC lui-même, avec un parti pris : **réutiliser un seul code** pour toutes les instances.

- **Corps générique compilé une fois**, dans l'espace de noms du générique :
  - un sous-programme générique est un `PRO` qui reçoit un paramètre caché `GFP_ofs` (pointeur sur le « bloc des actuels ») ;
  - un corps de paquetage générique déclare ces mêmes paramètres (`PRMS … endPRMS`), puis compile sa spécification et son corps **une seule fois**.
- **Instanciation** (`CODE_GENERIC_ACTUALS`) : l'instance fabrique, dans son cadre, le bloc des actuels (`GFP_disp`) :
  - objet `in` scalaire : `X_disp` ; composite : doublet `X_disp`, `X__u` ;
  - type : `T__u_ofs` (info du type actuel) et quatre micro-procédures `LD_T`, `ST_T`, `INADR_T`, `OUTADR_T` (chargement, rangement, adresses) ;
  - sous-programme : `F__call_ofs` (adresse de l'actuel).
- **Dans le corps**, un formel se lit par `LA niveau, -GFP_ofs` puis le déplacement `-X_ofs` (`CODE_GENERIC_FRAME_OFFSETS`), les opérations sur un type formel passent par les micro-procédures.
- **Spécification de l'instance** : le frontal en fait une **copie substituée** (`INSTANT.WALK_INSTANTIATION`, `GEN_SUBS.SUBSTITUTE`), que l'expanseur compile dans l'espace de noms de l'instance. Les variables de la spécification sont donc propres à chaque instance ; celles du **corps** ne le sont pas.
- **Enveloppes** : une instance de sous-programme est une enveloppe qui empile `GFP` et appelle le modèle (lot 15).

Ce modèle sert correctement les besoins d'origine : `INTEGER_IO`, `FLOAT_IO`, `FIXED_IO`, `ENUMERATION_IO`, `SEQUENTIAL_IO`, `DIRECT_IO` — des génériques de bibliothèque, à formels scalaires, sans état propre dans le corps — et `UNCHECKED_CONVERSION`, `UNCHECKED_DEALLOCATION`.

## 2. Ce que montrent l'ACVC et huit sondes

**Campagne du lot 62** (T2) : **355 tests** contiennent `GENERIC`.

| Verdict | Tests |
|---|---:|
| PASSED | 52 |
| plantage à la compilation | 139 |
| FAILED | 38 |
| échec au CODE (symbole introuvable, déclaration dupliquée) | 21 |
| autres (tâches 39, non substitués 29, rejets attendus 15, retirés 10, TROU 4, erreurs du frontal 6, divers 2) | 105 |

- Les **139 plantages** viennent presque tous du même point : un **formel** (objet `in` / `in out`, type `(<>)`, `RANGE <>`, `DIGITS <>`, privé) lu dans un corps générique, sans niveau (`CD_LEVEL` absent, `idl.adb:502`) — dans `CODE_USED_OBJECT_ID`, `CODE_VC_ID`, `CODE_SUBTYPE_DECL`, `CODE_FIRST_LAST`, `STORE`… C'est la « cause 2 » de la note `conception_cd_level.md`. S'y ajoutent `GEN_SUBS.SUBSTITUTE` qui refuse un nœud (7 tests).
- Les **21 échecs au CODE** : `GFP_ofs` / `X_ofs` introuvables (instance dans un générique, formel d'un générique englobant), `use__info` de types formels, étiquettes dupliquées (corps générique imbriqué compilé deux fois).
- Les **38 FAILED** : surtout des contrôles de contrainte absents (« CONSTRAINT_ERROR NOT RAISED » : 11 ; le sous-type formel désigne le sous-type **actuel**, avec ses bornes).
- **Forme des tests** : sur les 210 tests à générique en échec (hors tâches, rejets, retirés, non substitués), **192** sont des tests d'un seul fichier dont les génériques sont **imbriqués** (déclarés et instanciés dans la même unité) ; 18 mettent en jeu un générique de bibliothèque ou plusieurs fichiers.

**Huit sondes** (`essais/gen/g1` … `g8`, génériques imbriqués usuels) :

| Sonde | Contenu | Résultat |
|---|---|---|
| g1 | `RANGE <>`, objet `in`, sous-type du formel dans le corps | plante (`CD_LEVEL`) |
| g2 | paquetage générique avec **état dans le corps**, deux instances | plante ; et même compilé, l'état serait **partagé** |
| g3 | type privé formel, tableau du formel dans le corps (pile) | plante (frontal) |
| g4 | `(<>)`, sous-programmes formels par défaut (`IS <>`) et nommés | plante |
| g5 | type tableau formel, opérateur formel | plante |
| g6 | objet `in out`, type d'accès formel, instance locale | plante |
| g7 | instance dans un corps générique | plante |
| g8 | `DIGITS <>`, `DELTA <>`, fonctions simples | **passe** |

Le modèle couvre donc les formes qu'utilisent TEXT_IO et TLALOC, et très peu au-delà.

## 3. Ce que demande le LRM

- **12.3** : l'instance **est une copie** du générique (hors partie formelle), où chaque formel est remplacé par son actuel. Une instance de paquetage a donc ses propres objets, ses propres exceptions, sa propre élaboration (le corps s'exécute à l'instanciation).
- **12.1.1, 12.3.1** : un objet `in` est une **constante** initialisée par l'actuel au moment de l'instanciation ; un objet `in out` **renomme** l'actuel.
- **12.1.2, 12.3.2 à 12.3.5** : un type formel désigne le **sous-type actuel**, contraintes comprises : bornes, contrôles, attributs, égalité, valeurs par défaut, taille sont ceux de l'actuel.
- **12.3.6** : un sous-programme formel désigne l'actuel (ou, par défaut, l'entité visible au point d'instanciation).
- **3.9** : instancier avant que le corps générique soit élaboré lève PROGRAM_ERROR.
- **12.3** : l'instanciation récursive est interdite (une expansion par copie termine toujours).
- **10.3** : une implémentation **peut exiger** qu'une déclaration générique et son corps soient dans la même compilation. Le LRM laisse libre la technique : copie ou code partagé.

## 4. Mon avis

### 4.1 Le code partagé, mené à son terme

Pour être conforme, le code partagé doit faire **à l'exécution** tout ce que le compilateur sait faire à la compilation pour un type connu :
- taille, alignement et valeur par défaut de tout objet d'un type formel (une variable `X : T`, un `ARRAY (1 .. N) OF T`, un record à composant `T`) : tout type qui dépend d'un formel devient **dynamique** ;
- copie, égalité (records à trous, variantes), contrôles de contrainte avec les bornes de l'actuel, attributs (`'FIRST`, `'IMAGE`, `'SIZE`, `'CONSTRAINED`…), arithmétique d'un `DELTA <>` dont le `small` n'est connu qu'à l'instance, allocateurs d'un type d'accès formel ;
- un **état par instance** pour le corps d'un paquetage générique, son élaboration à chaque instanciation, des exceptions distinctes ;
- les instances **dans** un corps générique, dont les actuels sont eux-mêmes des formels (dictionnaires de dictionnaires).

C'est un **second expanseur**, parallèle au premier, pour les « types inconnus ». Aucun des 62 lots déjà faits (agrégats, records dynamiques, tranches, attributs, contrôles) ne s'appliquerait de lui-même dans un corps générique : il faudrait les refaire. Le principe de réutilisation se retourne : on réutilise le code généré, mais on duplique le compilateur.

### 4.2 L'expansion par copie

L'instance devient du **code ordinaire** : la copie substituée du générique, compilée par l'expanseur tel qu'il est. C'est la définition même du LRM (12.3), et c'est **la réutilisation maximale du compilateur** : tout ce qui marche hors générique marche dans une instance.

Le frontal est **déjà construit pour cela**, selon la convention DIANA :
- `CONSTRUCT_INSTANCE_DECL` fabrique, dans `SM_DECL_S` de l'instanciation, les déclarations qui relient formels et actuels : `SUBTYPE T IS ACTUEL`, `X : CONSTANT T := actuel` (objet `in`), `X : T RENAMES actuel` (`in out`), `PROCEDURE F RENAMES actuel` ;
- la table `NODE_HASH` associe chaque formel à son remplaçant (et la structure de base du type formel à celle de l'actuel) ;
- `GEN_SUBS.SUBSTITUTE` copie déjà la **spécification** avec cette table.

Il **manque la copie du corps** : `SUBSTITUTE` refuse aujourd'hui les instructions et les corps (« NOEUD INVALIDE EN COPIE GENERIQUE »).

Coûts et risques :
- **Taille** : une copie de code par instance. Pour l'ACVC et pour TLALOC (une vingtaine d'instances de TEXT_IO), c'est négligeable.
- **Compilation séparée** : instancier un générique de **bibliothèque** demande le DIANA de son corps (`.BDY`, chargeable par `LOAD_UNIT`) et rend l'unité dépendante de ce corps. Si le corps n'est pas encore compilé : refus (permission de 10.3) ; les quelques tests ACVC « corps compilé après l'instanciation » deviennent non applicables.
- **Copie** : forcer la copie de toutes les entités locales du corps (objets, sous-programmes, étiquettes, boucles, blocs), y compris des génériques et instanciations imbriqués, sinon deux instances partageraient des nœuds et leurs attributs `CD_*`.
- **Corps de TEXT_IO** : `ENUMERATION_IO` lit les images du type par une astuce machine sur `GFP` (`GET_ENUM_IMAGES`) ; ces corps sont écrits pour le code partagé. Ils se réécrivent en Ada simple (`T'IMAGE`, `T'VALUE`, `T'WIDTH` marchent depuis le lot 61), mais c'est un chantier à part, qui touche l'amorçage.

## 5. Proposition : passer à l'expansion par copie, en deux temps

**Temps 1 — génériques dont le corps est dans la même compilation** (192 des 210 tests à générique en échec ; TLALOC et TEXT_IO ne sont pas touchés, l'amorçage est sûr).
1. **Frontal** : étendre `SUBSTITUTE` aux corps (instructions, corps de sous-programmes et de paquetages, blocs, boucles, étiquettes, gestionnaires, déclarations locales, génériques et instanciations imbriqués), avec copie forcée des entités locales.
2. **Frontal** : garder la table `NODE_HASH` de chaque instanciation ; quand le corps générique est connu (fin de l'analyse de l'unité), fabriquer le corps de l'instance et le rattacher à l'instance. Recommencer pour les instanciations que contiennent les copies (la récursion étant interdite, cela termine).
3. **Expanseur** : une instanciation dont le corps a été copié se compile comme du code ordinaire, au point d'instanciation : `SM_DECL_S`, puis la spécification (déjà fait), puis le corps ; une instance de sous-programme devient un sous-programme ordinaire. Contrôle d'élaboration : drapeau « corps générique élaboré » → PROGRAM_ERROR (3.9).
4. Le chemin partagé reste en place pour les autres génériques.

**Temps 2 — génériques de bibliothèque**, plus tard : chargement du `.BDY`, dépendance de l'unité instanciante, réécriture des corps de TEXT_IO, `SEQUENTIAL_IO` et `DIRECT_IO` en Ada simple, puis retrait du code partagé (bloc `GFP`, micro-procédures, enveloppes, `IN_GENERIC_BODY`). L'amorçage se vérifie alors comme d'habitude : deux compilateurs, point fixe.

**Découpage en lots, temps 1.**
- Lot A : copie des corps dans le frontal, sans changer l'expanseur. Mesure : le DIANA des sondes, et l'absence de régression (le chemin partagé ne voit pas la copie).
- Lot B : l'expanseur compile les instances copiées des **sous-programmes** génériques.
- Lot C : les instances de **paquetages** (état, élaboration, exceptions par instance), puis les instances imbriquées.
- Chaque lot : sondes g1–g8 en témoins, campagnes T1 et T2, point fixe.

## 6. Questions

1. D'accord pour changer de modèle (copie plutôt que code partagé), au nom de la réutilisation du **compilateur** plutôt que du code généré ?
2. D'accord pour le temps 1 limité aux génériques dont le corps est dans la même compilation, en laissant TEXT_IO et TLALOC sur le modèle partagé jusqu'au temps 2 ?
3. La copie du corps dans le **frontal** (où sont déjà `SUBSTITUTE` et `NODE_HASH`) plutôt que dans l'expanseur : vous convient-il que le lot A touche `sem_phase` ?
4. Pour un générique de bibliothèque dont le corps n'est pas compilé au moment de l'instanciation (temps 2) : refus avec message, comme 10.3 le permet ?
