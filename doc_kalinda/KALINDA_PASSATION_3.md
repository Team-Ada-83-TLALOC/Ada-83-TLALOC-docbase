# KALINDA — Passation de session (après le lot 6t), § 2 et 3

Suite de `KALINDA_PASSATION.md` (§ 1) ; les § 4 à 6 sont dans `KALINDA_PASSATION_2.md`.

## 2. Démarrer la nouvelle session

1. **Le dépôt.** Cloner `Team-Ada-83-TLALOC/ada-83-kalinda` et regarder `git log`.
   - S'il contient le lot 6k (des commits de Vincent après « fignolages DRAW », `3ab4b47`), créer `git branch lot6k` dessus. Sinon, partir de ce qu'il contient et appliquer ce qui manque : `KALINDA_LOT_6J.patch` sur `3ab4b47`, puis `KALINDA_LOT_6K.patch`, `KALINDA_LOT_6K_SUITE.patch` et `KALINDA_LOT_6L.patch` (`git apply`, depuis la racine). Le 8 décembre, `origin/main` contient le lot 6l : `5165c09` (« revue resources et segment loader », lots 6j et 6k) puis `f8564f0` (« revue FONTS ok »), la base du lot 6m ; `01f52e2` (« revue EVENTS ok ») est le lot 6m, `3980ae5` (« revue de WINDOWS faite ») le lot 6n, la base du lot 6o (`CONTROLS`) ; appliquer ensuite `KALINDA_LOT_6O.patch` s'il n'est pas poussé.
   - Le clone des sessions est **superficiel** (`--depth 1`) si l'on suit ce que dit l'outil de dépôt ; un `git clone` complet passe aussi (lot 6j) et donne l'historique.
   - Le dépôt n'a qu'une branche, `main`. Travailler sur une branche pour le lot suivant.
   - Les sessions ne peuvent pas pousser : l'application GitHub Claude n'est pas installée pour l'organisation. Les lots passent par Vincent. Les commits des lots 6a à 6k n'ont été faits que dans le clone de la session, pour produire le patch.
   - Ne pas committer les exécutables reconstruits (`systeme_x86_64_X11`, `essai_*_x86_64_X11`, `essai_memory`, `pose_appli_x86_64_X11` : dans le `.gitignore`, où le lot 6j ajoute `essai_ressources_x86_64_X11`, le lot 6k `essai_chargeur_x86_64_X11`, le lot 6l `essai_polices_x86_64_X11`, le lot 6m `essai_evenements_x86_64_X11`, le lot 6n `essai_fenetres_x86_64_X11`, le lot 6o `essai_controles_x86_64_X11` et le lot 6p `essai_menus_x86_64_X11`).
2. **Les outils.** La session du lot 6t (la même que celle des lots 6r et 6s) en a fait `outils_claude_6u.tar.gz` (voir son `LISEZMOI.md`, qui décrit chaque outil) :
   - les recopier dans `/home/claude/tools` ;
   - créer les liens `/home/claude/team-ada-83-tlaloc/ada-83-kalinda` **et** `/home/claude/ada-83-kalinda` vers le clone (les scripts y sont écrits en dur) ;
   - donner à `blocs_diff.py` la base et la cible par l'environnement (`BD_BASE=lot6t BD_CIBLE=lot6u`, depuis le lot 6l).

   Les outils du lot 6t :
   - `de6t/` : le banc (`banc_noyau.adb`, `.ads`, `essai_noyau.adb`, `essai_noyau.sh`) et ses deux adaptateurs (`adaptateur_base.adb` pour le noyau du lot 6s, `adaptateur_lot.adb` pour celui du lot 6t : la constante `CAPACITE`, puis `--@CORPS`, puis les quatre routines), le corps de `NOYAU` (`noyau_corps.adb`), sa spécification (`spec_noyau.txt`), la liste des corps de saut (`noyau_saut.txt` : nom, sorte, profil, arguments), `fix_docs.py` ; le tout **écrit en blancs**. `pose6t.sh [RACINE] [base|lot]` compose et pose le banc, `fix6t.py` fait le lot (les deux corps, la spécification, `SEGMENT_LOADER`, `GLOBALES`, les appels de `GO`, `ASM_CODE`, l'adaptateur du lot, les textes du dépôt, le retrait de l'IDE), `rejoue6t.sh` remet les sources au commit du banc et rejoue.
   - `avant6t.sh` (le banc sur la base `/tmp/base6t`, scène par scène), `voisins6t.sh`, `mutations6t.py` (trente-sept mutations dans `/tmp/mut6t`, écran `:93` ; un dernier champ `C` ou `C 1 2 3` joue la mutation contre le banc du chargeur), `compare6t.sh` (**les captures du lot sont comparées à celles de la régression précédente du même clone**, celle du lot 6s : la régression de la base n'a pas été rejouée, la base étant le lot 6s plus le banc).
   - `lot6t_modele.md`, `lot6t_module_modele.md`, `lot6t_banc_modele.md`, `doc6t.sh` ; `docs6t/maj_docs6t.py` et `docs6t/coupe_passation.py` ; `docs6t/NOTES_6T.md` (le journal).
   - **Un programme lancé en arrière-plan est arrêté au bout de trente minutes par défaut** : `tout.sh` (régression, persistances, catalogue) ne tient plus dans ce délai. Lancer `regression.sh`, puis `persistances.sh` (la seconde moitié de `tout.sh`), chacun avec le plus long délai permis, et attendre dans le même tour.
   - **`blocs_diff.py` est corrigé une seconde fois** : quand un bloc commençait par une suppression pure réunie à des changements plus bas, le « bloc à insérer » reprenait en tête la ligne commune qui précède le bloc (un `use SYSTEM;` en double dans le texte du lot 6t, corrigé avant livraison). Les blocs des lots 6r et 6s, recalculés, sont les mêmes avant et après la correction.
   - **Ada 83 : aucune déclaration d'objet, de type ou de constante après un corps** dans une même partie déclarative : la constante de l'adaptateur est posée en tête du banc, ses routines après les déclarations.
   - **Un refus qui lève une exception se contrôle par une routine du banc qui la rattrape** (`GLOBALES_DE` rend une adresse-marque, `COURANTE_REFUSEE` vérifie qu'elle est levée et que rien n'a changé).
   - **Quand un banc doit se construire sur deux interfaces différentes** (la base et le lot), isoler dans un adaptateur les seuls appels dont le profil change, et garder le reste identique.

   Les outils du lot 6s :
   - `de6s/` : le banc (`banc_pilotes.adb`, `.ads`, `essai_pilotes.adb`, `essai_pilotes.sh`) et le corps de `DEVICES` (`devices_corps.adb`) **écrits en blancs, déjà indentés** (le module est court : pas d'`indente.py`), `spec_devices.txt`, `fix_guide.py` ; `pose6s.sh [RACINE]` pose le banc, `fix6s.py` le lot (le corps, le corps de saut, la spécification, l'entrée 33 de `DIALOGS`, les propriétés de la « ROM », le Bureau, les sept dialogues à icône, l'essai de `OPEN_ALL_DRIVERS` à la ligne `--@LOT` du banc, le guide), `rejoue6s.sh` (`BANC=<commit du banc>`) remet les sources et rejoue.
   - `avant6s.sh` (le banc sur la base, scène par scène, 60 secondes au plus), `voisins6s.sh`, `mutations6s.py` (cinquante-huit mutations dans `/tmp/mut6s`, écran `:93`, vingt secondes chacune), `regression_base6s.sh`, `compare6s.sh`, `enchaine6s.sh` (la base est `/tmp/base6s`, un `git worktree` du commit du banc).
   - `lot6s_modele.md`, `lot6s_module_modele.md`, `lot6s_banc_modele.md`, `doc6s.sh` ; `docs6s/maj_docs6s.py` et `docs6s/coupe_passation.py` ; `docs6s/NOTES_6S.md` (le journal).
   - **`blocs_diff.py` est corrigé** : quand une insertion et une suppression séparées par une ligne commune étaient réunies en un bloc, le « bloc à insérer » perdait cette ligne commune. Les textes des lots précédents peuvent avoir ce défaut là où un bloc ajoute une ligne et en retire une autre un peu plus bas ; le patch, lui, est juste.
   - **Ada 83 : `others` dans un agrégat de tableau à associations nommées n'est permis qu'en paramètre, résultat de fonction, composant d'un agrégat ou expression qualifiée** : dans une affectation, écrire `TYPE'( A => …, others => … )`.

   Les outils du lot 6r :
   - **Une session neuve n'a ni GNAT ni xdotool** : `apt-get update && apt-get install -y gnat-13 xdotool x11-utils x11-apps libx11-dev xvfb netpbm`, puis `./make_x86_64_linux_X11.sh` (le dépôt public se clone sans jeton). **Les programmes laissés en arrière-plan sont arrêtés quand la réponse se termine** : une régression lancée par `nohup` ne survit pas à la fin du tour ; la relancer et attendre dans le même tour (`sleep` par tranches de moins de dix minutes), `regression_base6r.sh` reprend où elle en était.
   - `ou6r/` : le banc (`b1.adb` à `b3.adb`) et le corps de `TOOL_UTILS` (`c0.adb`, `c1.adb`) écrits à plat, `spec_tool_utils.txt` ; `pose6r.sh [RACINE]` pose le banc, `fix6r.py` le lot (le corps, la spécification, le saut de `UNPACK_BITS`, l'entrée 119 de `DRAW`, le guide), `rejoue6r.sh` (`BANC=<commit du banc>`) remet les sources et rejoue. **Ada 83 : aucune déclaration d'objet ou de type après un corps** ; dans le banc elles sont dans des paquetages `D_…` suivis de `use`.
   - `avant6r.sh`, `apres6r.sh`, `voisins6r.sh`, `mutations6r.py` (cent vingt-quatre mutations ; `PART=0/2` et `1/2` dans deux copies du dépôt, écrans `:93` et `:94` ; quinze secondes par mutation), `regression_base6r.sh`, `compare6r.sh`, `enchaine6r.sh` (la base est `/tmp/base6r`, un `git worktree` du commit du banc).
   - `lot6r_modele.md`, `lot6r_module1_modele.md`, `lot6r_module2_modele.md`, `lot6r_banc_modele.md`, `doc6r.sh` ; `docs6r/maj_docs6r.py` et `docs6r/coupe_passation.py` ; `docs6r/NOTES_6R.md` (le journal de la session).

   Les outils du lot 6q :
   - `di6q/` : le banc (`b1.adb` à `b3.adb`) et le corps de `DIALOGS` (`c0.adb` à `c2.adb`) **écrits à plat**, sans indentation, les déclarations sous la forme `NOM  : TYPE  := VALEUR` ; `di6q/indente.py` leur donne l'indentation et l'alignement (les lignes entre `--@TEL` et `--@FIN_TEL` sont recopiées telles quelles), puis `fi6h/forme.py` met les tabulations. `pose6q.sh [RACINE]` pose le banc, son script et le scénario `dialogues` ; `fix6q.py` (`RACINE=…`) pose le lot (le corps, `di6q/spec_dialogs.txt` pour le paquetage de `kalinda.ads`, le champ des globales et les cinq agrégats, dont celui du banc du chargeur, `di6q/fix_autres.py` pour Standard File et le guide) ; `rejoue6q.sh` remet les sources au commit du banc, rejoue `fix6q.py` et reconstruit.
   - `avant6q.sh` (le relevé sur la base, scène par scène, mode figé), `apres6q.sh` (dix graines sur le lot, puis `voisins6q.sh`), `mutations6q.py` (cent vingt-cinq mutations, chacune contre la scène qui doit la voir ; `PART=0/3` à `2/3` dans trois copies du dépôt, écrans `:93` à `:95` ; `SEULS=…` ; `TOUT=1` pour toutes les scènes).
   - `regression_base6q.sh`, `compare6q.sh`, `enchaine6q.sh` (la base est `/tmp/base6q`, un `git worktree` du commit du banc) ; `planche6q.sh`.
   - `lot6q_modele.md`, `lot6q_module1_modele.md` à `lot6q_module3_modele.md`, `lot6q_banc_modele.md`, `doc6q.sh` (les cinq textes ; les relevés et les textes écrits à la main sont dans `docs6q/`) ; `docs6q/maj_docs6q.py` et `docs6q/coupe_passation.py` (l'état des lieux et la passation) ; `docs6q/NOTES_6Q.md` (le journal de la session).
   - Pour refaire le commit du banc sous celui du lot : `git stash ; git reset --hard HEAD~1 ; git stash pop ; git add -A ; git commit --amend --no-edit ; git cherry-pick <ancien commit du lot>`.

   Les outils du lot 6p :
   - `fix6p_banc.py` (le banc écrit en blancs dans `me6p/` et mis en forme, `essai_menus.sh`, le scénario `choix` et sa place dans `regression.sh`, le `.gitignore`) et `fix6p.py` (le lot : `me6p/menus_corps.adb`, le corps de `MENUS` entier, mis en forme et posé en CRLF ; `me6p/fix_spec.py` pour `kalinda.ads` ; `me6p/fix_autres.py` pour le guide), rejouables depuis `d50d4dc` ; `pose6p.sh` et `pose_corps6p.py` ne reposent que le banc ou que le corps ; `rejoue6p.sh` ; `avant6p.sh` (le banc sur la base, scène par scène : une scène qui ne finit pas n'emporte pas les suivantes) ;
   - `mutations6p.py` (soixante-dix-neuf mutations ; `PART=0/2` et `PART=1/2` en jouent chacun la moitié, dans deux copies du dépôt et sur deux écrans ; **une copie du dépôt faite par `tar --exclude=essais` perd `src/essais`** : écrire `--exclude=./essais`) ; `voisins6p.sh` ;
   - `regression_base6p.sh`, `compare6p.sh`, `enchaine6p.sh` (la base est `/tmp/base6p`, un `git worktree` du commit du banc) ; `planche6p.sh` (quatre gestes du banc gardés par `KALINDA_GARDE`, les captures du scénario `choix`) ;
   - `lot6p_modele.md`, `lot6p_module1_modele.md` à `lot6p_module3_modele.md`, `lot6p_banc_modele.md`, `doc6p.sh` (les cinq textes ; les relevés sont dans `docs6p/`), `docs6p/maj_docs6p.py` (l'état des lieux et la passation, de `docs6o/arrivee` vers `docs6p/arrivee`) et `docs6p/coupe_passation.py`.

   Les outils du lot 6o :
   - `fix6o_banc.py` (le banc écrit en blancs dans `co6o/` et mis en forme, `essai_controles.sh`, le scénario `controles` et sa place dans `regression.sh`, le `.gitignore`) et `fix6o.py` (le lot : la partie récrite de `CONTROLS`, prise dans `co6o/controls_debut.adb` et `co6o/controls_corps.adb` et posée entre les parties gardées du fichier ; `DIALOG_SELECT` ; le Bureau ; `co6o/fix_spec.py` pour `kalinda.ads` ; le guide des applications), rejouables depuis `3980ae5` dans cet ordre ; la branche `base6o` est ce commit ; `rejoue6o.sh` remet les sources à la base, rejoue `fix6o.py` et reconstruit ; `pose6o.sh` repose le banc seul ;
   - `mutations6o.py` (soixante-six mutations ; `PART=0/2` et `PART=1/2` en jouent chacun la moitié, dans deux copies du dépôt et sur deux écrans) ; `voisins6o.sh` ; `gdb6o.sh "GRAINE OPS SCENE" [RACINE]` (le banc sous gdb, la pile à chaque exception) ;
   - `regression_base6o.sh`, `compare6o.sh`, `enchaine6o.sh` (la base est `/tmp/base6o`, un `git worktree` de `3980ae5` où `fix6o_banc.py` pose le banc) ; `planche6o.sh` et `planche6o_demo.sh` (la scène 8 du banc capturée sur les deux lots, les captures du scénario `controles`) ;
   - `lot6o_modele.md`, `lot6o_module1_modele.md`, `lot6o_module2_modele.md`, `lot6o_banc_modele.md`, `doc6o.sh` (les quatre textes ; les relevés sont dans `docs6o/`), `docs6o/maj_docs6o.py` (l'état des lieux, coupé en deux, et la passation, de `docs6n/arrivee` vers `docs6o/arrivee`).

   Les outils du lot 6n :
   - `fix6n_banc.py` (le banc écrit en blancs dans `fe6n/` et mis en forme, `essai_fenetres.sh`, la commande `CACH` de l'éprouvette, la scène 20 du chargeur, le scénario `fenetres` et sa place dans `regression.sh`, le `.gitignore`) et `fix6n.py` (le lot : `WINDOWS`, routine par routine, par la fonction `routine()` qui remplace le bloc exact d'une routine, de son en-tête en colonne 1 au premier `end` en colonne 1 ; `FERME_TOUT` ; le Bureau ; les commentaires de `kalinda.ads`), rejouables depuis `01f52e2` dans cet ordre, puis `fix6n_guide.py` (le guide des applications, troisième commit) ; la branche `base6n` est ce commit ;
   - `mutations6n.py` (trente-cinq mutations, `/tmp/mut6n`, écran `:93`) ; `voisins6n.sh` (les bancs voisins à la suite) ;
   - `regression_base6n.sh`, `compare6n.sh`, `enchaine6n.sh` (la base est `/tmp/base6n`, un `git worktree` du commit du banc seul) ; `planche6n.sh` (le banc avant et après, les captures du scénario `fenetres`) ;
   - `lot6n_modele.md`, `lot6n_banc_modele.md`, `doc6n.sh` (les deux textes, que `split6n.py` coupe ensuite en cinq ; les relevés sont dans `docs6n/`), `docs6n/maj_docs6n.py` (l'état des lieux et la passation, de `docs6m/arrivee` vers `docs6n/arrivee`).

   Les outils du lot 6m :
   - `fix6m_banc.py` (le banc écrit en blancs dans `ev6m/` et mis en forme, `essai_evenements.sh`, la commande `MASQ` de l'éprouvette, la scène 19 du chargeur, le scénario `commandes` et sa place dans `regression.sh`, le banc de `TEXT_EDIT`, le `.gitignore`) et `fix6m.py` (le lot : le pilote clavier, les globales et leurs cinq agrégats, `EVENTS`, `MENU_KEY`, les commentaires de `kalinda.ads`, le guide des applications), rejouables depuis `f8564f0` ; la branche `base6m` est ce commit ;
   - `mutations6m.py` (vingt-sept mutations, `/tmp/mut6m`, écran `:93`) ;
   - `regression_base6m.sh`, `compare6m.sh`, `enchaine6m.sh` (la base est `/tmp/base6m`, un `git worktree` du commit du banc seul) ; `planche6m.sh` (le banc avant et après, les captures du scénario `commandes`) ;
   - `lot6m_modele.md`, `lot6m_banc_modele.md`, `doc6m.sh` (les deux textes ; les relevés sont dans `docs6m/`), `docs6m/maj_docs6m.py` (l'état des lieux et la passation, de `docs6l/arrivee` vers `docs6m/arrivee`).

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
- **Ajouter un champ aux globales de programme** (`GLOBALES.PROG_TASK_GLOBS`) : il faut aussi le mettre dans les quatre agrégats (le lot 6m l'a fait pour `MASQUE_EVENEMENTS`), ceux de `kalinda-noyau-impl.adb`, `finder_code.adb` (`FINDER_GLOBS`), `ide_code.adb` et `kalinda-segment_loader-impl.adb`, et depuis le lot 6k dans celui du banc `src/essais/banc_chargeur.adb` (`MES_GLOBALES`). **Ajouter un champ au bloc de contrôle d'un fichier ouvert** (`FCB`) : deux agrégats, `SYNC_OPEN` (`kalinda-files-impl-sync.adb`) et `BTOPEN` (`kalinda-files-impl-btrees.adb`).
- **Ajouter une entrée d'interface** (le lot 6i en est un exemple complet, `fix6i.py`) :
  - la déclarer dans la spécification `src/api/kalinda.ads` (ou `memory.ads`) ;
  - dans `src/api_bdy/…`, agrandir la TOC et ajouter le corps de saut ;
  - dans `src/impl_sys/…-impl.adb`, ajouter la déclaration numérotée, l'adresse dans la TOC et le corps.
  - Une **variable** de la spécification est une copie propre à chaque application, jamais mise à jour par le système (`STD_FILTER_PROC`, `MEMORY.ERR`) : ce que le système tient doit passer par la table.
  - Les tables de sauts ne vérifient pas les profils : comparer à la main la spécification, le corps de saut et l'implantation.
  - **Une exception déclarée dans `kalinda.ads` n'est pas la même dans une application et dans le système** (lot 6j) : l'application a sa copie de la spécification (`-Bsymbolic`). Levée par le système, elle traverse la table de saut mais n'est rattrapée dans l'application que par `when others`. Les exceptions de `IO_EXCEPTIONS` et les prédéfinies passent (runtime GNAT partagé). Le Bureau, le chargeur et les bancs, liés au système, ne sont pas concernés. Accepté par Vincent pour l'instant : à régler avec TLALOC.
- **`MENUS` depuis le lot 6p** (le détail est dans `KALINDA_LOT_6P.md`, 6p.2) :
  - un menu est désigné par le numéro donné à `NEW_MENU` (champ `ID` de `MENU_INFO`) ; 1 et 2 sont les menus du système, 0 veut dire aucun ; `RANG( B, ID )` donne sa place dans une barre ;
  - seules les fonctions de table (`NOMBRE`, `DEBUT`, `TEXTE`, `INDICATEUR`, `FIXE_INDICATEUR`, `SEPARATION`) lisent le format d'un menu, et seule `REMPLACE` le retaille ; `CHOISISSABLE` est la règle commune à `MENU_SELECT` et à `MENU_KEY` ;
  - toute lecture d'une barre passe par `BARRE_COURANTE` ou `BARRE_AFFICHEE`, qui l'accordent (`ACCORDE` y remet les menus du système du moment) ; le menu allumé est dans la barre (`HILITED`) et ne change que dans `ALLUME`, `RETIRE`, `CLEAR_MENU_BAR` et à la fin de `MENU_SELECT` ;
  - seuls `DRAW_MENU_BAR`, `HILITE_MENU`, `MENU_KEY`, `MENU_SELECT` et `FLASH_MENU_BAR` touchent l'écran, et seulement si la barre du programme est celle qui est affichée ;
  - aucun `renames` d'un menu ou d'une barre à travers un appel qui peut allouer ; toutes les routines rendent le port courant ;
  - après une modification de `kalinda-menus-impl.adb`, passer `scripts/essai_menus.sh` (10 graines de 300 opérations, vingt minutes ; `2 300 1` pour un essai rapide).
- **`CONTROLS` depuis le lot 6o** (le détail est dans `KALINDA_LOT_6O.md`, 6o.2) :
  - aucun `renames` de la fiche d'un contrôle à travers un appel : une routine qui trace en prend une copie (`K : constant CONTROL_REC := C.all.all.O`), une routine qui écrit le fait par `C.all.all.O.CHAMP := …` après les appels qui allouent ; la poignée du titre passe par une variable locale ;
  - le tracé (`STD_DRAW_PROC`) se fait dans le port de la fenêtre du contrôle, avec un stylo ordinaire, dans l'intersection du cadre et de la découpe du port ; le port courant, le stylo, la police et la découpe sont rendus ; le message reçoit la partie à tracer (une flèche, `THUMB`, ou tout) ;
  - `HILITE` : `NOTHING` (actif), `INACTIVE` (grisé) ou la partie en exergue ; `HILITE_CONTROL`, `SET_CTL_VALUE`, `SET_CTL_MIN`, `SET_CTL_MAX` et `SHOW_CONTROL` ne tracent que si quelque chose change : **la mise à jour d'une fenêtre doit appeler `DRAW_CONTROLS`** ;
  - un contrôle inactif rend `INACTIVE` à `TEST_CONTROL` et `FIND_CONTROL`, `NOTHING` à `TRACK_CONTROL` ; un contrôle caché ou nul rend `NOTHING` partout ; un titre vide a une poignée nulle ;
  - le champ `DATA` de la fiche ne sert plus (la région du curseur a disparu) ;
  - après une modification de `kalinda-controls-impl.adb`, passer `scripts/essai_controles.sh` (10 graines de 300 opérations, vingt minutes ; `2 300 1` pour un essai rapide).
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
  - un document de plus de 35 Ko environ se coupe ; l'outil de lecture refuse d'un seul tenant au-delà de 25 000 jetons. Les bilans des lots 1 à 5h sont dans `KALINDA_ETAT_DES_LIEUX_BILANS.md`, ceux des lots 6a à 6i dans `KALINDA_ETAT_DES_LIEUX_BILANS_6.md`, ceux des lots 6j à 6o dans `KALINDA_ETAT_DES_LIEUX_BILANS_6J.md` (depuis le lot 6o : l'état des lieux dépassait 60 Ko) ;
  - **`project_read` rend un document dans la conversation, pas dans un fichier** : pour le modifier, il faut une copie locale. Les versions du lot 6f sont dans `tools/docs6f` ; `docs6g/maj_docs6g.py` puis `docs6h/maj_docs6h.py` les amènent à l'état du lot 6h (l'état intermédiaire est gardé dans `docs6h/depart`, et l'état final dans `docs6h/arrivee`). Garder cette chaîne : chaque lot ajoute son script, et les retouches faites à la main après une livraison doivent y être reportées (elles ne l'avaient pas été après le lot 6g : il a fallu les retrouver) ;
  - réécrire un document existant peut être refusé une première fois : on lit, puis on recommence.
  - la passation est coupée en trois par `docs6t/coupe_passation.py` (après `maj_docs6t.py`) ; le script d'un lot suivant part de `docs6t/arrivee/KALINDA_PASSATION_ENTIERE.md` et recoupe ;
  - `project_write` par `local_path` refuse un fichier lu par morceaux puis récrit, même relu en entier : en faire une copie sous un autre nom dans le répertoire de travail, la lire, l'écrire.
- **Prudence avec les copies de travail** : une branche ne peut être prise que par une seule (`git worktree add --detach` pour la base) ; écrire `cd … || exit` avant une commande qui modifie des fichiers par chemin relatif.

La suite (§ 4 à 6) est dans `KALINDA_PASSATION_2.md`.
