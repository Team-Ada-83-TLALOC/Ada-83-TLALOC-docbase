# KALINDA — Lot 3f : Bureau, plume et menus en français

Base : lot 3e appliqué. Patch : `KALINDA_LOT_3F.patch`, 13 fichiers (+95 / −60 lignes).

Les numéros de ligne se rapportent à l'état après le lot 3e. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Fins de ligne et codage :
- CRLF : les fichiers du Finder, `kalinda-menus-impl.adb` et `kalinda-resources-impl.adb` ;
- LF : `types.ads`, `kalinda-disk_init-impl.adb`, `kalinda-text_edit-impl.adb`, le script et le README ;
- les sources restent en ASCII pour tout ce que le lot ajoute (voir 3f.1).

## Objet

Faire disparaître de l'écran ce qui appartient à Apple, sans rien changer au comportement :

| Avant | Après |
|---|---|
| menu programme `"Finder"` | `"Bureau"` |
| la pomme (caractère 20 de Chicago) en titre du menu système | une **plume**, dessinée pour KALINDA, au même caractère et à la même largeur (9 points) |
| « Au sujet du bureau » | « Au sujet de KALINDA... » |
| menus File, Edition, Cleanup, en anglais | Fichier, Edition, Rangement, en français |
| textes sans accents (« deja », « selectionnes », « systeme », « 2 elements ») | accentués : les trois polices système ont les minuscules accentuées du français |
| README : « a Mac plus like operating system » | inspiré du Macintosh Plus et d'*Inside Macintosh*, mention des marques d'Apple, origine des images signalée |

![La barre des menus et les menus déroulants](KALINDA_LOT_3F_menus.png)

Les noms internes ne changent pas : le paquetage `FINDER_CODE`, ses commentaires « comme le Finder », les noms des polices. Ils ne s'affichent nulle part, et les renommer toucherait tous les fichiers sans rien montrer. Ce sera à faire avant une publication, avec les images (voir l'inventaire).

## 3f.1 Lettres accentuées (`types.ads`)

Les polices Chicago 12, Geneva 9 et Monaco 9 de la ROM ont les minuscules accentuées aux codes ISO 8859-1 (é = 233, à = 224…), plus « œ » à 245. Elles n'ont pas de majuscule accentuée : d'où « Edition », « Ejecter », « Eteindre ».

Écrire « é » directement dans un littéral serait fragile. Le code de la lettre dépend du codage de l'éditeur : un « é » copié depuis ce document (UTF-8) donnerait deux caractères dans le source. Les lettres accentuées sont donc des constantes de `TYPES`, et un texte accentué s'écrit `"Tout s" & E_AIGU & "lectionner"`. `TYPES` est vu de partout (`use TYPES`).

`src/api/types.ads`, ligne 12 après le lot 3e. **Ancre :** `subtype CHAR is CHARACTER;`

Bloc à remplacer :
```ada
  subtype CHAR                          is CHARACTER;
```
Bloc à insérer :
```ada
  subtype CHAR                          is CHARACTER;

                    -- LETTRES ACCENTUEES DES POLICES SYSTEME (CODES ISO 8859-1, SAUF OE_LIE). LES SOURCES RESTENT EN ASCII :
                    -- UN TEXTE ACCENTUE S'ECRIT "Tout s" & E_AIGU & "lectionner" (UNE LETTRE ACCENTUEE TAPEE DANS LE SOURCE
                    -- CHANGERAIT DE CODE AVEC LE CODAGE DE L'EDITEUR)

  A_GRAVE                               : constant CHAR     := CHARACTER'VAL( 224 );  --| A ACCENT GRAVE
  A_CIRC                                : constant CHAR     := CHARACTER'VAL( 226 );  --| A ACCENT CIRCONFLEXE
  C_CEDILLE                             : constant CHAR     := CHARACTER'VAL( 231 );  --| C CEDILLE
  E_GRAVE                               : constant CHAR     := CHARACTER'VAL( 232 );  --| E ACCENT GRAVE
  E_AIGU                                : constant CHAR     := CHARACTER'VAL( 233 );  --| E ACCENT AIGU
  E_CIRC                                : constant CHAR     := CHARACTER'VAL( 234 );  --| E ACCENT CIRCONFLEXE
  E_TREMA                               : constant CHAR     := CHARACTER'VAL( 235 );  --| E TREMA
  I_CIRC                                : constant CHAR     := CHARACTER'VAL( 238 );  --| I ACCENT CIRCONFLEXE
  I_TREMA                               : constant CHAR     := CHARACTER'VAL( 239 );  --| I TREMA
  O_CIRC                                : constant CHAR     := CHARACTER'VAL( 244 );  --| O ACCENT CIRCONFLEXE
  OE_LIE                                : constant CHAR     := CHARACTER'VAL( 245 );  --| O E LIES (PLACE PROPRE AUX POLICES KALINDA)
  U_GRAVE                               : constant CHAR     := CHARACTER'VAL( 249 );  --| U ACCENT GRAVE
  U_CIRC                                : constant CHAR     := CHARACTER'VAL( 251 );  --| U ACCENT CIRCONFLEXE
  U_TREMA                               : constant CHAR     := CHARACTER'VAL( 252 );  --| U TREMA
```


## 3f.2 La plume (`kalinda-resources-impl.adb`, `kalinda-menus-impl.adb`)

Le caractère 20 de Chicago 12 occupait les colonnes 26 à 34 de l'image de la police (9 colonnes). La plume est dessinée dans le même cadre : `LOC_TABLE`, `OW_TABLE` et la largeur de l'image ne changent pas.

```
  pomme (retirée)     plume
  .........           .........
  .....##..           .......##
  ....##...           ......###
  ....#....           .....##.#
  .###.###.           ....##.##
  #########           ...##.#..
  #######..           ...#.###.
  #######..           ..#.###..
  #########           ..#.##...
  #########           .#.##....
  .#######.           .#.......
  ..##.##..           #........
```

Dans `FONT_REC_CHICAGO_12`, `BIT_IMAGE`, la première ligne source de chacune des rangées 2 à 12 change. Seules ses 26e à 34e valeurs sont touchées (`N` = point noir) :

| Ligne | Avant | Après |
|---|---|---|
| 1008 | `O,O,O,O,O,N,N,O,O` | `O,O,O,O,O,O,O,N,N` |
| 1022 | `O,O,O,O,N,N,O,O,O` | `O,O,O,O,O,O,N,N,N` |
| 1036 | `O,O,O,O,N,O,O,O,O` | `O,O,O,O,O,N,N,O,N` |
| 1050 | `O,N,N,N,O,N,N,N,O` | `O,O,O,O,N,N,O,N,N` |
| 1064 | `N,N,N,N,N,N,N,N,N` | `O,O,O,N,N,O,N,O,O` |
| 1078 | `N,N,N,N,N,N,N,O,O` | `O,O,O,N,O,N,N,N,O` |
| 1092 | `N,N,N,N,N,N,N,O,O` | `O,O,N,O,N,N,N,O,O` |
| 1106 | `N,N,N,N,N,N,N,N,N` | `O,O,N,O,N,N,O,O,O` |
| 1120 | `N,N,N,N,N,N,N,N,N` | `O,N,O,N,N,O,O,O,O` |
| 1134 | `O,N,N,N,N,N,N,N,O` | `O,N,O,O,O,O,O,O,O` |
| 1148 | `O,O,N,N,O,N,N,O,O` | `N,O,O,O,O,O,O,O,O` |

Le patch porte ces 11 lignes entières.

Dans le Menu Manager, la constante change de nom, et le titre et l'article des deux menus obligatoires changent de texte :

`src/impl_sys/kalinda-menus-impl.adb`, ligne 96 après le lot 3e. **Ancre :** `POMME : constant CHAR := CHARACTER'VAL( 20 );`

Bloc à remplacer :
```ada
  POMME                       : constant CHAR     := CHARACTER'VAL( 20 );
```
Bloc à insérer :
```ada
  PLUME                       : constant CHAR     := CHARACTER'VAL( 20 );  --| LA PLUME DE KALINDA (LA POMME D'APPLE EST UNE MARQUE)
```

`src/impl_sys/kalinda-menus-impl.adb`, lignes 126–128 après le lot 3e. **Ancre :** `PROGS_STR … SYSTEM_MENU_STR`

Bloc à remplacer :
```ada
  PROGS_STR                   : constant STRING   := '"' & "Finder" & '"';
  SYSTEM_STR                  : constant STRING   := "" & POMME;  --| LEURS CHAINES D'ENTETE MENU
  SYSTEM_MENU_STR             : constant STRING   := "Au sujet du bureau";  --| LA CHAINE DE CONTENU DU MENU SYSTEME
```
Bloc à insérer :
```ada
  PROGS_STR                   : constant STRING   := '"' & "Bureau" & '"';  --| LE PROGRAMME DU BUREAU (ETAIT "Finder", NOM DEPOSE PAR APPLE)
  SYSTEM_STR                  : constant STRING   := "" & PLUME;  --| LEURS CHAINES D'ENTETE MENU
  SYSTEM_MENU_STR             : constant STRING   := "Au sujet de KALINDA...";  --| LA CHAINE DE CONTENU DU MENU SYSTEME
```


## 3f.3 Les menus du Bureau en français (`finder_code-deskmenus.adb`)

Les articles gardent leur ordre, leurs équivalents clavier et leur état initial. Le code qui les traite (par numéro d'article) et les positions du banc d'essai restent donc valables.

| Avant | Après | Avant | Après |
|---|---|---|---|
| File | Fichier | Edition | Edition |
| New Folder | Nouveau dossier | Cancel | Annuler |
| Open | Ouvrir | Cut | Couper |
| Close | Fermer | Copy | Copier |
| Informations | Lire les informations | Paste | Coller |
| Duplicate | Dupliquer | Erase | Effacer |
| Search | Rechercher | Select All | Tout sélectionner |
| Print Format | Format d'impression | Clipboard | Presse-papiers |
| Print | Imprimer | | |
| **Cleanup** | **Rangement** | | |
| Clean window | Ranger la fenêtre | Initialize | Initialiser... |
| Empty trash... | Vider la Corbeille... | Restart | Redémarrer |
| Eject | Ejecter | Shutdown | Eteindre |

« Initialiser... » prend les points de suspension, puisqu'il ouvre un dialogue.

`src/finder/finder_code-deskmenus.adb`, lignes 9–50 après le lot 3e. **Ancre :** `CHN_FICHIER … ;`

Bloc à remplacer :
```ada
  CHN_FICHIER                 : constant STRING   :=         --| CHAINE  DE L ENTETE DE MENU FICHIER
                    "File";
  CHN_MENU_FICHIER            : constant STRING   :=         --| CHAINE DEFINITION DU MENU FICHIER
                    "New Folder"        & "/N(;"
          &         "Open"              & "/O(;"
          &         "Close"             & "/W(;"
          &         "#;"
          &         "Informations"      & "/I(;"
          &         "Duplicate"         & "/D(;"
          &         "#;"
          &         "Search"            & "/F(;"
          &         "#;"
          &         "Print Format;"
          &         "Print"             & "/P("
          ;

  CHN_EDITION                 : constant STRING   :=         --| CHAINE DE L ENTETE DE MENU EDITION
                    "Edition";
  CHN_MENU_EDITION            : constant STRING   :=         --| CHAINE DEFINITION DU MENU EDITION
                    "Cancel"            & "/Z(;"
          &         "#;"
          &         "Cut"               & "/X(;"
          &         "Copy"              & "/C(;"
          &         "Paste"             & "/V(;"
          &         "Erase"             & "(;"
          &         "Select All"        & "/A(;"
          &         "#;"
          &         "Clipboard"
          ;

  CHN_RANGEMENT               : constant STRING   :=         --| CHAINE DE L ENTETE DE MENU RANGEMENT
                    "Cleanup";
  CHN_MENU_RANGEMENT          : constant STRING   :=         --| CHAINE DEFINITION DU MENU RANGEMENT
                    "Clean window"      & "(;"
          &         "Empty trash..."    & "(;"
          &         "#;"
          &         "Eject"             & "/E(;"
          &         "Initialize"        & "(;"
          &         "#;"
          &         "Restart"           & ";"
          &         "Shutdown"
          ;
```
Bloc à insérer :
```ada
  CHN_FICHIER                 : constant STRING   :=         --| CHAINE  DE L ENTETE DE MENU FICHIER
                    "Fichier";
  CHN_MENU_FICHIER            : constant STRING   :=         --| CHAINE DEFINITION DU MENU FICHIER
                    "Nouveau dossier"   & "/N(;"
          &         "Ouvrir"            & "/O(;"
          &         "Fermer"            & "/W(;"
          &         "#;"
          &         "Lire les informations"       & "/I(;"
          &         "Dupliquer"         & "/D(;"
          &         "#;"
          &         "Rechercher"        & "/F(;"
          &         "#;"
          &         "Format d'impression;"
          &         "Imprimer"          & "/P("
          ;

  CHN_EDITION                 : constant STRING   :=         --| CHAINE DE L ENTETE DE MENU EDITION
                    "Edition";                               --| PAS DE E MAJUSCULE ACCENTUE DANS CHICAGO
  CHN_MENU_EDITION            : constant STRING   :=         --| CHAINE DEFINITION DU MENU EDITION
                    "Annuler"           & "/Z(;"
          &         "#;"
          &         "Couper"            & "/X(;"
          &         "Copier"            & "/C(;"
          &         "Coller"            & "/V(;"
          &         "Effacer"           & "(;"
          &         "Tout s" & E_AIGU & "lectionner"        & "/A(;"
          &         "#;"
          &         "Presse-papiers"
          ;

  CHN_RANGEMENT               : constant STRING   :=         --| CHAINE DE L ENTETE DE MENU RANGEMENT
                    "Rangement";
  CHN_MENU_RANGEMENT          : constant STRING   :=         --| CHAINE DEFINITION DU MENU RANGEMENT
                    "Ranger la fen" & E_CIRC & "tre"        & "(;"
          &         "Vider la Corbeille..."       & "(;"
          &         "#;"
          &         "Ejecter"           & "/E(;"
          &         "Initialiser..."    & "(;"
          &         "#;"
          &         "Red" & E_AIGU & "marrer;"
          &         "Eteindre"
          ;
```

`src/finder/finder_code-deskmenus.adb`, ligne 70 après le lot 3e. **Ancre :** `DESK_MBAR := GET_MENU_BAR;`

Bloc à remplacer :
```ada
  DESK_MBAR := GET_MENU_BAR;                                 --| RECOPIE DE LA BARRE SYSTEME MINIMALE (APPLI ET SYSTEME "POMME")
```
Bloc à insérer :
```ada
  DESK_MBAR := GET_MENU_BAR;                                 --| RECOPIE DE LA BARRE SYSTEME MINIMALE (PROGRAMME ET SYSTEME "PLUME")
```


## 3f.4 Les textes accentués

`src/finder/finder_code-lists.adb`, lignes 18–20 après le lot 3e. **Ancre :** `CREE_LE_STR … MEMOIRE_STR`

Bloc à remplacer :
```ada
  CREE_LE_STR       : constant STRING             := "Cree le :";
  MODIFIE_LE_STR    : constant STRING             := "Modifie le :";
  MEMOIRE_STR       : constant STRING             := "Memoire :";
```
Bloc à insérer :
```ada
  CREE_LE_STR       : constant STRING             := "Cr" & E_AIGU & E_AIGU & " le :";
  MODIFIE_LE_STR    : constant STRING             := "Modifi" & E_AIGU & " le :";
  MEMOIRE_STR       : constant STRING             := "M" & E_AIGU & "moire :";
```

`src/finder/finder_code-lists.adb`, ligne 1916 après le lot 3e. **Ancre :** `TAILLES … elsif NB <= 1 then`

Bloc à remplacer :
```ada
          return KO & " pour " & IMAGE_DE( NB ) & " element";
```
Bloc à insérer :
```ada
          return KO & " pour " & IMAGE_DE( NB ) & " " & E_AIGU & "l" & E_AIGU & "ment";
```

`src/finder/finder_code-lists.adb`, ligne 1918 après le lot 3e. **Ancre :** `TAILLES … end if;`

Bloc à remplacer :
```ada
        return KO & " pour " & IMAGE_DE( NB ) & " elements";
```
Bloc à insérer :
```ada
        return KO & " pour " & IMAGE_DE( NB ) & " " & E_AIGU & "l" & E_AIGU & "ments";
```

`src/finder/finder_code-cleanup_cmds.adb`, lignes 134–135 après le lot 3e. **Ancre :** `FORMATTAGE … PARAM_TEXT( "Toutes les donnees du volume …`

Bloc à remplacer :
```ada
  PARAM_TEXT( "Toutes les donnees du volume """ & NOM_VOL.S( 1 .. NATURAL( NOM_VOL.LEN ) )
              & """ seront effacees. Voulez-vous l'initialiser ?" );
```
Bloc à insérer :
```ada
  PARAM_TEXT( "Toutes les donn" & E_AIGU & "es du volume """ & NOM_VOL.S( 1 .. NATURAL( NOM_VOL.LEN ) )
              & """ seront effac" & E_AIGU & "es. Voulez-vous l'initialiser ?" );
```

`src/finder/finder_code-cleanup_cmds.adb`, ligne 145 après le lot 3e. **Ancre :** `FORMATTAGE … PARAM_TEXT( "Nom du volume initialise :" );`

Bloc à remplacer :
```ada
  PARAM_TEXT( "Nom du volume initialise :" );
```
Bloc à insérer :
```ada
  PARAM_TEXT( "Nom du volume initialis" & E_AIGU & " :" );
```

`src/finder/finder_code-edit_cmds.adb`, ligne 246 après le lot 3e. **Ancre :** `FIN_EDITION_NOM … if NOM_PRIS then`

Bloc à remplacer :
```ada
      DIALOGS.PARAM_TEXT( "Ce nom est deja pris. Veuillez en choisir un autre." );
```
Bloc à insérer :
```ada
      DIALOGS.PARAM_TEXT( "Ce nom est d" & E_AIGU & "j" & A_GRAVE & " pris. Veuillez en choisir un autre." );
```

`src/finder/finder_code-moves.adb`, ligne 216 après le lot 3e. **Ancre :** `DEMANDE_REMPLACER … begin`

Bloc à remplacer :
```ada
    DIALOGS.PARAM_TEXT( "Remplacer les elements de meme nom par ceux qui sont selectionnes ?" );
```
Bloc à insérer :
```ada
    DIALOGS.PARAM_TEXT( "Remplacer les " & E_AIGU & "l" & E_AIGU & "ments de m" & E_CIRC & "me nom par ceux qui sont s" & E_AIGU & "lectionn" & E_AIGU & "s ?" );
```

`src/finder/finder_code.adb`, ligne 1642 après le lot 3e. **Ancre :** `REPRISE … begin`

Bloc à remplacer :
```ada
    PUT_LINE( "FINDER : EXCEPTION " & NOM );                 --| TRACE DANS LA CONSOLE
```
Bloc à insérer :
```ada
    PUT_LINE( "BUREAU : EXCEPTION " & NOM );                 --| TRACE DANS LA CONSOLE
```

`src/finder/finder_code.adb`, ligne 1646 après le lot 3e. **Ancre :** `REPRISE … SET_PORT( GET_W_MGR_PORT );`

Bloc à remplacer :
```ada
    DIALOGS.PARAM_TEXT( "Une erreur systeme s'est produite (" & NOM & "). OK : reprendre ; Annuler : arreter." );
```
Bloc à insérer :
```ada
    DIALOGS.PARAM_TEXT( "Une erreur syst" & E_GRAVE & "me s'est produite (" & NOM & "). OK : reprendre ; Annuler : arr" & E_CIRC & "ter." );
```


Le message du disque illisible prend un retour à la ligne (`ASCII.CR`). Sans lui, le « ? » se retrouvait seul sur la seconde ligne : TextEdit coupe à l'espace qui précède la ponctuation double.

`src/impl_sys/kalinda-disk_init-impl.adb`, lignes 50–51 après le lot 3e. **Ancre :** `DI_BADMOUNT … ILLISIBLE_STR … NOMMER_STR`

Bloc à remplacer :
```ada
  ILLISIBLE_STR     : constant STRING   := "Ce disque est illisible: voulez vous l'initialiser?";  --| MESSAGE
  NOMMER_STR        : constant STRING   := "Veuillez nommer le volume:";  --| MESSAGE
```
Bloc à insérer :
```ada
  ILLISIBLE_STR     : constant STRING   := "Ce disque est illisible :" & ASCII.CR & "voulez-vous l'initialiser ?";  --| MESSAGE (RETOUR A LA LIGNE : LE "?"
                                                             --| SEUL SUR LA SECONDE LIGNE SINON)
  NOMMER_STR        : constant STRING   := "Veuillez nommer le volume :";  --| MESSAGE
```


![Les dialogues accentués](KALINDA_LOT_3F_dialogues.png)

## 3f.5 TextEdit : les lettres accentuées ne coupent pas les mots (`kalinda-text_edit-impl.adb`)

`DEFAULT_WORD_BREAK` ne reconnaissait comme lettres que `a..z` et `A..Z`. Un texte accentué aurait pu être coupé en fin de ligne juste avant un « é », et un double-clic n'aurait sélectionné que la moitié d'un mot. Les codes 192 à 255 (lettres accentuées ISO 8859-1) ne coupent plus.

`src/impl_sys/kalinda-text_edit-impl.adb`, ligne 125 après le lot 3e. **Ancre :** `DEFAULT_WORD_BREAK … or else (C = '.')`

Bloc à remplacer :
```ada
          or else (C = '.')                                  --| LE POINT
```
Bloc à insérer :
```ada
          or else (C = '.')                                  --| LE POINT
          or else (C >= CHARACTER'VAL( 192 ))                --| LES LETTRES ACCENTUEES (ISO 8859-1 ; LES TEXTES DES DIALOGUES
                                                             --| SONT MAINTENANT ACCENTUES, ET "s" & E_AIGU & "lectionnes"
                                                             --| SE SERAIT COUPE APRES LE s)
```


## 3f.6 README et banc d'essai

- **`README.md`** :
  - KALINDA est présenté comme inspiré du Macintosh Plus et d'*Inside Macintosh*, sans code, ROM ni fichier système d'Apple ;
  - un paragraphe sur les marques : Apple, le logo Apple, Macintosh et Finder appartiennent à Apple Inc., et KALINDA n'est ni affilié à Apple ni approuvé par lui ;
  - un paragraphe sur l'origine des images de la ROM, à redessiner avant toute publication ;
  - la section « Finder program » devient « Desktop program (Bureau) ».
- **`scripts/essai_x11.sh`** : les titres de menus se sont déplacés. Les nouvelles positions sont relevées : Fichier 135, Edition 195, Rangement 260, plume 96 (`X_PLUME` remplace `X_POMME`). Les ordonnées des articles ne changent pas.

## Inventaire des ressources graphiques de la ROM

Toutes sont dans `kalinda-resources-impl.adb`, recopiées à la main des originaux du Macintosh. Ce sont les dessins qui exposent un projet public, plus que le code ou le comportement. Le procès Apple contre Microsoft et Hewlett-Packard n'a retenu contre HP que des icônes : la corbeille et le dossier.

![Curseurs et icônes de la ROM](KALINDA_LOT_3F_inventaire.png)

| Ressource | Contenu | Avis |
|---|---|---|
| `PAT#` 0 | noir, gris foncé, gris, gris clair, blanc | trames élémentaires : rien à faire |
| `CURS` 0 à 3 | flèche, I, croix, plus | formes élémentaires ; à redessiner sans urgence pour ne rien garder des originaux |
| `CURS` 4 | la montre | dessin caractéristique : **à redessiner** |
| `ICON` disque | la disquette | **à redessiner** |
| `ICON` corbeille, dossier | | **à redessiner en premier** : ce sont les icônes retenues contre HP |
| `ICON` fichier | la page cornée | forme simple ; à redessiner avec les autres |
| `ICON` application | le losange, la main et la plume | **à redessiner** |
| `ICON` arrêt, attention, note | le visage qui parle | **à redessiner** |
| `FONT` Chicago 12, Geneva 9, Monaco 9 | les polices bitmap, avec la plume au caractère 20 depuis ce lot | à redessiner, ou à remplacer par une police bitmap libre ; les noms aussi sont ceux d'Apple |

Le statut des dessins de caractères dépend du pays. Aux États-Unis, une police de caractères n'est en principe pas protégée par le droit d'auteur ; en France, elle peut l'être. Les redessiner, en profitant pour ajouter les majuscules accentuées, lève la question.

Le volume de référence `FA` ne contient rien d'Apple : il est fait par KALINDA. Les décors des fenêtres et des contrôles (barre de titre rayée, case de fermeture, flèches de défilement) sont tracés par le code. Ils relèvent de l'apparence générale, que la justice n'a pas protégée dans Apple contre Microsoft.

## Essais

| Essai | Résultat |
|---|---|
| les 26 scénarios du Bureau | vivants, sans exception ni alerte d'erreur système ; `arret` code 0 ; menus, dialogues et Informations vérifiés sur les captures |
| `scripts/essai_catalogue.sh` | session 1 : 64 contrôles réussis ; session 2 : 11 |
| persistance des lots 2b, 2c, 2e, 2f et 3e (titres de menus aux nouvelles positions) | codes 0 |
| construction des deux cibles | sans erreur |
| clone neuf de `main`, lots 0 à 3f appliqués | sources, scripts et documents identiques à ma branche |

## Ce qui n'est pas fait

- **Les images de la ROM** (inventaire ci-dessus) : un lot de dessin, à faire avant toute publication. Il demande un œil plus que du code, et tes préférences de style comptent.
- **Les majuscules accentuées** (É, À, Ç) : elles viendront avec les polices redessinées.
- **Les noms internes** (`FINDER_CODE`, `CHICAGO_12`…) : à renommer au même moment.
- **Les commentaires** qui citent le Finder restent : ils décrivent le modèle suivi, ce qui est un usage de référence.
