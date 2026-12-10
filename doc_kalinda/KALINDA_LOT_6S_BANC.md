# KALINDA — Lot 6s : le banc, les mutations, l'avant et l'après, la régression, les points à valider

Suite de `KALINDA_LOT_6S.md`.

## 6s.5 Le banc

`scripts/essai_pilotes.sh [NB_GRAINES] [OPERATIONS] [PREMIERE] [SCENE]` (par défaut 10, 300, 1, 0 pour toutes les scènes ; −N : toutes sauf la scène N) construit le banc (`src/essais/essai_pilotes.adb`, le corps dans `banc_pilotes.adb`) et le lance une fois par graine sous Xvfb (`:69`, ou `KALINDA_ECRAN`), sur une copie neuve de `FA.xz`. La sortie est dans `/tmp/essai_pilotes.txt` (ou `KALINDA_SORTIE`). Dix graines prennent une minute et demie.

Le banc tient la place du Bureau : il ouvre les trois pilotes de la « ROM » comme lui, puis **pose vingt pilotes d'essai** dans un fichier de ressources (`'DRVR'` 100 à 119), dont les six routines sont celles du banc. Elles comptent leurs appels, notent leurs arguments, et la routine d'ouverture crée le nombre de périphériques que le banc lui demande. Quatre sortes de pilotes sortent de l'ordinaire :

| Pilotes | Particularité |
|---|---|
| 5, 10, 15, 20 | sans routine de contrôle, de lecture ni d'écriture (adresses nulles) |
| 7 | sa routine d'ouverture lève une exception, après avoir créé ses périphériques |
| 9 | sa routine d'ouverture ne pose pas `OPEN` : le pilote reste fermé |
| 11 | sans routine d'ouverture |

Le banc tient **un modèle** de chaque pilote d'essai : ouvert ou non, son numéro, ses indicateurs, ses périphériques dans l'ordre de création, leurs noms et leurs données. Après chaque opération, `CONTROLE` compare le système au modèle :
- la liste des pilotes (`FIRST_DRIVER`, `NEXT_DRIVER`) : le bon nombre, chaque pilote du modèle et de la « ROM » une fois, aucun en double ;
- pour chaque pilote ouvert : ses indicateurs, la liste de ses périphériques (`FIRST_PERIPHERAL`, `NEXT_PERIPHERAL`, le dernier créé en tête), le nom et les données de chacun ;
- aucun numéro de périphérique donné deux fois, ceux de la « ROM » compris ;
- aucune routine de pilote appelée pour un pilote ou un périphérique qui n'est pas en service.

Chaque appel est protégé : une exception est un échec, pas un arrêt. Le banc garde le numéro d'un pilote et d'un périphérique **rendus**, et s'en sert tant qu'ils n'ont pas été redonnés.

Les six scènes :

1. **Ouvrir, fermer, rouvrir.** Un pilote ouvert deux fois (le même, sans nouvelle ouverture) ; la fermeture du pilote du milieu de la liste, du dernier, du premier ; quarante tours d'ouvertures et de fermetures croisées (les fiches doivent toutes revenir).
2. **Les refus.** Une ressource absente, vingt fois ; un pilote et un périphérique nuls, puis rendus, donnés à quinze routines (`NEUTRES`) ; vingt pilotes pour seize fiches (treize s'ouvrent, les trois autres fiches étant à la « ROM ») ; les trente-deux périphériques (vingt-huit pour le banc), la table pleine, puis vidée et remplie six fois.
3. **Routine absente, pilote fermé, ouverture qui échoue, lecture et écriture.** Sur un pilote complet : contrôle (les arguments passés), état, lecture et écriture d'un bloc de 64 octets (la position, la taille, le contenu), lecture d'un bloc de 5 octets ; douze ouvertures qui lèvent une exception, après quoi les fiches de périphérique doivent toutes être libres ; le périphérique d'un pilote fermé ; le pilote sans routine d'ouverture et celui qui reste fermé (rien n'est appelé, `INPUT` et `OUTPUT` lèvent `DEVICE_ERROR`) ; enfin le pilote sans routines, en dernier parce que le système d'avant le lot s'y arrête.
4. **Les noms, les données, les indicateurs.** Des noms de 0, 1, 31, 32 et 44 caractères, une tranche de chaîne, relus dans des tampons de 0, 12, 24 et 36 caractères qui ne commencent pas à 1 (la longueur rendue, le contenu, rien d'écrit au-delà) ; `SET_SPECIFICS` ; `SET_FLAGS` avec tout faux puis tout vrai (`CHARGE` reste vrai, le pilote reste en service) ; les données d'un périphérique neuf.
5. **Au hasard contre le modèle** : 300 opérations tirées parmi l'ouverture, la fermeture, `NEW_PERIPHERAL`, un nom, des données, des indicateurs, les cinq appels par un périphérique vivant, les mêmes par un périphérique rendu, et `NEUTRES` sur les numéros rendus.
6. **Les pilotes de la « ROM ».** Les trois pilotes ouverts, leurs quatre périphériques trouvés par le parcours, le nom du premier lecteur ; les propriétés `CAN` de chaque ressource `'DRVR'` comparées aux adresses de ses routines ; un pilote déjà ouvert rendu tel quel ; `OPEN_ALL_DRIVERS` rappelée (elle n'ouvre que ce qui ne l'est pas, jusqu'à remplir la table) ; `STATUS_DRIVER` de la souris ; **le pilote du clavier fermé puis rouvert** ; enfin `CONTROL_DRIVER` de la souris et `INPUT` du clavier, qui n'ont pas ces routines.

### Avant et après

Le relevé du lot 6r est fait scène par scène, graine 1, 300 opérations, 60 secondes au plus par scène.

| | Scène | Lot 6r | Les sortes d'échec |
|---|---|---|---|
| 1 | Ouvrir, fermer, rouvrir | **ne finit pas** (40 échecs avant, les 40 premiers seuls sont écrits) | LE PILOTE N A N PERIPHERIQUES, ATTENDU N<br>N PILOTES DANS LA LISTE, ATTENDU N<br>UN PILOTE EST PLUSIEURS FOIS DANS LA LISTE (ELLE BOUCLE PEUT-ETRE)<br>UN PILOTE DE LA ROM N'EST PLUS DANS LA LISTE<br>LE PILOTE N EST N FOIS DANS LA LISTE<br>LES INDICATEURS DU PILOTE N NE SONT PAS CEUX ATTENDUS<br>CLOSE\_DRIVER(N) LEVE UNE EXCEPTION<br>CLOSE\_DRIVER(N) NE REMET PAS LA VARIABLE A NO\_DRIVER<br>CLOSE\_DRIVER(N) N'APPELLE PAS LA ROUTINE DE FERMETURE UNE FOIS |
| 2 | Les refus | **55 échecs** | OPEN\_DRIVER D'UNE RESSOURCE ABSENTE LEVE UNE EXCEPTION<br>NEXT\_DRIVER LEVE UNE EXCEPTION<br>GET\_FLAGS LEVE UNE EXCEPTION<br>SET\_FLAGS LEVE UNE EXCEPTION<br>NEW\_PERIPHERAL LEVE UNE EXCEPTION<br>CLOSE\_DRIVER LEVE UNE EXCEPTION<br>NEXT\_PERIPHERAL LEVE UNE EXCEPTION<br>SET\_NAME LEVE UNE EXCEPTION<br>GET\_NAME LEVE UNE EXCEPTION |
| 3 | Routine absente, pilote fermé, lecture et écriture | **ne finit pas** (25 échecs avant) | LE PILOTE N A N PERIPHERIQUES, ATTENDU N<br>OPEN\_DRIVER(N) LEVE UNE EXCEPTION<br>N PILOTES DANS LA LISTE, ATTENDU N<br>OPEN\_DRIVER(N) REND UN PILOTE ALORS QUE L'OUVERTURE A ECHOUE<br>OPEN\_DRIVER(N) N'APPELLE PAS LA ROUTINE D'OUVERTURE UNE FOIS<br>OPEN\_DRIVER(N) NE REND PAS DE PILOTE<br>APRES DOUZE OUVERTURES EN ECHEC, N PERIPHERIQUES LIBRES, ATTENDU N<br>INPUT REND UN BLOC SANS LECTURE POSSIBLE (DEVICE\_ERROR ATTENDUE)<br>OUTPUT REVIENT SANS ECRITURE POSSIBLE (DEVICE\_ERROR ATTENDUE) |
| 4 | Les noms, les données, les indicateurs | **40 échecs** | LE PILOTE N A N PERIPHERIQUES, ATTENDU N<br>LES INDICATEURS DU PILOTE N NE SONT PAS CEUX ATTENDUS |
| 5 | Au hasard contre le modèle | **ne finit pas** (31 échecs avant) | LE PILOTE N A N PERIPHERIQUES, ATTENDU N<br>OUTPUT REVIENT SANS ECRITURE POSSIBLE (DEVICE\_ERROR ATTENDUE)<br>N PILOTES DANS LA LISTE, ATTENDU N<br>UN PILOTE EST PLUSIEURS FOIS DANS LA LISTE (ELLE BOUCLE PEUT-ETRE)<br>UN PILOTE DE LA ROM N'EST PLUS DANS LA LISTE<br>LE PILOTE N EST N FOIS DANS LA LISTE |
| 6 | Les pilotes de la « ROM » | **ne finit pas** (4 échecs avant) | LE PARCOURS DES PERIPHERIQUES DE LA ROM EN TROUVE N, ATTENDU LES N<br>LES PROPRIETES DU PILOTE N NE DISENT PAS SES ROUTINES |

Les échecs les plus nombreux viennent de `FIRST_PERIPHERAL` (« le pilote N a 0 périphériques »), qui noie les autres ; la dernière colonne donne une fois chaque sorte d'échec. Les scènes 1 et 5 ne finissent pas parce que la liste des pilotes devient circulaire après la fermeture d'un pilote du milieu, et que `OPEN_DRIVER` la parcourt sans fin ; les scènes 3 et 6 parce qu'une routine absente est appelée à l'adresse nulle.

Depuis le lot 6s : **0 échec sur 10 graines de 300 opérations**.

### Les bancs voisins

Sur le lot (`tools/voisins6s.sh`), tous sans échec :

| Banc | Joué | Pourquoi |
|---|---|---|
| `essai_fichiers.sh` | 6 graines de 600 opérations | `FILES` lit et écrit par `INPUT` et `OUTPUT`, éjecte par `CONTROL_DRIVER` |
| `essai_ressources.sh` | 6 graines de 600 opérations | les pilotes sont des ressources de la « ROM » |
| `essai_evenements.sh` | 2 graines de 2000 opérations | `STATUS_DRIVER` de la souris et du clavier |
| `essai_outils.sh` | 2 graines de 300 opérations | le banc du lot 6r |
| `essai_dialogues.sh` | 1 graine, sans la scène 5 | la table de `DIALOGS` a une entrée de plus |
| `essai_chargeur.sh` | les 20 scènes | il ouvre les pilotes comme le Bureau |
| `essai_catalogue.sh` | 64 puis 11 contrôles | deux sessions sur un même volume |

## 6s.6 Les mutations

`tools/mutations6s.py` remet un défaut à la fois dans une copie du dépôt et joue le banc ; une mutation est **vue** si le banc échoue (un arrêt du banc, « pas de bilan », compte : c'est un appel à l'adresse nulle). Chacune est jouée contre la scène qui doit la voir, une graine de 150 opérations. Les mutations D sont dans `kalinda-devices-impl.adb`, les A dans le corps de saut (`INPUT`, `OUTPUT`), les X dans les ressources de la « ROM ».

| Mutation | Vue | Premier échec |
|---|---|---|
| D1 EN\_SERVICE (pilote) ne regarde pas CHARGE | oui | PILOTE ET PERIPHERIQUE RENDUS : NEXT\_DRIVER REND UN PILOTE |
| D2 EN\_SERVICE (peripherique) ne regarde pas le pilote | oui | PILOTE ET PERIPHERIQUE RENDUS : NEXT\_PERIPHERAL REND UN PERIPHERIQUE |
| D3 PILOTE\_OUVERT ne regarde pas OPEN | oui | PILOTE RESTE FERME : CONTROL\_DRIVER APPELLE UN PILOTE FERME |
| D4 RETIRE : le pilote de tete reste dans la liste | oui | CLOSE\_DRIVER(2) : 1 PILOTES DANS LA LISTE, ATTENDU 5 |
| D5 RETIRE : un pilote du milieu reste dans la liste | oui | CLOSE\_DRIVER(2) : 2 PILOTES DANS LA LISTE, ATTENDU 5 |
| D6 RETIRE : les peripheriques ne sont pas rendus | oui | OPEN\_DRIVER(1) : 11 PERIPHERIQUES CREES, ATTENDU 20 |
| D7 RETIRE : les fiches des peripheriques ne sont pas remises a neuf | oui | PILOTE ET PERIPHERIQUE RENDUS : NEXT\_PERIPHERAL REND UN PERIPHERIQUE |
| D8 RETIRE : la fiche du pilote n'est pas rendue | oui | OPEN\_DRIVER(3) NE REND PAS DE PILOTE |
| D9 RETIRE : la fiche du pilote n'est pas remise a neuf | oui | PILOTE ET PERIPHERIQUE RENDUS : NEXT\_DRIVER REND UN PILOTE |
| D10 RETIRE : la liste libre comme avant le lot (le chainage d'un pilote du milieu est garde) | oui | OPEN\_DRIVER(2) : 40 PILOTES DANS LA LISTE, ATTENDU 7 |
| D11 NEXT\_DRIVER sans controle | oui | PILOTE ET PERIPHERIQUE NULS : NEXT\_DRIVER LEVE UNE EXCEPTION |
| D12 OPEN\_DRIVER ne reconnait pas un pilote deja ouvert | oui | OPEN\_DRIVER(1) D'UN PILOTE DEJA OUVERT NE REND PAS LE MEME PILOTE |
| D13 OPEN\_DRIVER ne voit pas la table pleine | oui | OPEN\_DRIVER(15) LEVE UNE EXCEPTION |
| D14 OPEN\_DRIVER ne voit pas la ressource absente | oui | OPEN\_DRIVER D'UNE RESSOURCE ABSENTE LEVE UNE EXCEPTION |
| D15 OPEN\_DRIVER pose lui-meme OPEN | oui | OPEN\_DRIVER(11) : LES INDICATEURS DU PILOTE 11 NE SONT PAS CEUX ATTENDUS |
| D16 OPEN\_DRIVER appelle une routine d'ouverture absente | oui | PAS DE BILAN (ARRET, BOUCLE SANS FIN OU EXCEPTION NON RATTRAPEE) |
| D17 OPEN\_DRIVER garde un pilote dont l'ouverture a leve une exception | oui | OPEN\_DRIVER(7) REND UN PILOTE ALORS QUE L'OUVERTURE A ECHOUE |
| D18 OPEN\_DRIVER rend NO\_DRIVER sans retirer le pilote | oui | OPEN\_DRIVER(7) : 5 PILOTES DANS LA LISTE, ATTENDU 4 |
| D19 OPEN\_DRIVER met le nouveau pilote hors de la liste | oui | OPEN\_DRIVER(1) : 0 PILOTES DANS LA LISTE, ATTENDU 1 |
| D20 CLOSE\_DRIVER ne remet pas la variable a NO\_DRIVER | oui | CLOSE\_DRIVER(2) NE REMET PAS LA VARIABLE A NO\_DRIVER |
| D21 CLOSE\_DRIVER appelle la fermeture d'un pilote ferme | oui | CLOSE\_DRIVER(9) APPELLE LA ROUTINE DE FERMETURE D'UN PILOTE QUI N'EST PAS OUVERT |
| D22 CLOSE\_DRIVER n'appelle pas la routine de fermeture | oui | CLOSE\_DRIVER(2) N'APPELLE PAS LA ROUTINE DE FERMETURE UNE FOIS |
| D23 CLOSE\_DRIVER ne retire pas le pilote | oui | CLOSE\_DRIVER(2) : 6 PILOTES DANS LA LISTE, ATTENDU 5 |
| D24 CONTROL\_DRIVER appelle une routine absente | oui | PAS DE BILAN (ARRET, BOUCLE SANS FIN OU EXCEPTION NON RATTRAPEE) |
| D25 CONTROL\_DRIVER change la commande | oui | PILOTE COMPLET : CONTROL\_DRIVER NE PASSE PAS SES ARGUMENTS |
| D26 STATUS\_DRIVER ne fait rien | oui | PILOTE COMPLET : STATUS\_DRIVER NE REND PAS L'ETAT DU PILOTE |
| D27 GET\_FLAGS sans controle | oui | PILOTE ET PERIPHERIQUE NULS : GET\_FLAGS LEVE UNE EXCEPTION |
| D28 SET\_FLAGS laisse effacer CHARGE | oui | SET\_FLAGS(1) : 2 PILOTES DANS LA LISTE, ATTENDU 5 |
| D29 SET\_FLAGS sans controle | oui | PILOTE ET PERIPHERIQUE NULS : SET\_FLAGS LEVE UNE EXCEPTION |
| D30 NEW\_PERIPHERAL ne voit pas la table pleine | oui | OPEN\_DRIVER(2) NE REND PAS DE PILOTE |
| D31 NEW\_PERIPHERAL ne voit pas le pilote nul | oui | PILOTE ET PERIPHERIQUE NULS : NEW\_PERIPHERAL LEVE UNE EXCEPTION |
| D32 NEW\_PERIPHERAL ne remet pas la fiche a neuf (RETIRE l'a deja fait) | **non** |  |
| D33 NEW\_PERIPHERAL ne chaine pas le peripherique au pilote | oui | OPEN\_DRIVER(1) : LE PILOTE 1 A 0 PERIPHERIQUES, ATTENDU 2 |
| D34 NEW\_PERIPHERAL ne garde pas les precedents | oui | OPEN\_DRIVER(1) : LE PILOTE 1 A 1 PERIPHERIQUES, ATTENDU 2 |
| D35 FIRST\_PERIPHERAL rend toujours NO\_PERIPHERAL (comme avant) | oui | OPEN\_DRIVER(1) : LE PILOTE 1 A 0 PERIPHERIQUES, ATTENDU 2 |
| D36 FIRST\_PERIPHERAL sans controle | oui | PILOTE ET PERIPHERIQUE NULS : FIRST\_PERIPHERAL LEVE UNE EXCEPTION |
| D37 NEXT\_PERIPHERAL sans controle | oui | PILOTE ET PERIPHERIQUE NULS : NEXT\_PERIPHERAL LEVE UNE EXCEPTION |
| D38 SET\_NAME ne coupe pas a 31 caracteres | oui | SET\_NAME(2,1) LEVE UNE EXCEPTION |
| D39 SET\_NAME range une longueur fausse | oui | SET\_NAME(2,1) : GET\_NAME DANS 12 CARACTERES REND LA LONGUEUR 0 |
| D40 SET\_NAME sans controle | oui | PILOTE ET PERIPHERIQUE NULS : SET\_NAME LEVE UNE EXCEPTION |
| D41 GET\_NAME ne borne pas a la taille du tampon | oui | SET\_NAME(1,2) LEVE UNE EXCEPTION |
| D42 GET\_NAME sans controle | oui | PILOTE ET PERIPHERIQUE NULS : GET\_NAME LEVE UNE EXCEPTION |
| D43 GET\_NAME rend la longueur du nom, pas celle rendue | oui | SET\_NAME(1,2) : GET\_NAME DANS 0 CARACTERES REND LA LONGUEUR 1 |
| D44 GET\_SPECIFICS sans controle | oui | PILOTE ET PERIPHERIQUE NULS : GET\_SPECIFICS LEVE UNE EXCEPTION |
| D45 SET\_SPECIFICS sans controle | oui | PILOTE ET PERIPHERIQUE NULS : SET\_SPECIFICS LEVE UNE EXCEPTION |
| D46 SET\_SPECIFICS ne range rien | oui | SET\_SPECIFICS(1,2) : LES DONNEES DU PERIPHERIQUE 2 DU PILOTE 1 ONT CHANGE |
| D47 GET\_DRVR\_CODE rend le code d'un pilote ferme | oui | PILOTE RESTE FERME : INPUT REND UN BLOC SANS LECTURE POSSIBLE (DEVICE\_ERROR ATTENDUE) |
| D48 OPEN\_ALL\_DRIVERS n'ouvre que la premiere ressource | oui | OPEN\_ALL\_DRIVERS LAISSE 4 PILOTES OUVERTS, ATTENDU LES 16 DE LA TABLE |
| D49 une fiche de peripherique de moins | oui | OPEN\_DRIVER(2) : 7 PERIPHERIQUES CREES, ATTENDU 8 |
| D50 une fiche de pilote de moins | oui | OPEN\_DRIVER(14) NE REND PAS DE PILOTE |
| A1 INPUT appelle une routine de lecture absente | oui | PAS DE BILAN (ARRET, BOUCLE SANS FIN OU EXCEPTION NON RATTRAPEE) |
| A2 INPUT ne voit pas le peripherique sans pilote ouvert | oui | PILOTE ET PERIPHERIQUE NULS : EXCEPTION (ROUTINE 2) |
| A3 INPUT passe une autre position | oui | : ECHEC LES PILOTES D'ESSAI N'ONT PAS PU ETRE POSES |
| A4 OUTPUT passe la taille en bits | oui | PILOTE COMPLET : OUTPUT NE PASSE PAS LE BLOC, LA POSITION ET LA TAILLE |
| A5 OUTPUT appelle une routine d'ecriture absente | oui | PAS DE BILAN (ARRET, BOUCLE SANS FIN OU EXCEPTION NON RATTRAPEE) |
| A6 OUTPUT ne voit pas le peripherique sans pilote ouvert | oui | PILOTE ET PERIPHERIQUE NULS : EXCEPTION (ROUTINE 3) |
| X1 la ROM dit que le pilote de disquette ne lit pas | oui | LES PROPRIETES DU PILOTE 2 NE DISENT PAS SES ROUTINES |
| X2 la ROM dit que la souris se controle | oui | LES PROPRIETES DU PILOTE 0 NE DISENT PAS SES ROUTINES |

**57 mutations sur 58 sont vues.**

**D32 est équivalente** : `NEW_PERIPHERAL` remet à neuf une fiche que `RETIRE` a déjà remise à neuf en la rendant, et l'élaboration aussi. La double précaution est gardée : chacune des deux vaut sans l'autre (D7 retire la première et elle est vue).

Quatre mutations arrêtent le banc au lieu de donner un échec (D16, D24, A1, A5) : ce sont les appels à l'adresse nulle que le lot retire, et le script le dit (« pas de bilan »).

D10 remet le défaut le plus grave d'avant le lot (le chaînage d'un pilote du milieu gardé dans la liste libre) : la scène 1 le voit dès la deuxième ouverture qui suit.

## 6s.7 La régression

`tools/enchaine6s.sh` joue les 46 scénarios sur la base (`/tmp/base6s`, le lot 6r et le banc), puis `tout.sh` sur le lot (les 46 scénarios, les six persistances, le catalogue), puis compare les captures une à une.

- **Les 46 scénarios passent** : 43 restent vivants, `arret`, `barres` et `refus` finissent sur le code 0 avec un volume et des fichiers de ressources cohérents. Les consoles n'ont aucune exception du Bureau ; les deux `CONSTRAINT_ERROR_RAISED` sont celles que Bonjour déclenche exprès (`application`, `multiprogramme`).
- **Les six persistances** laissent un volume cohérent ; **le catalogue** : 64 puis 11 contrôles réussis.
- **386 captures comparées à celles du lot 6r, 43 différentes**, aucune par le lot :
  - 29 par le cadran de l'Horloge (`multiprogramme`, `barres`, `accessoires`) ;
  - 14 par les fenêtres d'informations (`infos`, `application`, `liasse`, `lancements`, `commandes`) : l'heure des dates, et la taille du fichier de Bonjour, recompilé.
- **Les dialogues à icône ne changent pas d'un point** : les scénarios `remplacer` (« Remplacer les éléments », du Bureau), `initialiser` (la confirmation du Bureau, puis le nom demandé par `DISK_INIT`) et `illisible` (`DISK_INIT`) n'ont aucune capture différente. L'icône donnée par `SET_DIALOG_ICON` est tracée à la place exacte de celle qui était tracée à la main ; `KALINDA_LOT_6S.png` montre trois de ces dialogues après le lot. Le « Remplacer ? » de Standard File passe par la même routine ; je n'ai pas vérifié qu'un scénario le capture.
- **Le Bureau démarre par `OPEN_ALL_DRIVERS`** dans chacun des scénarios.

Le patch a été appliqué sur une copie neuve du lot 6r (`git worktree`, `git apply`) : l'arbre obtenu est identique à celui de la branche `lot6s`, sans avertissement de blancs.

## 6s.8 Points à valider

1. **`OPEN_ALL_DRIVERS` est appelée par le Bureau, pas à l'élaboration de `DEVICES`** (les raisons sont dans `KALINDA_LOT_6S.md`, « Tes décisions »). Faut-il la faire appeler par `NOYAU.GO` à la revue de `NOYAU`, pour que le Bureau et les bancs n'aient plus à y penser ?
2. **`DIALOGS.SET_DIALOG_ICON`** : le nom ; une entrée de plus dans `DIALOGS` (33) ; la place fixe de l'icône, celle des alertes (de 20, 10 à 52, 42) ; l'icône n'est pas rendue par `DISPOSE_DIALOG` (elle vient le plus souvent de la « ROM »).
3. **Les quatre codes ne sont rendus par personne.** Je les ai gardés pour mémoire, avec les valeurs d'Inside Macintosh (−29 `unitTblFullErr`, −21 `badUnitErr`, −28 `notOpenErr` ; `TOO_MANY_PERIPHERALS` n'a pas d'équivalent exact, j'ai pris −26 `dInstErr`). Les retirer, ou ajouter une fonction qui rend le code du dernier refus ?
4. **Une exception de la routine d'ouverture d'un pilote est avalée** : `OPEN_DRIVER` rend tout et répond `NO_DRIVER`, sans dire pourquoi. De même une exception de la routine de fermeture n'empêche pas `CLOSE_DRIVER` de finir.
5. **La routine de fermeture n'est appelée que si le pilote est ouvert** (indicateur `OPEN`) : un pilote dont l'ouverture n'a pas posé `OPEN` est retiré sans elle.
6. **`CHARGE` n'est plus modifiable par `SET_FLAGS`** : c'est lui qui dit qu'une fiche est en service.
7. **`DEVICE_ERROR`** est levée pour un périphérique nul ou rendu, un pilote fermé, une routine absente. Un bloc de taille nulle ne fait pas appeler le pilote.
8. **`FIRST_PERIPHERAL` rend le dernier périphérique créé** (l'ordre inverse de la création, celui du chaînage d'avant le lot).
9. **À la fermeture, le code du pilote est relâché par `RELEASE_RESOURCE`**, comme avant le lot ; une exception de `RESOURCES` y est avalée. Le banc ferme et rouvre le pilote du clavier, qui est dans la « ROM » : cela marche.
10. **`GET_NAME` d'un périphérique nul** rend la longueur 0 et ne touche pas le tampon.
11. **Les propriétés `CAN`** de la « ROM » disent maintenant les routines présentes, mais ne sont toujours consultées par personne : la règle est l'adresse de la routine.
12. **Les applications sont à reconstruire** (deux tables de sauts grandissent).
13. **Les bancs et l'IDE gardent leur boucle d'ouverture des pilotes.**
14. **Les pilotes de l'hôte ne sont pas revus** : `FLOPPY_STATUS` vide, `STATUS_ERROR` pour un lecteur vide, `CMD_FORMAT` sans effet. Un lot à part, ou avec `NOYAU` ?

## Outils

`outils_claude_6t.tar.gz` contient `/home/claude/tools` : le banc et le corps écrits en blancs (`de6s/banc_pilotes.adb`, `devices_corps.adb`, `spec_devices.txt`, `fix_guide.py`), `pose6s.sh` et `fix6s.py` qui les posent, `rejoue6s.sh`, `avant6s.sh`, `voisins6s.sh`, `mutations6s.py`, `regression_base6s.sh`, `compare6s.sh`, `enchaine6s.sh`, les modèles de ces textes et `doc6s.sh`, les relevés dans `docs6s/`. `LISEZMOI.md` les décrit.
