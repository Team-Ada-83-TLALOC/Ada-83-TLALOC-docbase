# KALINDA — Lot 6q : le banc, le scénario, les mutations, l'avant et l'après, la régression, les points à valider

Suite de `KALINDA_LOT_6Q.md`.

## 6q.5 Le banc

`scripts/essai_dialogues.sh [NB_GRAINES] [OPERATIONS] [PREMIERE] [SCENE] [MODE]` (par défaut 10, 300, 1, 0 pour toutes les scènes, 0) construit le banc (`src/essais/essai_dialogues.adb`, le corps dans `banc_dialogues.adb`) et le lance une fois par graine sur un écran Xvfb (`:71`, ou `KALINDA_ECRAN`). Comme le Bureau, il appelle `NOYAU.GO` et devient le programme au premier plan. Il monte le volume, y crée un fichier de ressources et y range un modèle d'alerte à lui (le numéro 1000, deux boutons, quatre stades différents) : la « ROM » n'a qu'une alerte, à un seul bouton.

Le banc tient un **modèle** du dialogue à l'essai : pour chaque item son genre, s'il est actif, sa boîte, son texte, s'il est caché ; le champ de saisie courant, s'il est ouvert, sa sélection ; les quatre textes de `PARAM_TEXT`. Son dialogue ordinaire a douze items : deux boutons, une case, un bouton radio (item inactif), deux textes fixes (l'un actif), deux champs de saisie (l'un actif), une icône, un item utilisateur, une image, un contrôle de ressource. Après chaque opération, `CONTROLE` compare le système au modèle :
- le port courant est celui qu'on attend (le banc travaille avec le port du gestionnaire de fenêtres comme port courant : les routines ne doivent pas dépendre du port) ;
- pour chaque item, `GET_D_ITEM` (genre, actif, boîte, décalée de 16384 s'il est caché), `GET_I_TEXT`, et pour un contrôle, s'il est visible (`TEST_CONTROL`) ;
- `EDIT_FIELD` et `EDIT_OPEN` ; pour le champ courant, l'éditeur : son texte est la poignée de l'item, sa longueur, sa sélection, sa boîte, actif ou non ;
- **l'écran** : le contenu de la fenêtre, lu dans le plan de l'écran, contre l'image que le modèle trace dans un plan en mémoire par les couches basses (`TEXT_BOX` pour les textes, les `^0` à `^3` remplacés par le modèle ; un cadre autour d'un champ ; `PLOT_ICON` ; l'icône et le contour d'une alerte). Les contrôles sont recopiés de l'écran (`CONTROLS` a son banc) : le banc vérifie seulement qu'un contrôle visible est tracé, et qu'un contrôle caché laisse du blanc. L'éditeur est éteint le temps de la photo : ni sélection ni trait d'insertion.

Les huit scènes :

1. **Création, items, destruction.** `NEW_DIALOG` (le port, le genre de la fenêtre, le premier champ courant et sélectionné) ; les items hors de la table ; vingt cas de dialogue nul, de ressource absente, de poignée nulle ; la mémoire après cinq dialogues créés, tracés, édités puis détruits (dont un texte partagé par deux items) ; trois dialogues à la fois (`SET_I_TEXT` retrouve le sien après la destruction du dernier créé, puis d'un dialogue du milieu de la liste) ; les cinq dialogues de la « ROM » ; des numéros de chaîne au bord et hors de la liste, une liste absente ; un dialogue invisible (rien à l'écran, l'item utilisateur n'est pas appelé, `SEL_I_TEXT` ouvre son champ) ; un dialogue à titre ; `SET_DA_FONT`.
2. **Le tracé.** `PARAM_TEXT` après la création, des textes avec `^0` à `^3` à plusieurs occurrences, `^5`, un `^` final, un paramètre de près de 300 caractères ; `DRAW_DIALOG` avec la découpe du port réduite, puis `UPDATE_DIALOG` avec une région (ce qui est hors de la découpe doit rester blanc, la découpe et le port courant sont rendus) ; la plume du port rendue ; l'item utilisateur appelé une fois, dans le port du dialogue, découpé à sa boîte (il peint bien plus large) ; la mémoire après vingt tracés.
3. **Les items.** `FIND_D_ITEM` ; `HIDE_D_ITEM` et `SHOW_D_ITEM` de chaque item, deux fois chacun ; les deux champs cachés puis montrés ; `SET_I_TEXT` (tracé aussitôt, vide, de 300 caractères, du champ courant, d'un item caché) ; `SEL_I_TEXT` (bornes dans le désordre, au-delà du texte, un texte fixe, un bouton, hors table, un champ caché) ; couper, copier, coller, effacer ; `SET_D_ITEM` (un texte déplacé, le champ courant changé en texte fixe, le champ courant déplacé).
4. **`DIALOG_SELECT` et `IS_DIALOG_EVENT`**, avec des événements fabriqués : la frappe dans un champ inactif puis actif, avec Commande, répétée, le retour arrière, Tab (deux champs, puis un seul) ; un clic au milieu de chaque item ; les clics hors du dialogue, hors des items, à la place d'un item caché ; l'activation et la désactivation d'une autre fenêtre puis du dialogue ; une autre fenêtre devant.
5. **`MODAL_DIALOG`, la souris et le clavier.** Voir plus bas.
6. **Les alertes.** Voir plus bas.
7. **La zone serrée.** `NEW_DIALOG` pendant que le bloc de son modèle est déplacé, puis une dizaine d'opérations pendant que celui du dialogue l'est.
8. **Au hasard** : `SET_I_TEXT`, `HIDE_D_ITEM`, `SHOW_D_ITEM`, `SEL_I_TEXT`, `PARAM_TEXT`, des touches (Tab, retour arrière, Commande, répétée), des clics, `DRAW_DIALOG` avec l'un ou l'autre port courant, `SET_D_ITEM`, la destruction et la création du dialogue ; `CONTROLE` après chaque opération. Les graines paires jouent toute la scène en zone serrée.

### La scène 5

Avant d'entrer dans `MODAL_DIALOG`, le banc écrit une ligne `ACTION N PAS PAS ...` que le script joue sur l'écran : `C X Y` (un clic), `K TOUCHE` (une touche de `xdotool` : `Return`, `Escape`, `Tab`, `alt+period` — la touche Commande est Alt). Les autres touches sont postées par le banc (`POST_EVENT`). Un filtre de garde appelle le filtre standard, et rend l'item 99 si `MODAL_DIALOG` n'est pas revenu en huit secondes : un cas qui ne revient pas est un échec, pas un blocage.

Elle essaie : Retour (avec le filtre par défaut, avec un filtre nul), Entrée, Échap, Commande-point ; la frappe dans le champ inactif (pas de retour ; le point sans Commande est écrit), Tab puis une touche dans le champ actif (retour à chaque touche), une touche répétée, Commande-Q qui n'écrit rien ; un filtre d'application qui avale une touche (item 0) puis rend un item ; un clic sur chaque sorte d'item (le bouton radio d'un item inactif et le contrôle absent ne rendent rien, la case ne change pas de valeur) ; un clic à droite puis à gauche du texte d'un champ (le point d'insertion à la fin, au début) ; la frappe après un clic sur un autre item ; un clic hors du dialogue (le son 1, puis le silence après `ERROR_SOUND( NULL_ADDRESS )`) ; Retour et Échap quand le bouton est grisé, quand l'item est inactif, quand l'item 2 n'est pas un bouton. À la fin, le texte du champ dit qu'aucune de ces touches n'y a été écrite.

### La scène 6

Le filtre que le banc donne à l'alerte travaille pendant qu'elle est à l'écran : au troisième événement nul, il compare l'écran au modèle (le texte, l'icône, le contour du bouton par défaut) ; puis il efface tout le contenu et l'invalide, attend, et compare encore : ce qui n'est tracé qu'une fois ne revient pas. Il poste alors la touche qui ferme l'alerte. Au retour, le banc vérifie l'item rendu, le son demandé à sa procédure de son, le stade, le port courant (un autre port que celui du gestionnaire de fenêtres, pour voir qu'il est rendu), qu'aucune fenêtre ne reste, la mémoire.

Les quatre routines sur l'alerte −1 de la « ROM », cinq fois de suite (le stade monte jusqu'à 3 et y reste), `RESET_ALRT_STAGE`, l'alerte −2 (aucun stade n'a de boîte), une ressource absente, un filtre qui rend l'item 1 tout de suite ; puis l'alerte 1000 du banc : stade 0 (Annuler par défaut, son 2), stade 1 (OK, son 1), stade 2 (pas de boîte, son 3), stade 3 (Annuler, son 0), et une alerte fermée par Échap. Son modèle est invisible : l'alerte doit le montrer.

### La zone serrée

Le banc remplit la zone d'un bloc qui ne laisse presque rien ; la première allocation qui n'y tient pas appelle sa procédure de gain de place, qui rend ce bloc et **déplace le bloc visé** (le modèle, ou le dialogue) en l'agrandissant derrière un bloc posé là pour l'empêcher de grandir sur place ; le tassement de la zone le déplace aussi. `MOVE_HHI` ne fait rien dans `MEMORY`, d'où ce détour. Le déplacement n'est pas garanti à chaque opération (une opération qui n'alloue rien ne déplace rien) : la scène 7 exige que la zone ait été serrée neuf fois au moins et le bloc vu déplacé trois fois au moins.

### Avant et après

Le relevé du lot 6p est fait scène par scène (une scène qui s'arrête n'emporte pas les suivantes), avec le cinquième argument à 1 : la scène au hasard ne change alors pas les textes de `PARAM_TEXT`, que le lot 6p remplaçait à la création — sans cela ce seul changement de règle masquerait tout le reste. Hors de la scène 2, le banc crée ses dialogues avec des paramètres sans effet (`^0` vaut « ^0 »).

| | Scène | Lot 6p | Les premiers échecs |
|---|---|---|---|
| 1 | Création, items, destruction | **21 échecs** | CAS 16 DES DIALOGUES NULS, DES RESSOURCES ABSENTES ET DES ITEMS HORS TABLE : EXCEPTION<br>TOUR 1 : DIALOG\_SELECT REND HIT FALSE ITEM 5, ATTENDU TRUE 5<br>EXCEPTION DANS LA SCENE |
| 2 | Le tracé | **4 échecs** | PARAM\_TEXT APRES LA CREATION DU DIALOGUE : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (74,14), DANS L'ITEM 3, TRUE A L'ECRAN)<br>EXCEPTION DANS LA SCENE |
| 3 | Les items | **46 échecs** | HIDE\_D\_ITEM( 1 ) : ITEM 1 : LE CONTROLE EST FALSE (VISIBLE)<br>HIDE\_D\_ITEM( 3 ) : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (74,14), DANS L'ITEM 3, TRUE A L'ECRAN)<br>HIDE\_D\_ITEM( 4 ) : CHAMP COURANT 4 OUVERT FALSE, ATTENDU 5 TRUE<br>SHOW\_D\_ITEM( 4 ) : CHAMP COURANT 4 OUVERT TRUE, ATTENDU 5 TRUE<br>HIDE\_D\_ITEM( 5 ) : EDITEUR : LONGUEUR 10 SELECTION 10 10 ACTIF TRUE VUE (70,60)-(250,76), ATTENDU 10 0 10 TRUE<br>SHOW\_D\_ITEM( 5 ) : LE TEXTE DE L'EDITEUR N'EST PAS CELUI DE L'ITEM 4 |
| 4 | `DIALOG_SELECT`, `IS_DIALOG_EVENT` | **46 échecs** | UNE TOUCHE AVEC COMMANDE : ITEM 4 : GET\_I\_TEXT REND "abq", ATTENDU "ab"<br>TAB : LE CHAMP 5 : ITEM 4 : GET\_I\_TEXT REND "abq?", ATTENDU "ab"<br>UNE TOUCHE DANS LE CHAMP 5 (ACTIF) : DIALOG\_SELECT REND HIT FALSE ITEM 4, ATTENDU TRUE 5<br>TAB : RETOUR AU CHAMP 4 : ITEM 4 : GET\_I\_TEXT REND "abq??", ATTENDU "ab"<br>TAB, UN SEUL CHAMP VISIBLE : ITEM 4 : GET\_I\_TEXT REND "abq??g?", ATTENDU "g"<br>DIALOG\_SELECT SONNE POUR UN CLIC HORS DU DIALOGUE |
| 5 | `MODAL_DIALOG`, souris et clavier | **ne finit pas** (28 échecs avant) | ENTREE : MODAL\_DIALOG REND 99, ATTENDU 1<br>RETOUR, ENTREE, ECHAP, COMMANDE-POINT : ITEM 4 : GET\_I\_TEXT REND "??.", ATTENDU "SANS TITRE"<br>DEUX TOUCHES DANS LE CHAMP 4 : ITEM 4 : GET\_I\_TEXT REND "??.a.", ATTENDU "a."<br>TAB PUIS UNE TOUCHE DANS LE CHAMP 5 : ITEM 4 : GET\_I\_TEXT REND "??.a.?x", ATTENDU "a."<br>COMMANDE-Q, TAB, U, RETOUR : ITEM 4 : GET\_I\_TEXT REND "??.a.?xq?u", ATTENDU "u"<br>UNE TOUCHE AVALEE PAR LE FILTRE, PUIS RETOUR : EXCEPTION DANS MODAL\_DIALOG |
| 6 | Les alertes | **48 échecs** | ALERT( -1 ), TRACEE : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (21,74), HORS DES ITEMS, FALSE A L'ECRAN)<br>ALERT( -1 ) : LE PORT COURANT N'EST PAS RENDU<br>UNE ALERTE : 192 OCTETS PERDUS<br>ALERT D'UN MODELE ABSENT : EXCEPTION<br>STOP\_ALERT( 1000 ), STADE 0 : LA FENETRE DE L'ALERTE N'EST PAS VISIBLE<br>STOP\_ALERT( 1000 ), STADE 0 : L'ALERTE REND 1, ATTENDU 2 |
| 7 | La zone serrée | **1 échec** | EXCEPTION DANS LA SCENE |
| 8 | Au hasard | **1 échec** | CLIC SUR L'ITEM 1 : DIALOG\_SELECT REND HIT FALSE ITEM 0, ATTENDU TRUE 1 |

Soit 8 scènes sur 8 en échec, 195 échecs.

Sur le lot 6p, la scène 1 lève une exception dans dix-neuf des vingt cas de dialogue nul, de ressource absente et d'item hors de la table, puis s'arrête sur une exception au premier des cinq tours ; la scène 2 s'arrête au `PARAM_TEXT` d'un texte de plus de 255 caractères ; la scène 7 s'arrête sur une exception dès la création du dialogue, son modèle déplacé. Dans la scène 5, `MODAL_DIALOG` ne revient que par la garde pour Entrée, Échap, Commande-point et pour tous les clics (le port courant n'est pas celui du dialogue), et lève une exception quand le filtre rend l'item 0 ; la scène ne finit pas dans le temps accordé, chaque cas qui ne revient pas attendant la garde. Dans la scène 6, aucune alerte n'a de contour, l'icône a disparu à la seconde comparaison, le port courant n'est pas rendu, 192 octets sont perdus par alerte, et l'alerte du banc, dont le modèle est invisible, ne paraît pas. Sur dix graines, la scène 8 s'arrête entre les opérations 1 et 5.

Depuis le lot 6q : **0 échec sur 10 graines de 300 opérations**.

### Le scénario `dialogues`

`scripts/essai_x11.sh dialogues` (le 46ᵉ scénario de la régression) joue les règles du clavier dans le Bureau, avec ses vrais dialogues : dans la confirmation d'« Initialiser », Échap vaut Annuler et rien n'est initialisé ; redemandée, Retour vaut OK ; dans le dialogue du nom, Commande-A n'écrit rien, la frappe remplace le nom sélectionné, Tab resélectionne le champ et une nouvelle frappe le remplace ; Retour initialise le volume sous ce nom.

### La planche

`KALINDA_LOT_6Q.png` : en haut, sur le lot 6p puis sur le lot 6q : l'alerte « nom déjà pris » du scénario `renommer` (le bouton par défaut entouré), puis deux captures du scénario `dialogues` — après Échap dans la confirmation d'« Initialiser » (elle reste ; elle est fermée), puis après Retour (le dialogue du nom dans les deux cas : sur le lot 6p, Retour a fermé la confirmation restée ouverte). En bas, le dialogue du nom : Commande-A puis « Neuf », Tab puis « Autre » — sur le lot 6p le « a » et la tabulation sont écrits dans le champ, sur le lot 6q « Neuf » remplace le nom sélectionné, puis « Autre » le remplace.

### Les bancs voisins

Joués sur le lot 6q, à la suite : les événements (3 graines de 2000 opérations), les fenêtres, les contrôles et les menus (4 graines de 300 opérations chacun), le texte (5 graines de 600 opérations) : **aucun échec**. Le banc du chargeur (20 scènes) ne se construisait plus : il a son propre agrégat de globales, auquel il manquait le nouveau champ `DIALOGUES`. La ligne est ajoutée (elle est dans le patch) ; les 20 scènes passent.

## 6q.6 Les mutations

`tools/mutations6q.py` remet un défaut à la fois dans une copie du dépôt et joue le banc ; une mutation est **vue** si le banc échoue. Chacune est jouée contre la scène qui doit la voir (la scène 5 dure trois minutes). Les mutations marquées « comme avant » remettent un défaut du lot 6p.

| Mutation | Vue | Premier échec par scène |
|---|---|---|
| Q1 SONNE : la procedure de son nulle est appelee (comme avant) | oui |  |
| Q2 SET\_DA\_FONT est sans effet | oui | S1 : SET\_DA\_FONT : LA POLICE DU PORT DU DIALOGUE EST 0 |
| Q3 NEW\_DIALOG : la police des dialogues n'est pas posee dans le port | oui | S1 : SET\_DA\_FONT : LA POLICE DU PORT DU DIALOGUE EST 0 |
| Q4 CHAINE\_DE : un indice hors de la liste lit au-dela | oui | S1 : DES NUMEROS DE CHAINE HORS DE LA LISTE : EXCEPTION |
| Q5 CHAINE\_DE : une liste absente est lue (comme GET\_IND\_STRING) | oui | S1 : UNE LISTE DE CHAINES ABSENTE : EXCEPTION |
| Q6 POSE\_TEXTE : la poignee n'est pas agrandie | oui | S3 : EXCEPTION DANS LA SCENE |
| Q7 SUBSTITUE : ^3 n'est pas un parametre | oui | S2 : TEXTES AVEC ^0 A ^3 : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (192,14), DANS L'ITEM 3, FALS |
| Q8 SUBSTITUE : un ^ en fin de texte lit au-dela | oui | S2 : EXCEPTION DANS LA SCENE |
| Q9 TRACE\_ITEM : les parametres ne sont pas remplaces au trace | oui | S2 : PARAM\_TEXT APRES LA CREATION DU DIALOGUE : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (74,14) |
| Q10 PARAM\_TEXT : un texte de plus de 255 caracteres | oui | S2 : EXCEPTION DANS LA SCENE |
| Q11 CHARGE\_CHAMP : la poignee de texte de TE\_NEW est perdue (comme avant) | oui | S1 : CINQ DIALOGUES CREES PUIS DETRUITS : 960 OCTETS PERDUS |
| Q12 CHARGE\_CHAMP : le texte du champ n'est pas selectionne | oui | S1 : NEW\_DIALOG : EDITEUR : LONGUEUR 10 SELECTION 10 10 ACTIF FALSE VUE (70,60)-(250,76), ATTENDU 10 0 10 FALSE |
| Q13 CHARGE\_CHAMP : l'editeur ne prend pas la boite du champ | oui | S4 : TAB : LE CHAMP 5 : EDITEUR : LONGUEUR 10 SELECTION 0 10 ACTIF TRUE VUE (70,60)-(250,76), ATTENDU 10 0 10 TRUE |
| Q14 CHARGE\_CHAMP : le clic precedent n'est pas oublie | oui | S4 : CLIC SUR L'ITEM 5 : LE CLIC DANS UN CHAMP LAISSE UNE SELECTION |
| Q15 CHARGE\_CHAMP : le champ courant n'est pas note | oui | S1 : NEW\_DIALOG : CHAMP COURANT 0 OUVERT FALSE, ATTENDU 4 FALSE |
| Q16 CHAMP\_COURANT : l'ancien champ n'est pas eteint | oui | S4 : TAB : LE CHAMP 5 : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (86,60), DANS L'ITEM 4, TRUE A L |
| Q17 CHAMP\_COURANT : le champ n'est pas ouvert | oui | S4 : TAB : LE CHAMP 5 : CHAMP COURANT 5 OUVERT FALSE, ATTENDU 5 TRUE |
| Q18 CHAMP\_SUIVANT : un champ cache est pris | oui | S4 : TAB, UN SEUL CHAMP VISIBLE : CHAMP COURANT 5 OUVERT TRUE, ATTENDU 4 TRUE |
| Q19 CHAMP\_SUIVANT : ne revient pas au debut | oui | S4 : TAB : RETOUR AU CHAMP 4 : CHAMP COURANT 5 OUVERT TRUE, ATTENDU 4 TRUE |
| Q20 DISPOSE\_DIALOG : le dialogue reste en tete de la liste du programme | oui | S1 : PLUSIEURS DIALOGUES : EXCEPTION |
| Q21 DISPOSE\_DIALOG : le dialogue reste au milieu de la liste | oui | S1 : PLUSIEURS DIALOGUES : EXCEPTION |
| Q22 DISPOSE\_DIALOG : l'editeur n'est pas rendu | oui | S1 : CINQ DIALOGUES CREES PUIS DETRUITS : 2240 OCTETS PERDUS |
| Q23 DISPOSE\_DIALOG : la fenetre reste | oui | S1 : DISPOSE\_DIALOG LAISSE UNE FENETRE |
| Q24 DISPOSE\_DIALOG : les textes ne sont pas rendus | oui | S1 : CINQ DIALOGUES CREES PUIS DETRUITS : 1280 OCTETS PERDUS |
| Q25 DISPOSE\_DIALOG : un texte partage est rendu deux fois | oui | S1 : EXCEPTION DANS LA SCENE |
| Q26 DISPOSE\_DIALOG : l'argument n'est pas remis a nul | oui | S1 : DISPOSE\_DIALOG NE REMET PAS SON ARGUMENT A NUL |
| Q27 DISPOSE\_DIALOG d'un dialogue nul | oui | S1 : CAS 2 DES DIALOGUES NULS, DES RESSOURCES ABSENTES ET DES ITEMS HORS TABLE : EXCEPTION |
| Q28 NEW\_DIALOG d'un modele nul | oui | S1 : CAS 11 DES DIALOGUES NULS, DES RESSOURCES ABSENTES ET DES ITEMS HORS TABLE : EXCEPTION |
| Q29 NEW\_DIALOG : le titre n'est pas lu | oui | S1 : LE TITRE DU DIALOGUE EST "       ", ATTENDU "ANNULER" |
| Q30 NEW\_DIALOG : la fenetre n'est pas du genre dialogue | oui | S1 : NEW\_DIALOG : LA FENETRE N'EST PAS DU GENRE DIALOGUE |
| Q31 NEW\_DIALOG : tous les items sont actifs | oui | S1 : NEW\_DIALOG : ITEM 3 : GET\_D\_ITEM REND STATIC\_TEXT TRUE (70,10)-(390,44), ATTENDU STATIC\_TEXT FALSE (70,10)-(39 |
| Q32 NEW\_DIALOG : pas de champ courant | oui | S1 : NEW\_DIALOG : CHAMP COURANT 0 OUVERT FALSE, ATTENDU 4 FALSE |
| Q33 NEW\_DIALOG : le dernier champ de saisie est le champ courant | oui | S1 : NEW\_DIALOG : CHAMP COURANT 5 OUVERT FALSE, ATTENDU 4 FALSE |
| Q34 NEW\_DIALOG : le dialogue n'est pas dans la liste du programme | oui | S3 : SET\_I\_TEXT D'UN TEXTE FIXE, TRACE AUSSITOT : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (71, |
| Q35 GET\_NEW\_DIALOG d'une ressource absente | oui | S1 : CAS 10 DES DIALOGUES NULS, DES RESSOURCES ABSENTES ET DES ITEMS HORS TABLE : EXCEPTION |
| Q36 COULD\_DIALOG d'une ressource absente | oui | S1 : CAS 12 DES DIALOGUES NULS, DES RESSOURCES ABSENTES ET DES ITEMS HORS TABLE : EXCEPTION |
| Q37 TRACE\_ITEM : le cadre d'un champ n'est pas trace | oui | S1 : NEW\_DIALOG, EVENEMENTS SERVIS : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (67,57), HORS DES  |
| Q38 TRACE\_ITEM : le cadre d'un champ est hors de sa decoupe | oui | S1 : NEW\_DIALOG, EVENEMENTS SERVIS : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (67,57), HORS DES  |
| Q39 TRACE\_ITEM : la decoupe n'est pas reduite a la boite (l'item utilisateur deborde) | oui | S2 : LE DIALOGUE NEUF : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (0,0), HORS DES ITEMS, TRUE A L' |
| Q40 TRACE\_ITEM : la decoupe du port est ignoree | oui | S2 : DRAW\_DIALOG, LA DECOUPE REDUITE : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (21,10), DANS L' |
| Q41 TRACE\_ITEM : un champ qui n'est pas courant n'est pas trace | oui | S1 : NEW\_DIALOG, EVENEMENTS SERVIS : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (72,94), DANS L'IT |
| Q42 TRACE\_ITEM : l'icone n'est pas tracee | oui | S1 : NEW\_DIALOG, EVENEMENTS SERVIS : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (21,10), DANS L'IT |
| Q43 TRACE\_ITEM : la procedure de l'item utilisateur n'est pas appelee | oui | S2 : LE DIALOGUE NEUF : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (270,60), DANS L'ITEM 7, FALSE A |
| Q44 TRACE : un dialogue invisible est trace | oui | S1 : UN DIALOGUE INVISIBLE EST TRACE |
| Q45 TRACE : le port courant n'est pas rendu | oui | S2 : DRAW\_DIALOG CHANGE LE PORT COURANT |
| Q46 TRACE : la decoupe du port n'est pas rendue | oui | S2 : UPDATE\_DIALOG NE REND PAS LA DECOUPE DU PORT |
| Q47 TRACE : les regions ne sont pas rendues | oui | S2 : VINGT DRAW\_DIALOG : 3616 OCTETS PERDUS |
| Q48 TRACE : la plume du port n'est pas rendue | oui | S2 : DRAW\_DIALOG NE REND PAS LA PLUME DU PORT |
| Q49 UPDATE\_DIALOG : la region est ignoree | oui | S2 : UPDATE\_DIALOG : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (21,10), DANS L'ITEM 6, TRUE A L'E |
| Q50 TRACE : l'icone d'une alerte n'est pas retracee (comme avant) | oui | S6 : STOP\_ALERT( -1 ), TRACEE : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (20,10), HORS DES ITEMS |
| Q51 TRACE : pas de contour autour du bouton par defaut | oui | S6 : ALERT( -1 ), TRACEE : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (21,74), HORS DES ITEMS, FALS |
| Q52 TRACE : le contour a deux points d'epaisseur | oui | S6 : ALERT( -1 ), TRACEE : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (22,76), HORS DES ITEMS, FALS |
| Q53 FIND\_D\_ITEM ne trouve rien | oui | S3 : FIND\_D\_ITEM AU MILIEU DE L'ITEM 1 REND 0 |
| Q54 BOUTON\_ACTIF : un item inactif est pris | oui | S5 : RETOUR (ITEM OK INACTIF) PUIS ECHAP : MODAL\_DIALOG REND 1, ATTENDU 2 |
| Q55 BOUTON\_ACTIF : un bouton grise est pris | oui | S5 : RETOUR (OK GRISE) PUIS ECHAP : MODAL\_DIALOG REND 1, ATTENDU 2 |
| Q56 STD\_FILTER : Entree ne vaut pas Retour | oui | S5 : ENTREE : MODAL\_DIALOG REND 99, ATTENDU 1 |
| Q57 STD\_FILTER : Echap est ignore | oui | S5 : ECHAP : MODAL\_DIALOG REND 99, ATTENDU 2 |
| Q58 STD\_FILTER : Commande-point est ignore | oui | S5 : COMMANDE-POINT : MODAL\_DIALOG REND 99, ATTENDU 2 |
| Q59 STD\_FILTER : le point sans Commande vaut Annuler | oui | S5 : DEUX TOUCHES DANS LE CHAMP 4 PUIS RETOUR : MODAL\_DIALOG REND 2, ATTENDU 1 |
| Q60 STD\_FILTER : la touche qui ne vaut pas un bouton actif n'est pas avalee | oui | S5 : LA FIN DE LA SCENE : ITEM 4 : GET\_I\_TEXT REND "v????u", ATTENDU "vu" |
| Q61 STD\_FILTER : le bouton par defaut est toujours l'item 1 | oui | S6 : STOP\_ALERT( 1000 ), STADE 0 : L'ALERTE REND 1, ATTENDU 2 |
| Q62 IS\_DIALOG\_EVENT : seulement pour la fenetre allumee (comme avant) | oui | S4 : IS\_DIALOG\_EVENT : LA DESACTIVATION DU DIALOGUE DE DERRIERE |
| Q63 IS\_DIALOG\_EVENT : un clic hors du dialogue en est un | oui | S4 : IS\_DIALOG\_EVENT : UN CLIC DANS UNE AUTRE FENETRE |
| Q64 DIALOG\_SELECT d'un dialogue nul | oui | S1 : CAS 4 DES DIALOGUES NULS, DES RESSOURCES ABSENTES ET DES ITEMS HORS TABLE : EXCEPTION |
| Q65 DIALOG\_SELECT : le point du clic est ramene au port courant (comme avant) | oui | S4 : CLIC SUR L'ITEM 1 : DIALOG\_SELECT REND HIT FALSE ITEM 0, ATTENDU TRUE 1 |
| Q66 DIALOG\_SELECT : le port courant n'est pas rendu apres un clic | oui | S4 : CLIC SUR L'ITEM 1 : LE PORT COURANT N'EST PAS CELUI QU'ON ATTEND |
| Q67 DIALOG\_SELECT : un clic dans un autre champ ne le rend pas courant | oui | S4 : CLIC SUR L'ITEM 5 : LE CLIC DANS UN CHAMP LAISSE UNE SELECTION |
| Q68 DIALOG\_SELECT : le clic ne pose pas le point d'insertion | oui | S5 : CLIC A GAUCHE DU TEXTE DU CHAMP 4 : LE POINT D'INSERTION EST EN 1 |
| Q69 DIALOG\_SELECT : le controle d'un item inactif est suivi (comme avant) | oui | S4 : CLIC SUR L'ITEM 10 : DIALOG\_SELECT REND HIT TRUE ITEM 10, ATTENDU FALSE 10 |
| Q70 DIALOG\_SELECT : un texte, une icone, un item utilisateur rendent l'item 0 (comme avant) | oui | S4 : CLIC SUR L'ITEM 6 : DIALOG\_SELECT REND HIT TRUE ITEM 0, ATTENDU TRUE 6 |
| Q71 DIALOG\_SELECT : une touche avec Commande est frappee (comme avant) | oui | S4 : UNE TOUCHE AVEC COMMANDE : ITEM 4 : GET\_I\_TEXT REND "abq", ATTENDU "ab" |
| Q72 DIALOG\_SELECT : Tab est frappe dans le champ (comme avant) | oui | S4 : TAB : LE CHAMP 5 : ITEM 4 : GET\_I\_TEXT REND "ab?", ATTENDU "ab" |
| Q73 DIALOG\_SELECT : Tab, un seul champ, ne selectionne rien | oui | S4 : TAB, UN SEUL CHAMP VISIBLE : EDITEUR : LONGUEUR 1 SELECTION 1 1 ACTIF TRUE VUE (70,60)-(250,76), ATTENDU 1 0 1 TRUE |
| Q74 DIALOG\_SELECT : la frappe dans un champ actif n'est pas rendue (comme avant) | oui | S4 : UNE TOUCHE DANS LE CHAMP 5 (ACTIF) : DIALOG\_SELECT REND HIT FALSE ITEM 5, ATTENDU TRUE 5 |
| Q75 DIALOG\_SELECT : la frappe dans un champ inactif est rendue | oui | S4 : UNE TOUCHE DANS LE CHAMP 4 (INACTIF) : DIALOG\_SELECT REND HIT TRUE ITEM 4, ATTENDU FALSE 4 |
| Q76 DIALOG\_SELECT : la touche repetee est ignoree (comme avant) | oui | S4 : UNE TOUCHE REPETEE : DIALOG\_SELECT REND HIT FALSE ITEM 0, ATTENDU TRUE 5 |
| Q77 DIALOG\_SELECT : l'activation d'une autre fenetre ouvre ou ferme le champ (comme avant) | oui | S4 : DESACTIVATION D'UNE AUTRE FENETRE : CHAMP COURANT 5 OUVERT FALSE, ATTENDU 5 TRUE |
| Q78 DIALOG\_SELECT : la desactivation ne ferme pas le champ | oui | S4 : DESACTIVATION DU DIALOGUE : CHAMP COURANT 5 OUVERT TRUE, ATTENDU 5 FALSE |
| Q79 DIALOG\_SELECT : l'activation n'ouvre pas le champ | oui | S1 : NEW\_DIALOG, EVENEMENTS SERVIS : CHAMP COURANT 4 OUVERT FALSE, ATTENDU 4 TRUE |
| Q80 MODAL\_DIALOG d'un dialogue nul | oui | S1 : CAS 3 DES DIALOGUES NULS, DES RESSOURCES ABSENTES ET DES ITEMS HORS TABLE : EXCEPTION |
| Q81 MODAL\_DIALOG : un filtre nul est appele | oui |  |
| Q82 MODAL\_DIALOG : l'item 0 d'un filtre est rendu (comme avant) | oui | S5 : UNE TOUCHE AVALEE PAR LE FILTRE, PUIS RETOUR : MODAL\_DIALOG REND 0, ATTENDU 1 |
| Q83 MODAL\_DIALOG : un clic hors du dialogue ne sonne pas | oui | S5 : CLIC HORS DU DIALOGUE : 0 SON(S), LE DERNIER-1 |
| Q84 MODAL\_DIALOG : EN\_DIALOGUE n'est pas rendu | oui | S5 : RETOUR : EN\_DIALOGUE N'EST PAS REVENU A 0 |
| Q85 DLG\_CUT ne coupe pas | oui | S3 : DLG\_CUT : ITEM 4 : GET\_I\_TEXT REND "Le champ courant", ATTENDU "Le  courant" |
| Q86 DLG\_COPY ne copie pas | oui | S3 : DLG\_COPY : LE PRESSE-PAPIERS A 0 CARACTERES, ATTENDU 5 |
| Q87 DLG\_PASTE ne colle pas | oui | S3 : DLG\_PASTE : ITEM 5 : GET\_I\_TEXT REND "L'autre champ", ATTENDU "champL'autre champ" |
| Q88 DLG\_DELETE n'efface pas | oui | S3 : DLG\_DELETE : ITEM 5 : GET\_I\_TEXT REND "champL'autre champ", ATTENDU "ampL'autre champ" |
| Q89 ALERT d'une ressource absente | oui | S1 : CAS 13 DES DIALOGUES NULS, DES RESSOURCES ABSENTES ET DES ITEMS HORS TABLE : EXCEPTION |
| Q90 ALERT : le stade ne monte pas | oui | S6 : STOP\_ALERT( -1 ) : GET\_ALRT\_STAGE REND 0, ATTENDU 1 |
| Q91 ALERT : le stade depasse 3 | oui | S6 : CAUTION\_ALERT( -1 ), CINQUIEME FOIS : EXCEPTION |
| Q92 ALERT : une autre alerte ne remet pas le stade a 0 | oui | S6 : ALERT( -1 ) : EXCEPTION |
| Q93 ALERT : pas de son | oui | S6 : ALERT( -1 ) : 0 SON(S), LE DERNIER-1, ATTENDU LE SON 1 |
| Q94 ALERT : la boite est montree a tous les stades | oui | S6 : ALERT( -2 ), SANS BOITE, TRACEE : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (115,74), HORS DE |
| Q95 ALERT : BOLD\_ITM est ignore (comme avant) | oui | S6 : STOP\_ALERT( 1000 ), STADE 0, TRACEE : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (21,176), HO |
| Q96 ALERT : la fenetre n'est pas montree | oui | S6 : STOP\_ALERT( 1000 ), STADE 0 : LA FENETRE DE L'ALERTE N'EST PAS VISIBLE |
| Q97 ALERT : le port courant n'est pas rendu | oui | S6 : ALERT( -1 ) : LE PORT COURANT N'EST PAS RENDU |
| Q98 ALERT : l'icone n'est pas dans la fiche | oui | S6 : STOP\_ALERT( -1 ), TRACEE : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (20,10), HORS DES ITEMS |
| Q99 RESET\_ALRT\_STAGE est sans effet | oui | S6 : ALERT( -1 ) APRES RESET\_ALRT\_STAGE : GET\_ALRT\_STAGE REND 3, ATTENDU 0 |
| Q100 GET\_D\_ITEM hors de la table | oui | S1 : CAS 16 DES DIALOGUES NULS, DES RESSOURCES ABSENTES ET DES ITEMS HORS TABLE : EXCEPTION |
| Q101 SET\_D\_ITEM hors de la table | oui | S1 : CAS 19 DES DIALOGUES NULS, DES RESSOURCES ABSENTES ET DES ITEMS HORS TABLE : EXCEPTION |
| Q102 SET\_D\_ITEM : le champ courant qui change de genre reste courant | oui | S3 : SET\_D\_ITEM : LE CHAMP COURANT DEVIENT UN TEXTE FIXE : CHAMP COURANT 4 OUVERT TRUE, ATTENDU 5 TRUE |
| Q103 SET\_D\_ITEM : l'editeur du champ courant ne suit pas | oui | S3 : SET\_D\_ITEM : LE CHAMP COURANT DEVIENT UN TEXTE FIXE : CHAMP COURANT 4 OUVERT TRUE, ATTENDU 5 TRUE |
| Q104 SET\_D\_ITEM : la selection du champ courant est perdue | oui | S3 : SET\_D\_ITEM : LE CHAMP COURANT DEPLACE : EDITEUR : LONGUEUR 16 SELECTION 16 16 ACTIF TRUE VUE (70,92)-(240,108), A |
| Q105 HIDE\_D\_ITEM deux fois decale deux fois | oui | S3 : EXCEPTION DANS LA SCENE |
| Q106 HIDE\_D\_ITEM : le controle n'est pas cache (comme avant) | oui | S3 : HIDE\_D\_ITEM( 1 ) : ITEM 1 : LE CONTROLE EST FALSE (VISIBLE) |
| Q107 HIDE\_D\_ITEM : le champ cache reste courant (comme avant) | oui | S3 : HIDE\_D\_ITEM( 4 ) : CHAMP COURANT 4 OUVERT TRUE, ATTENDU 5 TRUE |
| Q108 HIDE\_D\_ITEM : la place n'est pas effacee | oui | S3 : HIDE\_D\_ITEM( 3 ) : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (74,14), DANS L'ITEM 3, TRUE A |
| Q109 HIDE\_D\_ITEM : le cadre du champ reste | oui | S3 : HIDE\_D\_ITEM( 4 ) : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (67,57), HORS DES ITEMS, TRUE  |
| Q110 HIDE\_D\_ITEM : le port courant n'est pas rendu | oui | S3 : HIDE\_D\_ITEM( 1 ) : LE PORT COURANT N'EST PAS CELUI QU'ON ATTEND |
| Q111 SHOW\_D\_ITEM : la place est validee (comme avant) | oui | S3 : SHOW\_D\_ITEM( 3 ) : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (74,14), DANS L'ITEM 3, FALSE  |
| Q112 SHOW\_D\_ITEM : le controle n'est pas remontre | oui | S3 : SHOW\_D\_ITEM( 1 ) : ITEM 1 : LE CONTROLE EST TRUE (VISIBLE) |
| Q113 SHOW\_D\_ITEM : un champ montre ne devient pas courant | oui | S3 : LES DEUX CHAMPS MONTRES : CHAMP COURANT 0 OUVERT FALSE, ATTENDU 4 TRUE |
| Q114 SHOW\_D\_ITEM : un champ montre s'ouvre dans une fenetre inactive | oui | S4 : UN CHAMP MONTRE, LA FENETRE INACTIVE : CHAMP COURANT 5 OUVERT TRUE, ATTENDU 5 FALSE |
| Q115 GET\_I\_TEXT d'un texte de plus de 255 caracteres | oui | S3 : EXCEPTION DANS LA SCENE |
| Q116 SET\_I\_TEXT d'une poignee nulle | oui | S1 : CAS 15 DES DIALOGUES NULS, DES RESSOURCES ABSENTES ET DES ITEMS HORS TABLE : EXCEPTION |
| Q117 SET\_I\_TEXT : l'item n'est pas retrace (comme avant) | oui | S3 : SET\_I\_TEXT D'UN TEXTE FIXE, TRACE AUSSITOT : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (71, |
| Q118 SET\_I\_TEXT : l'editeur du champ courant garde ses longueurs (comme avant) | oui | S3 : SET\_I\_TEXT DU CHAMP COURANT : EDITEUR : LONGUEUR 10 SELECTION 0 10 ACTIF TRUE VUE (70,60)-(250,76), ATTENDU 16 16 |
| Q119 SET\_I\_TEXT : le port courant n'est pas rendu | oui | S3 : SET\_I\_TEXT D'UN TEXTE FIXE, TRACE AUSSITOT : LE PORT COURANT N'EST PAS CELUI QU'ON ATTEND |
| Q120 SET\_I\_TEXT : la decoupe du port n'est pas rendue | oui | S3 : SET\_I\_TEXT D'UN TEXTE FIXE, TRACE AUSSITOT : L'ECRAN N'EST PAS L'IMAGE DU MODELE (PREMIER PIXEL DIFFERENT EN (70, |
| Q121 SEL\_I\_TEXT d'un item qui n'est pas un champ (comme avant) | oui | S3 : SEL\_I\_TEXT D'UN TEXTE FIXE : CHAMP COURANT 3 OUVERT TRUE, ATTENDU 4 TRUE |
| Q122 SEL\_I\_TEXT d'un champ cache | oui | S3 : SEL\_I\_TEXT D'UN CHAMP CACHE : CHAMP COURANT 5 OUVERT TRUE, ATTENDU 4 TRUE |
| Q123 SEL\_I\_TEXT hors de la table | oui | S3 : EXCEPTION DANS LA SCENE |
| Q124 SEL\_I\_TEXT n'ouvre pas le champ | oui | S1 : TOUR 1 : DIALOG\_SELECT REND HIT FALSE ITEM 0, ATTENDU TRUE 5 |
| Q125 SEL\_I\_TEXT ne pose pas la selection | oui | S3 : SEL\_I\_TEXT( 5, 2, 6 ) : EDITEUR : LONGUEUR 13 SELECTION 13 13 ACTIF TRUE VUE (70,90)-(250,106), ATTENDU 13 2 6 TR |

**125 mutations sur 125 sont vues.** Q1 et Q81 n'ont pas de premier échec à montrer : le banc s'arrête net (un saut à l'adresse nulle), ce que le script compte comme un échec.

Les 125 mutations ont d'abord été jouées sur le banc avant ses derniers compléments, et quatre n'étaient pas vues : Q4 et Q5 (aucun dialogue du banc ne sortait de la liste de chaînes) ; Q40 et Q49 (la photo de l'écran était blanchie hors de la découpe essayée : ce qui en débordait ne se voyait pas). Le banc a été complété — des numéros de chaîne au bord et hors de la liste, une liste absente ; la photo n'est plus blanchie que hors de la fenêtre — puis ces quatre mutations et les quatorze des alertes (devenues la scène 6) ont été rejouées : le tableau donne ce second passage. Les 107 autres n'ont pas été rejouées sur le banc final, qui ne fait que vérifier davantage.

Trois mutations prévues n'ont pas été gardées, parce que le banc ne peut pas les voir : `ERROR_SOUND( NULL_ADDRESS )` qui rendrait le son standard (le banc n'entend pas les bips) ; un item caché qui serait tracé (à 16384 points de la fenêtre, il ne se voit pas) ; `HIDE_D_ITEM` sans `INVAL_RECT` (la place est effacée, et aucun item du banc n'en recouvre un autre). Et le défaut 2 du lot 6p (les renommages à travers une allocation) ne se remet pas par une mutation simple : c'est le relevé du lot 6p qui le montre (scène 7).

## 6q.7 La régression

Les 46 scénarios de `scripts/essai_x11.sh` (le scénario `dialogues` est le 46ᵉ), puis les six persistances et le banc du catalogue, sur le lot 6q : **aucun défaut**. 43 scénarios finissent système vivant, comme prévu ; `arret`, `barres` et `refus` finissent sur le code 0, volumes et fichiers de ressources cohérents ; les six persistances rendent un volume cohérent ; le catalogue : 0 échec. Les consoles n'ont pas d'autre exception que celle que deux scénarios provoquent exprès dans Bonjour (elle est aussi dans celles du lot 6p).

Les mêmes scénarios ont été joués sur le lot 6p (la base avec le banc et le scénario), et les captures comparées une à une : **386 captures, 74 différentes**. Je les ai toutes classées, en regardant les images quand l'étendue de l'écart ne suffisait pas :

| Captures | Écart | |
|---|---|---|
| 12 | Le contour épais du bouton OK des alertes (« nom déjà pris », « à propos », le volume occupé, l'application introuvable…) : `menus` 3, `renommer` 1, `application` 2, `multiprogramme` 1, `accessoires` 2, `occupe` 2, `lancements` 1 | **voulu** (décision 3) |
| 5 | Le scénario `dialogues` : Échap ferme la confirmation, Commande-A n'écrit rien, Tab resélectionne le champ, le volume prend le nom tapé | **voulu** (décision 2) |
| 14 | Bonjour écrit « Ma zone : 250 Ko libres » au lieu de 251 : `fichiers` 7, `refus` 4, `liste`, `occupe`, `controles` 1 chacun | **conséquence** : l'état des dialogues du programme, un bloc d'un kilo-octet dans sa zone, créé au premier dialogue (voir 6q.8, point 8) |
| 28 | L'heure de l'accessoire Horloge : `barres` 10, `accessoires` 10, `multiprogramme` 8 | l'heure des deux passages |
| 15 | Les dates et heures des fenêtres d'informations, et la taille du fichier de Bonjour (35 octets de plus : il est recompilé avec la nouvelle interface) : `liasse` 6, `infos` 3, `application` 2, `lancements` 2, `commandes` 1 ; le trait d'insertion d'une capture de `clignotement` | l'heure, et la recompilation |

Aucune autre capture ne diffère : les dialogues du Bureau (la confirmation d'« Initialiser », le nom d'un volume, « Remplacer », la question d'arrêt), ceux de Standard File dans Bonjour (ouvrir, enregistrer, l'alerte « ce fichier existe déjà » par-dessus le dialogue d'enregistrement, dont l'invite reste la bonne) sont à l'identique, hors le contour des alertes.

Sur le lot 6p, un scénario (`deux_volumes`) s'était arrêté au premier passage sur une erreur de l'écran virtuel ; rejoué seul, il passe, et ses onze captures sont identiques à celles du lot 6q.

Le patch a été appliqué sur un arbre de travail neuf de `48c8ae9` : il s'applique, donne le même arbre que le lot, le système s'y construit sans erreur et le banc y passe (deux graines, les huit scènes).

## 6q.8 Points à valider

Tes quatre décisions sont appliquées telles quelles. Ce qui suit, je l'ai choisi en écrivant ; dis-moi ce que tu veux autrement.

1. **`MODAL_DIALOG` rend un `ITEM_ID`** au lieu d'un `ITEM_NUM`, pour pouvoir rendre 0 quand le dialogue est nul. C'est le seul profil changé.
2. **Rien ne lève plus d'exception** pour un dialogue nul, un item hors de la table, une ressource absente : la routine ne fait rien, `GET_NEW_DIALOG` rend `NO_DIALOG`, les alertes rendent 0. On pourrait préférer une exception nommée ; j'ai suivi la règle des lots 6n à 6p.
3. **`DISPOSE_DIALOG` remet sa variable à `NO_DIALOG`** (comme `DISPOSE_WINDOW`, `DISPOSE_CONTROL`, `DISPOSE_MENU`).
4. **Un filtre qui rend `GOT` avec l'item 0 a traité l'événement, et le dialogue continue.** Inside Macintosh rendrait l'item tel quel ; 0 n'est pas un item, et c'est ce qui permet au filtre standard d'avaler une touche.
5. **Une touche que le filtre standard ne peut pas honorer est avalée** : Retour quand OK est grisé, Échap quand l'item 2 n'est pas un bouton actif. Elle n'est pas écrite dans le champ de saisie.
6. **Une touche tapée avec Commande n'est pas écrite dans le champ** (elle l'était). Elle ne fait rien : couper, copier, coller au clavier dans un dialogue modal restent à faire, si tu les veux.
7. **Le contrôle d'un item inactif n'est pas suivi** : un bouton dont l'item est `ENABLED => FALSE` ne s'enfonce plus (il s'enfonçait sans rien rendre).
8. **L'état des dialogues est celui du programme** (les textes de `PARAM_TEXT`, le stade des alertes, la procédure de son, la police), dans un bloc de sa zone ; d'où **un champ de plus dans `PROG_TASK_GLOBS`** et une ligne dans cinq agrégats : le noyau, le chargeur, le Bureau, le banc du chargeur, et l'IDE, qui est gelé. Ce bloc pèse un kilo-octet (les quatre textes de 255 caractères) dans la zone de chaque programme qui ouvre un dialogue : Bonjour affiche 250 Ko libres au lieu de 251. On peut le réduire à quelques octets en ne gardant que des poignées de texte, si tu préfères.
9. **`ERROR_SOUND( NULL_ADDRESS )` : le silence**, comme sur le Macintosh. Sans appel d'`ERROR_SOUND`, le son standard (les bips) reste.
10. **Deux champs de plus dans `DIALOG_RECORD`** (`ICONE`, `CONTOUR`), visibles dans la spécification comme les autres. Le Bureau, `DISK_INIT` et Standard File tracent encore eux-mêmes une icône après `DRAW_DIALOG` dans le dialogue −2 : elle n'est pas retracée après une mise à jour. Il suffirait qu'ils posent `ICONE` ; je ne l'ai pas fait, ce n'est pas le module.
11. **Les textes fixes sont tracés par `TEXT_BOX`**, qui crée et rend un éditeur à chaque texte. L'éditeur du dialogue n'existe que s'il y a un champ de saisie : un programme qui lit `TEXT_H` d'un dialogue sans champ trouve une poignée nulle (aucun ne le fait).
12. **Le contour** : trois points d'épaisseur, à quatre points du bouton, coins de rayon 16. Dans l'alerte −1, il tient dans la fenêtre.
13. **Le champ courant qui disparaît** (`HIDE_D_ITEM`, ou `SET_D_ITEM` qui en fait autre chose) : le champ de saisie visible suivant devient courant, tout sélectionné ; s'il n'y en a pas, plus de champ courant. Un champ montré par `SHOW_D_ITEM` devient courant s'il n'y en a pas, ouvert si la fenêtre est active.
14. **`SET_I_TEXT` retrace l'item tout de suite** (Inside Macintosh) ; pour le champ courant, le point d'insertion va à la fin. `SET_D_ITEM` ne trace rien.
15. **Tab avec un seul champ** : tout le champ est resélectionné.
16. **Standard File écrit son invite dans l'item** au lieu de la donner par `PARAM_TEXT`. C'est la conséquence de ta décision 1 : un dialogue resté ouvert sous une alerte prendrait le texte de l'alerte. Le guide des applications le dit.
17. **`IS_DIALOG_EVENT`** : vrai pour la mise à jour et l'activation d'une fenêtre de dialogue, qu'elle soit devant ou non ; pour un clic dans le contenu du dialogue de devant ; pour le reste quand la fenêtre de devant est un dialogue. Personne ne l'appelle.
18. **Ce qui reste comme c'était** : un item utilisateur d'un modèle prend pour poignée la ressource `CDEF` de son numéro ; une image n'est pas tracée ; `COULD_ALERT` et `FREE_ALERT` font maintenant ce que font `COULD_DIALOG` et `FREE_DIALOG`.

## Outils

`outils_claude_6r.tar.gz` contient `/home/claude/tools` : le banc et le corps écrits à plat (`di6q/b1.adb` à `b3.adb`, `c0.adb` à `c2.adb`, `spec_dialogs.txt`), l'outil qui les indente (`di6q/indente.py`), `pose6q.sh` et `fix6q.py` qui les posent, `rejoue6q.sh`, `avant6q.sh`, `apres6q.sh`, `mutations6q.py`, `voisins6q.sh`, `regression_base6q.sh`, `compare6q.sh`, `enchaine6q.sh`, `planche6q.sh`, `doc6q.sh` et les modèles de ces textes, les relevés (`docs6q/`), et `LISEZMOI.md`.
