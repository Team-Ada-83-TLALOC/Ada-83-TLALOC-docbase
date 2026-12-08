# KALINDA — Passation de session (après le lot 6l)

Document pour reprendre le travail dans une nouvelle session. L'état du système est décrit dans `KALINDA_ETAT_DES_LIEUX.md`, et les lots dans les `KALINDA_LOT_*.md`.

## 1. Où en est-on

- Les lots 6a à 6g sont livrés et poussés par Vincent (5 au 7 décembre 2026) : la revue de `MEMORY` (6a), de `DRAW` en cinq lots (6b à 6f) et de `TEXT_EDIT` (6g, corps réécrit). Le dernier commit poussé est « revue de TEXT_EDIT faite » (`8266d60`).
- Vincent a validé les points des lots 6d, 6f et 6g (ceux du lot 6f le 7 décembre 2026). `SET_RAND_SEED` et `GET_RAND_SEED` viendront avec `EQUAL_RECT`, en une seule modification de la table de `DRAW`. Les quatre points du lot 6e (fin de `KALINDA_LOT_6E_SUITE.md`) n'ont pas été validés expressément.
- **Le lot 6h est livré le 7 décembre 2026 : la revue de `FILES`.** Texte en six documents (`KALINDA_LOT_6H.md`, `KALINDA_LOT_6H_SUITE.md` à `KALINDA_LOT_6H_SUITE_4.md`, `KALINDA_LOT_6H_BANC.md`), `KALINDA_LOT_6H.patch` (à appliquer sur le commit du lot 6g) et la planche `KALINDA_LOT_6H.png`. Il apporte un banc, `scripts/essai_fichiers.sh`, un vérificateur de volume, `scripts/verifie_volume.py`, et laissait huit points à valider (fin de `KALINDA_LOT_6H_BANC.md`), **validés par Vincent le 7 décembre 2026**. Le format du volume (clauses de représentation) est reporté à plus tard.
- **Le lot 6i est livré le 7 décembre 2026 : trois entrées dans `DRAW`** (`EQUAL_RECT`, `SET_RAND_SEED`, `GET_RAND_SEED`, numéros 116 à 118). Texte `KALINDA_LOT_6I.md`, `KALINDA_LOT_6I.patch` (à appliquer après celui du lot 6h) et la planche `KALINDA_LOT_6I.png`. Deux points à valider (la graine ramenée dans 1 à 2³¹ − 2 plutôt que refusée, les noms), et le rappel des quatre points du lot 6e. Vincent a poussé les lots 6h et 6i en un commit, « fignolages DRAW » (`3ab4b47`).
- **Le lot 6j est livré le 7 décembre 2026 : la revue de `RESOURCES`.** Texte en cinq documents (`KALINDA_LOT_6J.md`, `KALINDA_LOT_6J_MODULE_1.md` à `_3.md` pour la partie récrite du corps, `KALINDA_LOT_6J_BANC.md`), `KALINDA_LOT_6J.patch` (à appliquer sur le commit `3ab4b47`) et la planche `KALINDA_LOT_6J.png`. **Ce lot a été refait le soir même** (session « lot 6k ») sur les décisions de Vincent, qui n'avait pas appliqué le premier : des exceptions à la place de `RES_ERROR`, et les noms de ressources (`KALINDA_LOT_6K_PREPARATION.md`). Les livrables gardent leurs noms et remplacent les premiers. Il apporte un banc, `scripts/essai_ressources.sh`, un vérificateur, `scripts/verifie_ressources.py`, une entrée d'interface (`FILES.SAME_FILE`), cinq exceptions, et laisse neuf points à valider (6j.14, dans `KALINDA_LOT_6J_BANC.md`).
- **Le lot 6k est livré le 7 décembre 2026 : la revue de `SEGMENT_LOADER`**, sur le lot 6j que Vincent a appliqué, reconstruit et essayé. Texte en trois documents (`KALINDA_LOT_6K.md`, `KALINDA_LOT_6K_MODULE.md` pour le module entier, `KALINDA_LOT_6K_BANC.md`), `KALINDA_LOT_6K.patch` (à appliquer sur le lot 6j) et la planche `KALINDA_LOT_6K.png`. Il apporte un banc, `scripts/essai_chargeur.sh`, neuf applications d'essai, un scénario (`lancements`), et laisse huit points à valider (6k.9). Les neuf points du lot 6j (6j.14) ne sont pas encore validés. **Suite du lot 6k, le 8 décembre 2026** (`KALINDA_LOT_6K_SUITE.md`, `KALINDA_LOT_6K_SUITE.patch`, à appliquer après celui du lot 6k) : Vincent a répondu aux points 1 (on laisse `CLOSE_FILES_OF` visible), 3 (d'accord pour `LOAD_FAILED`) et 4 (une alerte) ; le Bureau dit maintenant qu'il ne change pas la taille mémoire d'une application qui tourne. La branche de la session du lot 6k est `lot6k_suite`.
- **Le lot 6l est livré le 8 décembre 2026 : la revue de `FONTS`**, sur le lot 6k et sa suite. Texte en trois documents (`KALINDA_LOT_6L.md`, `KALINDA_LOT_6L_MODULE.md` pour le module entier, `KALINDA_LOT_6L_BANC.md`), `KALINDA_LOT_6L.patch` (à appliquer après `KALINDA_LOT_6K_SUITE.patch`) et la planche `KALINDA_LOT_6L.png`. Il apporte un banc, `scripts/essai_polices.sh`, un vérificateur, `scripts/verifie_polices.py`, une scène au banc du chargeur (18 en tout), une variable du système (`GLOBALES.VERSION_RESSOURCES`), et laisse sept points à valider (6l.8). Les décisions de Vincent pour ce lot (le symbole manquant en 253, les vrais noms, 5 et 6 gardés, −1, Geneva de la taille la plus proche) sont appliquées. La branche de la session est `lot6l`.
- **La casse des noms** est décidée (7 décembre 2026) : les noms ne la distinguent plus, sans changer le format du disque.
- **La revue module par module** : `MEMORY` (6a), `DRAW` (6b à 6f, 6i), `TEXT_EDIT` (6g), `FILES` (6h), `RESOURCES` (6j), `SEGMENT_LOADER` (6k), `FONTS` (6l). **La suite est donnée par Vincent : l'ordre d'Inside Macintosh, de `FONTS` à `DIALOGS`** : ~~`FONTS`~~, `EVENTS`, `WINDOWS`, `CONTROLS`, `MENUS`, `DIALOGS` (`TEXT_EDIT` est fait). Resteront `DEVICES`, `TOOL_UTILS`, `STANDARD_FILE` (ordre proposé, pas confirmé). Ce qui est relevé en plus :
  - `NOYAU` n'a jamais été revu : le banc du lot 6k y a trouvé un défaut majeur (les blocs programme jamais rendus) en passant ;
  - les exceptions déclarées par `KALINDA`, qu'une application ne rattrape pas par leur nom sur l'hôte GNAT (lot 6j, 6j.4) ;
  - le format du volume et celui du fichier de ressources, qui dépendent des dispositions de GNAT : des clauses de représentation, en vue de TLALOC (plus tard, a dit Vincent) ;
  - si `COPY_MASK` doit continuer à mettre à l'échelle, corriger le commentaire « sans dilatation » de `kalinda.ads` (point du lot 6e) ;
  - les restes du Bureau (§ 6), les images de la ROM (lot 3g), la préparation de TLALOC (lot 7 de l'état des lieux).
- **Méthode éprouvée depuis le lot 6a**, à reprendre quand c'est possible : un banc hors système qui exerce le module seul, au hasard, contre un modèle témoin, avec un contrôle de cohérence de ses structures ; la correction jusqu'à ce que le banc passe ; puis la régression complète.
  - **Vérifier que le banc voit les erreurs** : fausser le code d'une façon à la fois (`mutations6h.py`) et regarder le banc échouer. Une mutation qui échappe montre ce que le tirage n'éprouve pas.
  - Un échec du banc n'est pas toujours un défaut du système : le modèle se trompe aussi (lot 6f, lot 6h pour l'ordre de deux refus).
  - Pour un module qui affiche, comparer l'écran à une image du modèle tracée en mémoire par `DRAW` (lot 6g).
  - Pour un module qui écrit sur le disque, **contrôler du dehors ce qui est écrit** (lot 6h) : `verifie_volume.py` lit l'image du volume sans passer par `FILES`. C'est lui qui a montré les blocs en double d'un fichier renommé avec son « # ». Au lot 6j, le banc écrit en plus ce que le volume doit contenir (`ATTENDU …`), et `verifie_ressources.py` le compare.
  - **Montrer l'avant et l'après** par un petit programme qui fait les mêmes appels sur les deux arbres, une exécution par scène pour qu'un arrêt n'emporte pas les suivantes (`demo6j.adb`, `demo6j.sh`) : c'est lui qui a confirmé chaque défaut trouvé à la lecture, et qui en a écarté un (`RELEASE_RESOURCE` était juste).
  - Quand une opération peut être refusée faute de place sans que le modèle puisse suivre (lot 6j : la mise à jour d'une fermeture), refaire le modèle d'après le système et compter ces resynchronisations, plutôt que d'éviter le cas.
  - Pour un module qui ne se joue pas au hasard (lot 6k) : **un banc qui tient la place du Bureau** et lance de vraies applications d'essai dont le comportement est dicté par leurs documents ; des scènes, une exécution chacune, dans un temps limité ; l'état du Bureau contrôlé après chaque scène. **Le même banc joué sur la base donne l'avant** : pas besoin d'un programme de démonstration à part. C'est le banc, pas la lecture, qui a trouvé le défaut le plus grave du lot (dans `NOYAU`).
  - Pour des données (les polices de la « ROM », lot 6l) : **un vérificateur qui les lit dans le source**, sans passer par le système, et applique les règles de celui qui s'en sert (`GLYPHE`). C'est lui qui a montré le symbole manquant collé au ü.
  - Une mutation qui échappe parce qu'une défense en aval la rattrape (lot 6l : la poignée détruite restait dans le cache, mais `PRETE` la relisait et échouait proprement) demande un banc qui **reprenne la ressource libérée** : allouer aussitôt, pour que l'ancienne poignée désigne autre chose.
  - Un banc qui joue le Bureau doit démarrer comme lui (`NOYAU.GO` sur une procédure de niveau paquetage : sans cela `CUR_TSK` vaut `NO_TSK` et les événements d'activation reviennent sans fin) et servir les mises à jour du fond (`BEGIN_UPDATE`, `END_UPDATE`), sinon le jeton n'est jamais rendu.

## 2. Démarrer la nouvelle session

1. **Le dépôt.** Cloner `Team-Ada-83-TLALOC/ada-83-kalinda` et regarder `git log`.
   - S'il contient le lot 6k (des commits de Vincent après « fignolages DRAW », `3ab4b47`), créer `git branch lot6k` dessus. Sinon, partir de ce qu'il contient et appliquer ce qui manque : `KALINDA_LOT_6J.patch` sur `3ab4b47`, puis `KALINDA_LOT_6K.patch`, `KALINDA_LOT_6K_SUITE.patch` et `KALINDA_LOT_6L.patch` (`git apply`, depuis la racine). Le 7 décembre au soir, `origin/main` était encore à `3ab4b47` : Vincent avait appliqué le lot 6j chez lui sans le pousser.
   - Le clone des sessions est **superficiel** (`--depth 1`) si l'on suit ce que dit l'outil de dépôt ; un `git clone` complet passe aussi (lot 6j) et donne l'historique.
   - Le dépôt n'a qu'une branche, `main`. Travailler sur une branche pour le lot suivant.
   - Les sessions ne peuvent pas pousser : l'application GitHub Claude n'est pas installée pour l'organisation. Les lots passent par Vincent. Les commits des lots 6a à 6k n'ont été faits que dans le clone de la session, pour produire le patch.
   - Ne pas committer les exécutables reconstruits (`systeme_x86_64_X11`, `essai_*_x86_64_X11`, `essai_memory`, `pose_appli_x86_64_X11` : dans le `.gitignore`, où le lot 6j ajoute `essai_ressources_x86_64_X11`, le lot 6k `essai_chargeur_x86_64_X11` et le lot 6l `essai_polices_x86_64_X11`).
2. **Les outils.** La session du lot 6l en a fait `outils_claude_6m.tar.gz` (voir son `LISEZMOI.md`, qui décrit chaque outil) :
   - les recopier dans `/home/claude/tools` ;
   - créer les liens `/home/claude/team-ada-83-tlaloc/ada-83-kalinda` **et** `/home/claude/ada-83-kalinda` vers le clone (les scripts y sont écrits en dur) ;
   - donner à `blocs_diff.py` la base et la cible par l'environnement (`BD_BASE=lot6l BD_CIBLE=lot6m`, depuis le lot 6l).

   Les outils du lot 6l :
   - `fix6l.py` (le lot, rejouable depuis le lot 6k suite : le module pris dans `fo6l/fonts_corps.adb`, écrit en blancs et mis en forme ; `GLOBALES.VERSION_RESSOURCES` ; `CHANGEMENT` dans `RESOURCES` ; les données des polices de la « ROM » ; les commentaires de la spécification), `fix6l_banc.py` (le banc `fo6l/essai_polices.adb`, `essai_polices.sh`, `verifie_polices.py`, l'éprouvette `POLI`, la scène 18 du chargeur, le modèle de `essai_trace`, le guide des applications, le `.gitignore`), `rejoue6l.sh` (remet le clone au lot 6k suite et applique les deux) ;
   - `mutations6l.py` (trente mutations, dans une copie du dépôt, `/tmp/mut6l`, écran `:93` ; une mutation peut viser la n-ième occurrence d'une ancre) ;
   - `regression_base6l.sh`, `compare6l.sh`, `enchaine6l.sh` (la base est `/tmp/base6k`, un `git worktree` de `lot6k_suite` où l'on construit le système et les trois applications) ; `planche6l.py` (le texte tracé par le modèle de `GLYPHE` sur les données des deux lots) ;
   - `lot6l_modele.md`, `lot6l_module_modele.md`, `lot6l_banc_modele.md`, `doc6l.sh` (les trois textes ; les relevés sont dans `docs6l/`), `docs6l/maj_docs6l.py` (l'état des lieux et la passation, de `docs6k_suite/arrivee` vers `docs6l/arrivee`).

   Les outils du lot 6k :
   - `fix6k.py` (le lot, rejouable depuis le lot 6j : la spécification, `FILES`, `RESOURCES`, `NOYAU`, `SEGMENT_LOADER`, un commentaire du Bureau ; `LIGNE( fichier, motif )` y rend une ligne entière repérée à blancs près, pour servir d'ancre à `R` et `RE`), `fix6k_banc.py` (le banc et les éprouvettes de `ch6k/`, écrits en blancs et mis en forme ; `essai_chargeur.sh` ; le scénario `lancements` ; le guide des applications ; le `.gitignore`), `fix6k_suite.py` (l'alerte du Bureau, rejouable depuis le lot 6k ; `fix6k_outils.py` porte `LIGNE`), `lot6k_suite_modele.md`, `docs6k_suite/maj_docs6k_suite.py` ;
   - `mutations6k.py` (vingt-huit mutations sur cinq fichiers, dans une copie du dépôt, `/tmp/mut6k`, écran `:93` ; une ancre y est comparée à blancs **et commentaires** près) ;
   - `regression_base6k.sh` et `compare6k.sh` (les captures comparées à celles de la base, `/tmp/base6j`), `enchaine6k.sh` (les deux régressions l'une après l'autre), `construit.sh` (reconstruire le système pendant qu'une régression tourne : voir § 4) ;
   - `lot6k_modele.md`, `lot6k_module_modele.md`, `lot6k_banc_modele.md`, `doc6k.sh` (les trois textes ; les relevés sont dans `docs6k/`), `planche6k.sh` ;
   - `docs6k/maj_docs6k.py` et `docs6k/chiffres.py` (l'état des lieux et la passation, de `docs6j/arrivee` vers `docs6k/arrivee`).

   Les outils du lot 6j :
   - `fix6j.py` (le lot, rejouable depuis le lot 6i : la spécification, l'entrée `SAME_FILE`, la table de la « ROM », et le corps pris dans `re6j/corps.adb`, écrit en blancs et mis en forme par le script), `fix6j_banc.py` (le banc `re6j/essai_ressources.adb`, `re6j/essai_ressources.sh`, `re6j/verifie_ressources.py`, la récolte dans `verifie_volume.py`, la ligne `RESSOURCES` de `essai_x11.sh`, le `.gitignore`), `refait6j.sh` (remet les sources au lot 6i, rejoue `fix6j.py`, reconstruit) ;
   - `mutations6j.py` (quarante-quatre mutations, dans une copie du dépôt, `/tmp/mut6j`, écran `:92`), `bilan6j.py` (les totaux d'une campagne) ;
   - `demo6j.adb`, `demo6j.sh`, `demo6j_table.py` (les deux récits côte à côte, en texte ou en tableau), `planche6j.sh` ;
   - `regression_base6j.sh` et `compare6j.sh` (les captures comparées à celles de la base, `/tmp/base6i`) ;
   - `lot6j_modele.md`, `lot6j_banc_modele.md`, `doc6j.sh`, `doc5b_lisible.py` (les cinq textes ; les chiffres sont dans `docs6j/`) ;
   - `docs6j/maj_docs6j.py` et `docs6j/chiffres.py` (l'état des lieux, ses bilans et la passation, de `docs6i/arrivee` vers `docs6j/arrivee`) ;
   - `re6k/` : les scripts qui ont fait passer le corps, le banc, le vérificateur et les modèles du premier lot 6j au lot refait (`passe1.py` à `passe4.py`, `banc1.py`, `banc2.py`…), et les versions d'origine (`*_6j_origine.*`). Ils ne se rejouent pas : `re6j/` est à jour.

   Les outils du lot 6i : `fix6i.py` et `fix6i_banc.py` (le lot, rejouable depuis le lot 6h), `mutations6i.py`, `demo6i.adb` et `demo6i.sh`, `lot6i_modele.md`, `docs6i/maj_docs6i.py` (l'état des lieux et la passation, depuis `docs6h/arrivee` vers `docs6i/arrivee`).

   Les outils nouveaux du lot 6h :
   - `fix6h.py` et `fi6h/fix_*.py` : les corrections du lot, rejouables depuis le lot 6g (`RACINE=/chemin python3 fix6h.py`). `CORPS` remplace un sous-programme entier, `CORPS2` garde son en-tête, `plage` prend des lignes autour d'une ligne repérée par une expression ;
   - `fi6h/essai_fichiers.adb` (le banc écrit en blancs) et `fi6h/forme.py` (mise en forme : tabulations de 10, commentaires en colonne 121) ;
   - `mutations6h.py` : quarante mutations, dans une copie du dépôt (`/tmp/mut6h`, écran `:92`) ;
   - `demo6h.adb`, `demo6h.sh` : les mêmes appels sur un volume neuf, à jouer sur deux arbres (avant et après) ; `planche6h.sh` ;
   - `bilan6h.py` (les totaux d'une campagne du banc), `compare6h.sh` et `regression_base6h.sh` (les captures comparées à celles de la base) ;
   - `lot6h_modele.md`, `lot6h_suite_modele.md` à `lot6h_suite4_modele.md`, `lot6h_banc_modele.md`, `doc6h.sh` ; les chiffres du lot sont dans `docs6h/chiffres.py` ;
   - `docs6h/maj_docs6h.py` (l'état des lieux et ses bilans, depuis les copies de `docs6h/depart`) et `docs6h/passation6h.md` (ce document).

   Les outils généraux : `rb.py` (`R( FICHIER, ANCIEN, NOUVEAU )` remplace un bloc repéré à blancs près, en gardant le codage et les fins de ligne), `ed.py`, `blocs_diff.py` et `doc5b.py` (le texte d'un lot depuis un modèle : `{{B fichier ligne}}`, `{{L fichier /début/ /fin/}}`, `{{F fichier}}`, `{{STAT}}`), `tout.sh` et `regression.sh`, `persistance2.sh` à `persistance7.sh`, `compare_regression6f.sh`, `gdb_banc.sh`, les `gdb_*.gdb`.
3. **Les paquets** : `apt-get update`, puis `gnat-13` (GNAT 13.3, `-gnat83`), `libx11-dev`, `xdotool` ; `xvfb`, `imagemagick`, `xz-utils`, `gdb` et `python3` étaient déjà là.
4. **La construction** :
   - `./make_x86_64_linux_X11.sh` (la cible de référence, une à deux minutes) ;
   - `./make_appli_x86_64_X11.sh bonjour` (de même pour `horloge` et `dossiers`).
   - `gcc -c -gnat83 -gnatR2 … src/api_bdy/kalinda.adb` donne la disposition de tous les types (c'est ainsi qu'a été écrit `verifie_volume.py`).

## 3. Conventions de travail

- **Livraison d'un lot** :
  - un texte « ancre, bloc à remplacer, bloc à insérer » en français, produit par `doc5b.py` depuis un modèle ; une procédure réécrite se donne entière ;
  - un patch `git diff -M --binary lotN lotN+1`, vérifié sur une copie de la base (`git worktree add --detach`), qui doit se construire, sans avertissement « space before tab » ni blanc de fin (`git -c core.whitespace=cr-at-eol diff --check`) ;
  - une planche de captures ;
  - la mise à jour de `KALINDA_ETAT_DES_LIEUX.md` (§ 1, un bilan, § 7) et de `doc/KALINDA_APPLICATIONS.md` si l'interface change.
- **Mise en forme** :
  - tabulations de 10 colonnes ; commentaires `--|` en colonne 121 ;
  - sources en ASCII, les accents passent par les constantes de `TYPES` (`E_AIGU`…) ;
  - fins de ligne mixtes : les sources du Bureau et la plupart des autres sont en CRLF ; `kalinda.ads`, `globales.ads`, `dialogs-impl`, `events-impl`, `segment_loader-impl`, `kalinda-files-impl-sync`, `-btrees` et `-caches`, `src/appli/*`, `src/api/memory.ads` et `src/essais/*` sont en LF. `ed.py` et `rb.py` conservent celles de chaque fichier.
  - Si un patch bute chez Vincent, voir d'abord les fins de ligne : `sed -i 's/\r*$/\r/' fichier`.
- **Ada 83**, à respecter pour TLALOC :
  - pas de déclaration d'objet après un corps ;
  - pas de mélange de `or` et `or else` sans parenthèses ;
  - les opérateurs d'un type déclaré dans un autre paquetage s'écrivent `NOYAU."/="( … )`, `VOLS."="( … )` ;
  - aucune lecture de paramètre `out` ;
  - pas d'attribut `'MIN` ni `'MAX` : c'est de l'Ada 95, que GNAT accepte pourtant en `-gnat83` ;
  - les bornes d'un intervalle sans type (`array ( 0 .. N - 1 )`, `for I in 0 .. N - 1`) doivent être des littéraux, des nombres nommés ou des attributs : écrire `INTEGER range 0 .. N - 1` ;
  - **un sous-programme appelé par son adresse** (filtre de `MODAL_DIALOG`, `FILE_FILTER`, action de contrôle, procédure de gain de place de `MEMORY`) doit être de niveau bibliothèque : il n'a pas de lien statique.
  - Les outils de l'hôte peuvent être en Ada 2012 ou en Python, jamais le système.
- **Ajouter un champ aux globales de programme** (`GLOBALES.PROG_TASK_GLOBS`) : il faut aussi le mettre dans les quatre agrégats, ceux de `kalinda-noyau-impl.adb`, `finder_code.adb` (`FINDER_GLOBS`), `ide_code.adb` et `kalinda-segment_loader-impl.adb`, et depuis le lot 6k dans celui du banc `src/essais/banc_chargeur.adb` (`MES_GLOBALES`). **Ajouter un champ au bloc de contrôle d'un fichier ouvert** (`FCB`) : deux agrégats, `SYNC_OPEN` (`kalinda-files-impl-sync.adb`) et `BTOPEN` (`kalinda-files-impl-btrees.adb`).
- **Ajouter une entrée d'interface** (le lot 6i en est un exemple complet, `fix6i.py`) :
  - la déclarer dans la spécification `src/api/kalinda.ads` (ou `memory.ads`) ;
  - dans `src/api_bdy/…`, agrandir la TOC et ajouter le corps de saut ;
  - dans `src/impl_sys/…-impl.adb`, ajouter la déclaration numérotée, l'adresse dans la TOC et le corps.
  - Une **variable** de la spécification est une copie propre à chaque application, jamais mise à jour par le système (`STD_FILTER_PROC`, `MEMORY.ERR`) : ce que le système tient doit passer par la table.
  - Les tables de sauts ne vérifient pas les profils : comparer à la main la spécification, le corps de saut et l'implantation.
  - **Une exception déclarée dans `kalinda.ads` n'est pas la même dans une application et dans le système** (lot 6j) : l'application a sa copie de la spécification (`-Bsymbolic`). Levée par le système, elle traverse la table de saut mais n'est rattrapée dans l'application que par `when others`. Les exceptions de `IO_EXCEPTIONS` et les prédéfinies passent (runtime GNAT partagé). Le Bureau, le chargeur et les bancs, liés au système, ne sont pas concernés. Accepté par Vincent pour l'instant : à régler avec TLALOC.
- **`RESOURCES` depuis le lot 6j** (le détail est dans `KALINDA_LOT_6J.md`, 6j.2 et 6j.3) :
  - la carte : les types `T( 1 .. NB_TYPES )` puis les références jusqu'à `NB_ELTS` ; une carte vide a `FIRST_RES_REF = 2` : ne pas lire `T'LAST` ;
  - la carte est relogeable et n'est pas verrouillée : les routines internes reçoivent `( HMAP, R )` et relisent `HMAP.all.all.T( R )` après tout appel qui alloue ; un bloc est verrouillé le temps d'une lecture ou d'une écriture de `FILES` ;
  - toute routine qui reçoit une poignée passe par `CHERCHE_REF`, tout fichier par `CARTE_DE` (jamais la « ROM ») ; un refus lève une exception de `RESOURCES` avant d'avoir rien changé ; seules les recherches rendent `null` ;
  - les noms : `E.NAMES` et `E.NAMES_SIZE`, des chaînes de style Pascal ; `OFS_IN_NAME` = −1 sans nom ; chaque chaîne appartient à une référence et une seule : on range par `AJOUTE_NOM` (à la fin), on ôte par `RETIRE_NOM` (qui corrige les décalages des autres), on lit par `LONG_NOM` et `CAR_NOM` ; un nom arrive toujours déjà sans blancs de fin (`SANS_BLANCS`) ;
  - une donnée s'ajoute à la fin du fichier (`AJOUTE_CORPS`), jamais sur la carte ; seul `ECRIT_CARTE` écrit la carte, les noms et le pointeur, après avoir réservé la place ; ce qui échoue est défait (`RAMENE`) ;
  - les poignées de la « ROM » sont dans la zone du système ;
  - après une modification de `kalinda-resources-impl.adb`, passer `scripts/essai_ressources.sh` (20 graines de 600 opérations, deux minutes) ; si `MAP_ELT`, `MAP_HEADER` ou `MEMORY.TABLES` changent, revoir `verifie_ressources.py`.
- **`FILES` depuis le lot 6h** :
  - les noms se comparent à la casse près (`MEME_NOM`) ; `TRANSLATE` rend toujours le nom tel que le catalogue l'écrit (`CHERCHE_NOM`). Toute opération par nom passe par `TRANSLATE` ; un contrôle « ce nom est-il pris ? » passe par `CHERCHE_NOM` ;
  - l'ordre des clés du catalogue est celui des codes de caractère : **ne pas le changer**, les volumes existants en dépendent ;
  - un fichier « #NOM » porte son contenu dans la partie ressources de son enregistrement fichier, un fichier « NOM » dans la partie données ; `RENAME` ne pose ni n'ôte le « # » d'un fichier ;
  - toute opération sur un fichier ouvert commence par `CONTROLE_FICHIER` ; le schéma d'une opération est : les contrôles, `VTSK.ATT`, l'opération dans un bloc qui fait `VTSK.FIN` sur exception, `VTSK.FIN` ;
  - un bloc de contrôle en service a l'indicateur `OPENED` ; `LIBERE_FCB` le rend. La table des blocs est relogeable : ne pas la renommer à travers `ALLOCENQUEUEFCB` ni une allocation ;
  - ce qui change la fin, les extensions ou le contenu d'un fichier pose `FILECHANGED` et appelle `PARTAGE` ; le catalogue est mis à jour par `REPORTE_AU_CATALOGUE` (`SYNC_FLUSH`), pas ailleurs ;
  - une page du cache est repérée par son bloc du disque ; la traduction (`FLOB_TO_LOB`) se fait avant de toucher aux pages ;
  - avant une suite d'insertions dans un arbre, `BTRESERVE` ; l'arbre des extensions s'ouvre avant le catalogue ;
  - `TRANSLATE` ne peut pas être appelée sous le verrou du volume (elle appelle `GET_CAT_INFO`, qui le prend) ;
  - après une modification de `FILES`, passer `scripts/essai_fichiers.sh` (20 graines de 600 opérations, une minute) ; si un type écrit sur le disque change, revoir `verifie_volume.py`.
- **`TEXT_EDIT` depuis le lot 6g** : positions de 0 à `E` ; table des lignes de `NLINES + 1` entrées ; toute opération passe par `ENTRER` et `SORTIR`, toute modification par `REMPLACER` ; `TE_SET_TEXT` partage la poignée ; après une modification, `scripts/essai_texte.sh` (`12 600`). Le détail est dans `KALINDA_LOT_6G.md`.
- **`DRAW` depuis les lots 6b à 6f** (le détail est dans les textes des lots) :
  - une région est en **forme normale** (rectangle sans données, vide en `((0,0),(0,0))`, cadre au plus juste) : toute routine qui en fabrique une finit par `NORMALISER` ; son contenu se lit comme des points d'inversion ; `POINT_2D` = V × 65536 + H, H signé ;
  - le port graphique est verrouillé (`INIT_PORT`) ; une région, un collecteur, une police ne le sont pas : ne pas garder un `renames X.all.all` à travers une allocation ;
  - tout tracé passe par le cœur commun de `std_procs` (la forme en région, `CADRE_DE_TRACE`, `RESTREINDRE`, `CHOISIR`, `REMPLIR_RECT` ou `REMPLIR_RGN`, à l'écran ou dans le plan du port) ; une forme faite d'arêtes passe par un collecteur ; tout transfert par `STD_PROCS.TRANSFERER` ; le texte est composé par `STD_TEXT` puis transféré ;
  - `PT_IN_RECT` exclut le bord droit et le bord bas ; les calculs d'ovale passent par `LONG_LONG` ; `MOVE_PORT_TO` déplace le cadre du plan ;
  - après une modification : `scripts/essai_regions.sh` (une demi-minute) et `scripts/essai_trace.sh` (`12 600`, six minutes).
- **`MEMORY` depuis le lot 6a** :
  - plus de place : `STORAGE_ERROR`, bloc intact ; mauvais usage : `CONSTRAINT_ERROR` ; `ERR` note le code ;
  - toute opération qui fait grandir un bloc par-dessus les en-têtes qui le suivent doit appeler `RECADRE_IALLOC` ;
  - garder l'adresse des données d'une poignée à travers un appel qui alloue suppose de la verrouiller (`HLOCK`) ;
  - après une modification de `memory-impl.adb`, passer `scripts/essai_memory.sh` (une minute).
- **Les docs du projet** :
  - `project_write` avec `local_path` exige d'avoir lu ou écrit le fichier en entier dans la session ; un fichier produit par un script doit donc être relu avec l'outil de lecture ; les chemins permis sont `/mnt/user-data/outputs` ou le répertoire de travail ;
  - un document de plus de 35 Ko environ se coupe ; l'outil de lecture refuse d'un seul tenant au-delà de 25 000 jetons. Les bilans des lots 1 à 5h sont dans `KALINDA_ETAT_DES_LIEUX_BILANS.md`, ceux des lots 6a à 6g dans `KALINDA_ETAT_DES_LIEUX_BILANS_6.md` ;
  - **`project_read` rend un document dans la conversation, pas dans un fichier** : pour le modifier, il faut une copie locale. Les versions du lot 6f sont dans `tools/docs6f` ; `docs6g/maj_docs6g.py` puis `docs6h/maj_docs6h.py` les amènent à l'état du lot 6h (l'état intermédiaire est gardé dans `docs6h/depart`, et l'état final dans `docs6h/arrivee`). Garder cette chaîne : chaque lot ajoute son script, et les retouches faites à la main après une livraison doivent y être reportées (elles ne l'avaient pas été après le lot 6g : il a fallu les retrouver) ;
  - réécrire un document existant peut être refusé une première fois : on lit, puis on recommence.
- **Prudence avec les copies de travail** : une branche ne peut être prise que par une seule (`git worktree add --detach` pour la base) ; écrire `cd … || exit` avant une commande qui modifie des fichiers par chemin relatif.

## 4. Banc d'essai

- `scripts/essai_x11.sh SCENARIO` lance KALINDA sur Xvfb, joue le scénario à la souris et écrit dans `essais/DATE_SCENARIO/` : captures, `console.txt`, `resume.txt`, `piles.txt`.
  - Il y a **41 scénarios** (le lot 6k ajoute `lancements`). `arret`, `barres` et `refus` finissent sur le code 0 ; les autres restent « vivants ».
  - **`FA.xz`** est un volume vierge de 1,44 Mo nommé `DISQUE_1`, fait par KALINDA (lot 5g). Pour le refaire : insérer un fichier de 1 474 560 zéros, Initialiser sous `DISQUE_1`, Éteindre, puis `xz -9`.
  - Dans la console, `BUREAU : EXCEPTION X` est une erreur du Bureau rattrapée par `REPRISE`, donc à traquer. `… TERMINE, CONSTRAINT_ERROR_RAISED` vient de Bonjour, qui déclenche exprès une exception sur la touche E (`application`, `multiprogramme`). `ZONE INVALIDE` vient de `VALIDATION_ZONE`.
  - **Depuis le lot 6h, `FILES` n'écrit plus de trace** : l'invite `DISK (I(nsert) nom > ` du lecteur de disquettes peut donc précéder, sur la même ligne, la première sortie d'un programme. Un script qui cherche une ligne par son début doit d'abord retirer l'invite (`sed 's/DISK (I(nsert) nom > //g'`) : `pose_appli.sh` et `essai_catalogue.sh` ont été corrigés ainsi.
- `tout.sh` (25 minutes, à lancer en arrière-plan) rejoue les 41 scénarios (`/tmp/regression.txt`), puis `persistance2.sh` à `persistance7.sh` et `scripts/essai_catalogue.sh` (`/tmp/tout.txt`). Il faut ensuite chercher les exceptions dans les consoles :

  ```
  for s in …; do d=$(ls -td essais/*_$s|head -1); grep -ah "BUREAU :\|_RAISED\|raised\|ZONE INVALIDE" $d/console.txt; done
  ```
  Si des scénarios n'ont ni « VIVANT » ni code de sortie, lire leur `appli.txt` : la pose d'une application a échoué.
- Pour comparer les captures à celles d'un autre état du système : une copie de la base (`git worktree`), sa propre régression (les deux ne peuvent pas tourner ensemble : `regression.sh` tue tous les `systeme_x86_64_X11`), puis `compare` d'ImageMagick capture par capture (`compare_regression6f.sh` en donne le modèle).
- **`scripts/essai_fichiers.sh [GRAINES] [OPERATIONS] [PREMIERE] [TRACE]`** (lot 6h) : le banc de `FILES`, sous Xvfb (`:79`, ou `KALINDA_ECRAN`), sortie dans `/tmp/essai_fichiers.txt` (ou `KALINDA_SORTIE`). Par défaut 20 graines de 600 opérations (une minute). Une exécution par graine, sur une copie neuve de `FA.xz`, puis `verifie_volume.py -c -v` sur l'image.
  - Chaque graine commence par 300 ouvertures et fermetures (les blocs de contrôle doivent être rendus). Les graines multiples de 5 ont un lest (volume presque plein) ; celles qui valent 5 modulo 10 ont en plus un catalogue chargé ; celles qui valent 1 modulo 3 finissent sans fermer ni démonter.
  - Pour une graine en échec : `scripts/essai_fichiers.sh 1 N GRAINE 1` écrit chaque opération ; `KALINDA_GARDE=/chemin` garde l'image du volume. Pour une exception : jouer `essai_fichiers_x86_64_X11` sous gdb avec `rbreak ^__gnat_rcheck_` (l'entrée standard doit donner `I FA`, et le répertoire courant porter `FA` et `ESSAI_FICHIERS.PARAM`).
  - La campagne du lot 6h : `80 800 1` puis `40 2500 101` (120 graines, 164 000 opérations, dix minutes en tout), sans échec ; `bilan6h.py` en fait les totaux.
- **`scripts/verifie_volume.py IMAGE [-v] [-l] [-c]`** (lot 6h) : la cohérence d'une image de volume, lue sans `FILES`. `-l` liste le catalogue. Utile aussi pour regarder ce qu'un scénario a laissé sur son `FA`.
- **`scripts/essai_texte.sh [GRAINES] [OPERATIONS] [PREMIERE]`** (lot 6g) : le banc de `TEXT_EDIT` (`:78`). Par défaut 10 graines de 600 opérations.
- **`scripts/essai_trace.sh [GRAINES] [OPERATIONS] [PREMIERE]`** (lots 6c à 6f) : le banc du tracé de `DRAW` (`:77`), 27 sortes d'opérations ; `12 600` prend six minutes. **`scripts/essai_regions.sh`** (lot 6b) : les régions ; 20 graines de 2000 opérations en une demi-minute. Leurs paramètres passent par un fichier `.PARAM` ; les programmes sont tués après leur bilan.
- **`scripts/essai_memory.sh [GRAINES] [OPERATIONS] [ZONE_KO]`** (lot 6a) : le banc de torture de `MEMORY`, sans écran ni volume ; une minute par défaut.
- **`scripts/essai_catalogue.sh`** (lot 2d) : le catalogue en deux sessions sur un même volume ; 64 puis 11 contrôles.
- La couverture d'un banc : compiler une copie avec `-cargs -fprofile-arcs -ftest-coverage -largs … -lgcov -Wl,-u,__gcov_dump`, puis `gdb -p PID -batch -ex 'call (void)__gcov_dump()'` pour un programme qui ne finit pas seul.
- **Les durées dépendent de la machine de la session** : le 7 décembre au soir, la régression prenait 20 minutes, `tout.sh` 35, la campagne du banc de `RESOURCES` 2, les 44 mutations 7 ; les 28 mutations du lot 6k, 10. Un `rm -rf` avec un joker est refusé par l'environnement : travailler dans des répertoires neufs.
- **Une commande ne peut pas dépasser dix minutes au premier plan, et l'environnement peut redémarrer** (lot 6i : la régression lancée en arrière-plan a été coupée au 32e scénario). Les fichiers restent. On reprend alors les scénarios absents de `/tmp/regression.txt` un à un, au premier plan, puis les persistances et le catalogue ; pour comparer les captures, le scénario interrompu a un répertoire de trop dans `essais/`.
- **`scripts/essai_ressources.sh [GRAINES] [OPERATIONS] [PREMIERE] [TRACE]`** (lot 6j) : le banc de `RESOURCES`, sous Xvfb (`:76`), sortie dans `/tmp/essai_ressources.txt`. Par défaut 20 graines de 600 opérations (deux minutes). Les graines multiples de 4 travaillent dans une petite zone, les multiples de 5 sur un volume presque plein. Après chaque graine, `verifie_volume.py` puis `verifie_ressources.py -a` sur l'image. `KALINDA_GARDE=/chemin` garde l'image et le récit d'une graine en échec ; `1 N GRAINE 1` écrit chaque opération. La campagne du lot 6j : `100 800 1` puis `40 2500 101` (140 graines, 180 000 opérations, deux minutes sur la machine de la session du 7 décembre au soir, vingt sur la précédente), sans échec ; `bilan6j.py` en fait les totaux.
- **`scripts/verifie_ressources.py IMAGE [-v] [-l] [-s] [-a FICHIER]`** (lot 6j) : les fichiers de ressources d'une image, lus sans KALINDA. `-l` liste les ressources, `-s` exige un fichier tassé et sans adresse (ce que le lot 6j écrit) ; un fichier sans pointeur de carte (le `#Desktop` vide de `FA.xz`) est un fichier vide d'avant le lot, signalé par une remarque. **Depuis le lot 6j, un scénario qui finit sur le code 0 et les persistances écrivent une ligne `RESSOURCES`** après la ligne `VOLUME`.
- Ne jamais lancer `pkill`, ni reconstruire le système ou une application, pendant qu'une régression tourne. Ne pas jouer de mutations en même temps : la machine n'a que deux cœurs, et les scénarios sont réglés à la seconde.
  - **`regression.sh` fait `pkill -f systeme_x86_64_X11` entre deux scénarios : toute commande dont la ligne contient ce nom est tuée**, y compris le shell d'une commande qui le cite (code de sortie 144) et une construction (`-o ../systeme_x86_64_X11`). S'il faut vraiment reconstruire pendant une régression : `construit.sh`, qui construit sous un autre nom et renomme, lancé seul.
- **`scripts/essai_chargeur.sh [SCENES]`** (lot 6k) : le banc de `SEGMENT_LOADER`, sous Xvfb (`:75`), sortie dans `/tmp/essai_chargeur.txt`. Dix-sept scènes, une exécution chacune, 120 secondes au plus par scène (`KALINDA_TEMPS`). Il construit le banc (`banc_chargeur.adb`, lié comme le système : `-bargs -shared … -ldl`) et neuf bibliothèques (`eprouvette_a` à `_i`), les pose avec `Enorme`, `Minuscule`, `Tordue`, `Nue`, `Fantome`. `KALINDA_MODELE=/tmp/modele` garde le volume où tout est posé : quinze secondes au lieu d'une minute (le modèle porte les chemins des bibliothèques : un par copie du dépôt). Pour une exception : jouer `essai_chargeur_x86_64_X11` sous gdb avec `rbreak ^__gnat_rcheck_`, le répertoire courant portant `FA` (une copie du modèle) et `ESSAI_CHARGEUR.PARAM` (le numéro de la scène), l'entrée standard donnant `I FA`.
- **`scripts/essai_polices.sh [GRAINES] [OPERATIONS] [PREMIERE]`** (lot 6l) : le banc de `FONTS`, sous Xvfb (`:74`), sortie dans `/tmp/essai_polices.txt`. Par défaut 10 graines de 400 opérations (deux minutes). Sept scènes ; il crée lui-même les fichiers de polices `PA` et `PB` sur le volume. Il passe d'abord `scripts/verifie_polices.py` sur le source ; `verifie_polices.py SOURCE CHICAGO_12:253` montre le dessin d'un caractère. Le banc du chargeur a depuis ce lot **dix-huit scènes** (la dix-huitième : `POLI`).
- Les positions connues (écran KALINDA 1024 × 768) sont en tête des scénarios.
  - Alerte −2 : OK en (377, 288), Annuler en (471, 288).
  - Standard File : liste des dossiers en (330, 202) ; boutons à x = 685 (Bureau y = 204, Éjecter 236, Annuler 406).
  - Bonjour : Fichier en x = 145 (Ouvrir 30, Enregistrer 48, Quitter 84).
  - Bureau : menu Fichier en x = 135, Remettre en place y = 137 et Imprimer y = 224 ; menu Édition en x = 195 (Copier 83, Presse-papiers 172).
  - Dossiers posés par `dossiers`, `liste` et `ouverts` : Vide 93, Ancien 176, Dossiers 260, Partant 338 (y = 100, ou 452 quand la fenêtre du volume est descendue).
- **Mise au point** : voir les fichiers `gdb_*.gdb`. On s'attache au processus après le lancement du scénario, en arrière-plan :

  ```
  P=$(pgrep -n -f "systeme_x86_64_X11$")
  timeout 150 gdb -batch -p $P -x gdb_contraintes.gdb
  ```
  C'est ainsi qu'a été trouvée, au lot 6h, l'exception du Bureau dans `ouverts` (`GET_VOL_INFO` d'un volume démonté).

## 5. Points d'architecture à garder en tête

- **Coopératif.** Un jeton (`JETON`) cédé dans `GET_NEXT_EVENT` ; `CUR_TSK` désigne son détenteur ; `GLOBALES.GLOBS( GADR( T ) )` donne les globales d'un programme.
- **`FRONT_WINDOW`** rend la première fenêtre **de la tâche courante**. `TYPE_OF`, `LIST_OF` et `INFO` lisent la constante de référence comme une information du Bureau : jamais sur une fenêtre d'un programme.
- **Listes du Bureau.** Elles forment un arbre depuis `DESKTOP_LIST` : la liste d'une fenêtre a pour `NEXT` la liste parente, et pour `E.ORIG_ELT_IDX` l'élément ouvert dans cette parente. Un élément parti reste dans sa liste, invisible. `REATTACHE` (lot 5g) change l'origine d'une fenêtre.
- **Le Bureau garde des numéros de volume** (`BOOT_VOL`, `VOLUMES_DU_BUREAU`) après avoir démonté le volume. `GET_VOL_INFO` d'un volume démonté le dit hors ligne (lot 6h) ; les autres opérations lèvent `NAME_ERROR`.
- **Mise à jour sans fenêtre.** Une mise à jour dont le message est `NO_WINDOW` est celle du fond du bureau.
- **Catalogue.** `VERSION_CATALOGUE` compte les changements faits par les programmes ; le Bureau l'utilise pour `RELIT_FENETRES`. `VERSION_CATALOGUE_TOUS` compte tous les changements ; Standard File l'utilise pour `RELIS`.
- **`MODAL_DIALOG`** compte `EN_DIALOGUE` ; un filtre nul veut dire le filtre standard ; il diffère les mises à jour des autres fenêtres jusqu'à la fin du dialogue, sauf celles que le filtre a déjà tracées (lot 5g).
- **`MEMORY`** (lot 6a) : une zone est un tableau d'en-têtes de 32 octets ; un bloc relogeable désigne son maître, qui le désigne ; `IALLOC` doit rester une frontière de bloc ; les blocs fixes vont en bas, les relogeables en haut des trous.
- **`SEGMENT_LOADER`** (lot 6k) :
  - un programme a une fiche (`FICHES`), une tâche Ada, une zone prise dans la zone origine, ses globales, un bloc programme et un bloc de tâche de `NOYAU` (`MAX_PROGS` = `NB_PROGRAMMES_MAX` + 2) ;
  - à sa fin, **sa tâche** rend ce qu'il a laissé (`FERME_TOUT` : fenêtres, `RSRC_ZONE_INIT`, `CLOSE_FILES_OF`), passe le premier plan (`QUITTE`) et rend le jeton ; **le Bureau** rend le reste en le relevant (`GET_EXITED`) ;
  - un chemin d'accès (`FCB`) note la tâche qui l'a ouvert (`OUVREUR`, `NO_TSK` pour les arbres du volume) ;
  - `LAUNCH` ne lève pas d'exception ; un lancement abandonné passe par `RENONCE`, qui rend tout et oublie les documents ;
  - `EXIT_TO_SHELL` pose `FIN_FORCEE` puis lève une exception interne ; `GET_NEXT_EVENT` la relève (`FIN_IMPOSEE`).
- **`RESOURCES`** (lot 6j) :
  - un fichier de ressources « #NOM » : l'en-tête à l'octet 0, le pointeur de carte à l'octet 257 (« RMAP », l'octet de la carte, son nombre d'éléments), les données à partir de l'octet 269, chacune précédée de sa taille, puis la carte (56 octets d'en-tête, 32 par élément : l'image d'un `MAPS.OBJET`), puis le bloc des noms. Après une mise à jour il n'y a pas de trou. Un fichier sans pointeur est vide ;
  - chaque programme a sa chaîne de cartes (`RES_GLOBS.TOP_MAP`), qui finit par celle de la « ROM », commune ; `CUR_MAP` est le fichier courant ;
  - les ressources de la « ROM » sont des données du corps de `RESOURCES` : leur poignée désigne ces données (`INROM`), sans bloc ;
  - le Bureau garde un `Desktop` ouvert par volume (`DESKTOPS`), fermé à l'éjection ; le chargeur ouvre la partie ressources d'un programme dans les globales de ce programme.
- **`FILES`** (lot 6h) :
  - le volume : bloc 3, l'enregistrement de volume ; bloc 4, la carte des blocs d'allocation ; à partir du bloc 5, les blocs d'allocation (un bloc logique chacun). Les deux arbres sont des fichiers (identificateurs 3 et 4), 22 blocs chacun au départ ;
  - le catalogue a trois sortes d'enregistrements, classés par dossier, sorte, puis nom ou identificateur : le lien remontant d'un dossier (son parent et son nom), l'enregistrement bureau d'un élément (`FINFO`), l'enregistrement fichier (fins et trois premières extensions de chaque partie). Une feuille en porte 5 ;
  - l'arbre des extensions porte les triplets au-delà des trois premières extensions, y compris ceux du catalogue ; il ne dépasse jamais son propre triplet ;
  - la racine est le dossier 1, la Corbeille le dossier 2, le premier identificateur libre 17 ;
  - `FILES` lève les exceptions de `IO_EXCEPTIONS` : `NAME_ERROR` (absent, nom incorrect), `USE_ERROR` (nom pris, occupé, volume plein), `STATUS_ERROR`, `MODE_ERROR`, `END_ERROR`, `DEVICE_ERROR` (structure incohérente) ; et `VOLOFFLINE`, la seule des siennes.

## 6. Ce qui reste

**Après le lot 6l** (`FONTS`), voir 6l.8 :
- les sept points à valider de `KALINDA_LOT_6L_BANC.md` (6l.8) : le format des polices venues d'un Macintosh, la famille 1, le compteur unique, `SET_FONT_LOCK`, les limites de `VALIDE`, des polices de plus dans la « ROM », les écrans d'une application qui trace un caractère ou une famille absents ;
- la « ROM » n'a que trois polices ; pas de mise à l'échelle.

**Après le lot 6k** (`SEGMENT_LOADER`), voir 6k.9 :
- `NOYAU` n'est pas revu (trois routines touchées) ;
- ~~le Bureau ne dit rien quand il ne peut pas changer la taille mémoire d'une application qui tourne~~ (une alerte, suite du lot 6k ; il reconnaît l'application par son nom seul, sans le dossier) ; son traite-exceptions autour de `LAUNCH` ne sert plus ;
- `CLOSE_FILES_OF` est visible des applications ; un fichier dont le volume est éjecté reste ouvert, sans propriétaire ;
- le banc ne voit pas si la bibliothèque d'un lancement abandonné est déchargée ;
- les points 2 et 5 à 8 de `KALINDA_LOT_6K_BANC.md` (6k.9) ; les points 1, 3 et 4 ont leur réponse.

**Après le lot 6j** (`RESOURCES`), voir 6j.15 :
- une application ne rattrape pas une exception de `RESOURCES` par son nom ; le format du fichier dépend de la disposition que GNAT donne à `MAPS.OBJET` ;
- deux programmes sur un même fichier de ressources ; ~~les fichiers de ressources qu'une application laisse ouverts à sa fin~~ (lot 6k) ;
- `ROM_MAP_HDL` est alloué dans la spécification : chaque application en alloue une copie qui ne sert pas ;
- `PROG_MAP`, `INIT_RESOURCES`, `SET_RES_PURGE`, `MAP_COMPACT` n'ont pas d'emploi (`RSRC_ZONE_INIT` en a un depuis le lot 6k) ;
- après une exception de `CLOSE_RES_FILE` (ou de `FILES.CLOSE`), la variable de l'appelant n'est pas remise à « fermé » ;
- les neuf points à valider de `KALINDA_LOT_6J_BANC.md` (6j.14).

**Après le lot 6h** (`FILES`), voir 6h.13 :
- le format du volume dépend de la disposition que GNAT donne à des types sans clause de représentation complète ;
- la copie d'un `FILE_TYPE` fermé dont le bloc a été repris ; `UNMOUNT` avec des fichiers ouverts ; `EJECT` d'un volume déjà hors ligne ;
- un nom de plus de 31 caractères est coupé sans erreur ; 32 767 identificateurs par volume ;
- les performances du cache, de `CHERCHE_NOM` et de l'énumération par indice ;
- ~~les huit points à valider de `KALINDA_LOT_6H_BANC.md`~~ (validés) ; les deux points de `KALINDA_LOT_6I.md`.

**Après le lot 6g** (`TEXT_EDIT`) :
- la table des lignes refaite du début à chaque modification ;
- le presse-papiers du Bureau contourne encore `TE_INSERT` (lot 5h) ;
- `TE_FROM_SCRAP`, `TE_TO_SCRAP` vides (pas de gestionnaire du presse-papiers).

**Après les lots 6b à 6f** (`DRAW`) :
- pas de mise à l'échelle des polices ; `SPACE_EXTRA` en pixels entiers ;
- `ROW_BYTES` n'est pas lu ; le moteur des transferts calcule chaque pixel ; `WRITE_MASKED_PAT_LINES` et `TRANSFER_LINES` du pilote n'ont plus d'appelant ;
- une grande forme oblique enregistrée dans une région peut dépasser 16 383 points d'inversion ; les ovales de plus de 32 767 pixels ;
- `X11_INPUT.LISTEN` ne s'arrête pas sans une première entrée ;
- les quatre points à valider de `KALINDA_LOT_6E_SUITE.md`.

**Après le lot 6a** (`MEMORY`) :
- `MOVE_HHI` est vide ; pas de `MEM_ERROR` ;
- la procédure d'avertissement de purge n'est jamais appelée (`RESOURCES` n'en a plus besoin : une ressource modifiée n'est plus purgeable, lot 6j) ;
- `VALIDATION_ZONE` pourrait reprendre les contrôles de `MEMORY.CONTROLE` ; `MEMCPY` et `MEMCMP` en commentaire dans `memory.adb`.

**Après le lot 5h** :
- un dossier ouvert rangé dans un dossier fermé perd sa fenêtre (sa position est notée) ; un dossier posé sur le bureau et déplacé par un programme n'est pas suivi ;
- le dépôt suit des exécutables et le `FA` de travail : `git rm --cached` à décider avec Vincent.

**Plus anciens, toujours ouverts** (voir les « Reste » de l'état des lieux) :
- une application qui tourne ne peut pas être rangée : il faudrait que `FILES` déplace un fichier ouvert ;
- la place des applications dans le `Desktop` (`'APPL'`) ; le `Desktop` n'est écrit qu'à l'éjection ou à l'arrêt ;
- un masque dessiné à part dans la pose ;
- la fenêtre Corbeille sur tous les volumes ; les articles du menu Fichier (Lire les informations, Dupliquer, Remettre en place) ne sont jamais regrisés ;
- les images de la ROM et les polices à redessiner (lot 3g) ; les noms internes ;
- le Pascal restant en commentaire (`cleanup`, `icons`) ; les blocs d'Ada désactivés (lot 4 du § 7) ; les avertissements GNAT (§ 6).
