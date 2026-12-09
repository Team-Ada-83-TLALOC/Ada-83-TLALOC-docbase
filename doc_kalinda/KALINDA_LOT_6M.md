# KALINDA — Lot 6m : revue de `EVENTS`

Base : ton commit `f8564f0` (« revue FONTS ok », identique au lot 6l). Patch : `KALINDA_LOT_6M.patch` (`git diff -M --binary f8564f0 lot6m`), 22 fichiers (+1065 / −135 lignes).

Le lot tient en deux documents :
- celui-ci : ce que la revue a trouvé, les règles qui en sortent, l'interface, et les blocs ;
- `KALINDA_LOT_6M_BANC.md` : le banc, le scénario, les mutations, l'avant et l'après, la régression, les points à valider.

`EVENTS` n'est pas récrit : sa structure (la file, le verrou, la priorité des événements) est juste ; les routines changées sont données entières dans les blocs. Les numéros de ligne se rapportent à l'état de ton commit. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture.

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_6M.patch`. Il réunit les deux commits de la branche `lot6m` : le banc (qui se construit aussi sur le lot 6l, pour montrer l'avant), puis le lot. `finder_code.adb`, `ide_code.adb`, `kalinda-menus-impl.adb` et `kalinda-noyau-impl.adb` sont en CRLF ; les autres fichiers touchés en LF.

**Les applications n'ont pas à être reconstruites** : dans `kalinda.ads`, seuls des commentaires changent, et les applications ne voient ni `GLOBALES` ni les pilotes. Le Bureau fait partie du système. L'IDE (cible à tampon d'image) n'est pas construit ici ; `ide_code.adb` et le pilote clavier de cette cible passent la vérification de GNAT (`-gnatc`).

## Méthode

Celle des lots précédents. Lecture de `EVENTS`, du pilote X11 (`x11_input.adb`, `mouse_drvr`, `keyboard_drvr`) et de tous les appelants. Puis un banc (`scripts/essai_evenements.sh`) qui tient la place du Bureau, en neuf scènes : sept postent elles-mêmes leurs événements (la septième au hasard contre un modèle de la file), la huitième fait agir le script au clavier et à la souris de l'écran Xvfb (`xdotool`), à travers le vrai pilote X11, et la neuvième interroge `MENU_KEY`. Une scène de plus au banc du chargeur (le masque propre à chaque programme), et un scénario de la régression, `commandes`, qui tape Commande-N, I, W et A dans le Bureau.

Joué sur le lot 6l, le banc échoue dans **huit scènes sur neuf** (35 échecs pour une graine), la scène 19 du chargeur échoue, et dans le scénario `commandes` **les touches Commande restent sans effet**. Puis la correction, les mutations (27, dont 26 vues), les bancs voisins et la régression complète.

Tes décisions sont appliquées : file pleine, le plus ancien `MOUSE_MOVE` ou `AUTO_KEY` est recyclé, sinon le plus ancien événement ; le masque est propre à chaque programme ; `POST_EVENT` ignore les genres que la file ne porte pas ; `GET_KEYS` rend les codes de touche X11, documentés.

## 6m.1 Ce que la revue a trouvé

S : la scène du banc qui le montre (`KALINDA_LOT_6M_BANC.md`) ; C19 : la scène 19 du banc du chargeur ; X : le scénario `commandes`.

| | Défaut | Avant | Depuis le lot 6m |
|---|---|---|---|
| 1 | **Les touches de modification n'arrivaient jamais dans les événements** | `GLOBALES.CUR_MODIFIERS`, recopiée dans chaque événement, n'était écrite par personne (sauf le bit `ACTIVATION`). Le pilote X11 tenait l'état (`MOD_STATE`, `CURRENT_MODIFIERS`), mais personne ne le lisait. **Les équivalents clavier des menus ne marchaient donc pas** (le Bureau, Bonjour et l'Horloge testent `E.MODIF( ALT )`, qui est la touche Commande), ni Commande-glisser une fenêtre (`DRAG_WINDOW`), ni Majuscule-flèche dans `TEXT_EDIT`, ni Commande dans Standard File (S8, X) | le pilote clavier donne l'état (`KEYBOARD_MODIFIERS`, nouvelle fonction de `src/hide/keyboard_drvr.ads`) ; `POST_EVENT` le met dans l'événement au moment où il est posté, et le recopie dans `GLOBALES.CUR_MODIFIERS`, que lisent `DRAG_WINDOW` et `TE_KEY` |
| 2 | **`MENU_KEY` ne trouvait presque rien** | il comparait le caractère tel quel à l'équivalent (`'N'`) : Commande-n ne trouvait rien. Trouvé, il rendait un numéro de ligne compté **depuis le premier menu de la barre**, et non dans le menu de l'équivalent ; rien trouvé, le compte de toutes les lignes (S9). Ce défaut est dans `MENUS`, mais il restait caché tant que les touches de modification n'arrivaient pas | sans la casse ; la ligne dans son menu ; `(0, 0)` si rien ne correspond. Seul `MENU_KEY` est touché ; la revue de `MENUS` viendra |
| 3 | **`BUTTON` rendait toujours faux** | `BUTTON_IS_ON` n'était mis à jour par personne (S3, S6, S7, S8) | `BUTTON` suit les `MOUSE_DOWN` et `MOUSE_UP` postés, que le masque les laisse entrer ou non |
| 4 | **`STILL_DOWN` et `WAIT_MOUSE_UP` ne regardaient pas le bouton** | « encore enfoncé » tant qu'aucun `MOUSE_UP` n'était dans la file : bouton relâché et file vide, vrai ; un `MOUSE_UP` perdu (file pleine), masqué, ou pris par un `GET_OS_EVENT` ailleurs, et **toute boucle de glissement** (fenêtres, menus, contrôles, `TEXT_EDIT`, Standard File, le Bureau) tournait jusqu'au clic suivant (S3, S7, S8) | les définitions d'Inside Macintosh (I-259) : `STILL_DOWN` est vrai si le bouton est enfoncé **et** qu'aucun `MOUSE_DOWN` ni `MOUSE_UP` n'attend ; `WAIT_MOUSE_UP` de même, et sinon retire le `MOUSE_UP` qui attend |
| 5 | **File pleine : le nouvel événement était perdu** | sauf s'il y avait un `MOUSE_MOVE` ou un `AUTO_KEY` à recycler : un `MOUSE_UP` ou une frappe pouvait disparaître (S2, S3) | le plus ancien `MOUSE_MOVE` ou `AUTO_KEY` est recyclé, sinon le plus ancien événement (décision) : le nouveau entre toujours |
| 6 | **`SET_EVENT_MASK` était commun à tous les programmes** | le masque posé par une application valait pour le Bureau et les autres ; le Bureau, qui ôte et remet `MOUSE_MOVE` plusieurs fois, effaçait celui des autres (C19) | chaque programme a son masque, dans ses globales (`MASQUE_EVENEMENTS`) ; la souris et le clavier sont filtrés par celui du programme au premier plan, les disques par celui du Bureau, `DYN_EVENT` par celui du programme qui le poste (décision) |
| 7 | **`POST_EVENT` acceptait tous les genres** | `UPDATE_EVENT`, `ACTIVATE_EVENT`, `STOP_EVENT`, `OPEN_EVENT`… entraient dans la file et revenaient au premier programme qui les demandait, avec un message sans objet (S4) | seuls la souris, le clavier, `DISK_EVENT` et `DYN_EVENT` sont postés ; les autres sont ignorés (décision) |
| 8 | **Le bit `ACTIVATION` restait collé** | il était posé dans la globale lors d'un événement d'activation, puis recopié dans tous les événements suivants (S5, S8) | il n'est posé que dans l'`ACTIVATE_EVENT` lui-même |
| 9 | **`GET_KEYS` rendait un clavier vide** | alors que le pilote X11 tenait la carte des touches (S8) | la carte du pilote (`KEYBOARD_PERIPHERAL`, désormais dans la spécification du pilote, comme celui de la souris), par codes de touche X11 (décision) |
| 10 | Du code mort | `TICKS`, `LIEU_DE_LA_SOURIS`, `RECYCLABLES`, `BUTTON_WAS_ON` | ôtés |

Ce qui est juste et ne change pas : la file (ordre, retraits au milieu, `FLUSH_EVENTS` et son masque d'arrêt ; S1 passe sur les deux lots), le verrou `EXCLUSIVITE` et le réveil d'un `GET_NEXT_EVENT` en attente, la priorité des événements d'un programme (passages de plan, demande de fin, documents, désactivation, activation, file, mise à jour), le filtrage par programme (souris et clavier au premier plan, disques au Bureau), le clic qui fait passer un programme au premier plan, `WAIT_NEXT_EVENT`.

Écarts avec Inside Macintosh gardés et documentés : `GET_MOUSE` rend des coordonnées **globales** (le Macintosh, locales au port ; tous les appelants de KALINDA comptent sur le global) ; l'heure d'un événement est un `CALENDAR.TIME`, pas des tops.

## 6m.2 Les règles depuis le lot 6m

**Poster** (`POST_EVENT`, par les pilotes ou un programme) : un `MOUSE_DOWN` enfonce le bouton, un `MOUSE_UP` le relâche, dans tous les cas. Puis l'événement n'entre dans la file que s'il est de la souris, du clavier, `DISK_EVENT` ou `DYN_EVENT`, et si le masque qui le concerne le permet : celui du programme au premier plan pour la souris et le clavier, celui du Bureau pour les disques, celui du programme qui poste pour `DYN_EVENT`. Il porte l'état des touches de modification à cet instant (`ACTIVATION` faux), la position de la souris et l'heure. La file tient 20 événements ; pleine, elle perd le plus ancien `MOUSE_MOVE` ou `AUTO_KEY`, sinon le plus ancien.

**Le masque** (`SET_EVENT_MASK`) est celui du programme qui appelle ; il vaut tout sauf `KEY_UP` au lancement.

**Le bouton** : `BUTTON` dit s'il est enfoncé. `STILL_DOWN` est vrai s'il est enfoncé et qu'aucun `MOUSE_DOWN` ni `MOUSE_UP` n'attend dans la file ; `WAIT_MOUSE_UP` rend la même chose, et quand il rend faux, il retire le `MOUSE_UP` qui attend.

**Les touches** : `E.MODIF` dit les touches tenues quand l'événement a été posté ; **Commande est `ALT`** ; `ACTIVATION` n'est vrai que dans l'`ACTIVATE_EVENT` d'une activation. `GET_KEYS` rend les touches tenues, par leur code X11 (celui de `VALUE / 256`). `MENU_KEY` trouve un équivalent sans la casse et rend sa ligne dans son menu.

## 6m.3 L'interface

| Routine | | |
|---|---|---|
| `EVENTS.POST_EVENT` | 11 | les genres réservés sont ignorés ; le masque du programme concerné ; file pleine : voir 6m.2 |
| `EVENTS.SET_EVENT_MASK` | 15 | le masque du programme qui appelle |
| `EVENTS.BUTTON`, `STILL_DOWN`, `WAIT_MOUSE_UP` | 4 à 6 | le bouton réel |
| `EVENTS.GET_KEYS` | 7 | la carte du pilote |
| `EVENT_RECORD.MODIF` | | les touches au moment du postage |
| `MENUS.MENU_KEY` | 13 | sans la casse, la ligne dans son menu, `(0, 0)` |
| `KEYBOARD_DRVR.KEYBOARD_PERIPHERAL`, `KEYBOARD_MODIFIERS` | | nouveaux, dans `src/hide` (le système et ses pilotes) |
| `GLOBALES.PROG_TASK_GLOBS.MASQUE_EVENEMENTS` | | nouveau champ |

Les profils de `EVENTS` ne changent pas.

**Ajouter un champ aux globales** demande de le mettre dans les cinq agrégats qui les donnent (passation, § 3) : le système (`kalinda-noyau-impl.adb`, où il vaut `EVERY_EVENT`, car ces globales sont élaborées avant `EVENTS` et ne servent qu'au démarrage), le chargeur, le Bureau, l'IDE et le banc du chargeur.

## 6m.4 Les blocs

### Le pilote clavier

`src/hide/keyboard_drvr.ads` : le périphérique (pour `GET_KEYS`) et l'état des touches de modification :

`src/hide/keyboard_drvr.ads`, ligne 13 de ton commit. **Ancre :** `procedure KEYBOARD_STATUS ( P :PERIPHERAL; PARAM :SYSTEM.ADDRESS );`

Bloc à remplacer :
```ada
  procedure KEYBOARD_STATUS   ( P :PERIPHERAL; PARAM :SYSTEM.ADDRESS );
```
Bloc à insérer :
```ada
  procedure KEYBOARD_STATUS ( P :PERIPHERAL; PARAM :SYSTEM.ADDRESS );  --| PARAM : L'ADRESSE D'UN EVENTS.KEY_MAP

  KEYBOARD_PERIPHERAL           : PERIPHERAL                  := NO_PERIPHERAL;  --| LOT 6M : LE PILOTE L'INITIALISE A
                                                             --| L'OUVERTURE, POUR EVENTS.GET_KEYS
  function  KEYBOARD_MODIFIERS  return EVENTS.MODIFIERS;     --| LOT 6M : L'ETAT DES TOUCHES DE
                                                             --| MODIFICATION (ACTIVATION FAUX) ; POST_EVENT
                                                             --| LE MET DANS CHAQUE EVENEMENT
```


`src/x86_64_X11/keyboard_drvr.adb` : le périphérique est maintenant déclaré dans la spécification…

`src/x86_64_X11/keyboard_drvr.adb`, ligne 6 de ton commit. **Ancre :** `KEYBOARD_PERIPHERAL : PERIPHERAL := NO_PERIPHERAL;`

Bloc à supprimer :
```ada
  KEYBOARD_PERIPHERAL : PERIPHERAL := NO_PERIPHERAL;
```


… et l'état vient de la tâche `LISTEN` :

`src/x86_64_X11/keyboard_drvr.adb`, ligne 30 de ton commit. **Ancre :** `end KEYBOARD_STATUS;`

Bloc à remplacer :
```ada
  end KEYBOARD_STATUS;
```
Bloc à insérer :
```ada
  end KEYBOARD_STATUS;
  -- LOT 6M : l'etat des touches de modification, tenu par la tache LISTEN.
  function KEYBOARD_MODIFIERS return EVENTS.MODIFIERS is
  begin
    return X11_INPUT.CURRENT_MODIFIERS;
  end KEYBOARD_MODIFIERS;
```


`src/x86_64_linux_fb/keyboard_drvr.adb` (la cible à tampon d'image n'a pas de clavier) :

`src/x86_64_linux_fb/keyboard_drvr.adb`, ligne 16 de ton commit. **Ancre :** `PROCEDURE KEYBOARD_STATUS ( P :PERIPHERAL; PARAM :SYSTEM.ADDRESS ) IS BEGIN NULL; END;`

Bloc à remplacer :
```ada
  PROCEDURE KEYBOARD_STATUS   ( P :PERIPHERAL; PARAM :SYSTEM.ADDRESS ) IS BEGIN NULL; END;
```
Bloc à insérer :
```ada
  PROCEDURE KEYBOARD_STATUS   ( P :PERIPHERAL; PARAM :SYSTEM.ADDRESS ) IS BEGIN NULL; END;
  FUNCTION  KEYBOARD_MODIFIERS RETURN EVENTS.MODIFIERS IS BEGIN RETURN ( OTHERS => FALSE ); END;  --| LOT 6M
```


### Les globales d'un programme

`src/hide/globales.ads` :

`src/hide/globales.ads`, ligne 104 de ton commit. **Ancre :** `EN_DIALOGUE : NATURAL := 0;`

Bloc à remplacer :
```ada
                                EN_DIALOGUE       : NATURAL := 0;  --| LOT 5F : DANS MODAL_DIALOG (IMBRICATIONS) : LA DEMANDE
```
Bloc à insérer :
```ada
                                EN_DIALOGUE       : NATURAL := 0;  --| LOT 5F : DANS MODAL_DIALOG (IMBRICATIONS) : LA DEMANDE

                                                             --| GLOBALES EVENTS

                          MASQUE_EVENEMENTS : EVENTS.EVENT_MASK;  --| LOT 6M : SON MASQUE (SET_EVENT_MASK) ; IL FILTRE LA SOURIS ET LE CLAVIER QUAND IL EST AU PREMIER PLAN, LES DISQUES QUAND C'EST LE BUREAU
```


Les cinq agrégats :

`src/impl_sys/kalinda-noyau-impl.adb`, ligne 45 de ton commit. **Ancre :** `EN_DIALOGUE => 0`

Bloc à remplacer :
```ada
                                        EN_DIALOGUE         => 0  --| LOT 5F
```
Bloc à insérer :
```ada
                                        EN_DIALOGUE         => 0,  --| LOT 5F
                                        MASQUE_EVENEMENTS => KALINDA.EVENTS.EVERY_EVENT  --| LOT 6M : LES GLOBALES DU SYSTEME SONT ELABOREES AVANT EVENTS ; ELLES NE SERVENT QU'AU DEMARRAGE
```


`src/impl_sys/kalinda-segment_loader-impl.adb`, ligne 537 de ton commit. **Ancre :** `EN_DIALOGUE => 0`

Bloc à remplacer :
```ada
          EN_DIALOGUE         => 0
```
Bloc à insérer :
```ada
          EN_DIALOGUE         => 0,
          MASQUE_EVENEMENTS => KALINDA.EVENTS."-"( KALINDA.EVENTS.EVERY_EVENT, KALINDA.EVENTS.KEY_UP )  --| LOT 6M
```


`src/finder/finder_code.adb`, ligne 50 de ton commit. **Ancre :** `EN_DIALOGUE => 0`

Bloc à remplacer :
```ada
                              EN_DIALOGUE         => 0       --| LOT 5F
```
Bloc à insérer :
```ada
                              EN_DIALOGUE         => 0,      --| LOT 5F
                              MASQUE_EVENEMENTS => KALINDA.EVENTS."-"( KALINDA.EVENTS.EVERY_EVENT, KALINDA.EVENTS.KEY_UP )  --| LOT 6M
```


`src/ide/ide_code.adb`, ligne 56 de ton commit. **Ancre :** `EN_DIALOGUE => 0`

Bloc à remplacer :
```ada
                              EN_DIALOGUE         => 0       --| LOT 5F
```
Bloc à insérer :
```ada
                              EN_DIALOGUE         => 0,      --| LOT 5F
                              MASQUE_EVENEMENTS => KALINDA.EVENTS."-"( KALINDA.EVENTS.EVERY_EVENT, KALINDA.EVENTS.KEY_UP )  --| LOT 6M
```


(et celui de `src/essais/banc_chargeur.adb`, le même).

### `src/impl_sys/kalinda-events-impl.adb`

Le pilote clavier :

`src/impl_sys/kalinda-events-impl.adb`, ligne 5 de ton commit. **Ancre :** `with GLOBALES, MOUSE_DRVR, ASM_CODE, JETON;`

Bloc à remplacer :
```ada
with GLOBALES, MOUSE_DRVR, ASM_CODE, JETON;
```
Bloc à insérer :
```ada
with GLOBALES, MOUSE_DRVR, KEYBOARD_DRVR, ASM_CODE, JETON;
```


Le code mort :

`src/impl_sys/kalinda-events-impl.adb`, lignes 70–74 de ton commit. **Ancre :** `TICKS : CALENDAR.TIME := CALENDAR.CLOCK;`

Bloc à remplacer :
```ada
  TICKS                                 : CALENDAR.TIME               := CALENDAR.CLOCK;  --| COMPTE DU NOMBRE DE 100 IEMES DE SECONDE
  DOUBLE_TIME                           : DURATION                    := 0.3;
  CARET_INTERVAL                        : DURATION                    := 0.3;
  ATTENTE_AU_REPOS                      : DURATION                    := 1.0 / 60.0;  --| ATTENTE MAXIMALE DE GET_NEXT_EVENT SUR FILE VIDE (UN TOP DU MAC PLUS)
  LIEU_DE_LA_SOURIS                     : DRAW.POINT                  := (320, 240);
```
Bloc à insérer :
```ada

  DOUBLE_TIME                           : DURATION                    := 0.3;
  CARET_INTERVAL                        : DURATION                    := 0.3;
```


Le bouton, les genres que la file porte, le masque par défaut (à la place de `BUTTON_WAS_ON`, du masque commun et de `RECYCLABLES`) :

`src/impl_sys/kalinda-events-impl.adb`, lignes 95–105 de ton commit. **Ancre :** `BUTTON_WAS_ON, BUTTON_IS_ON : BOOLEAN := FALSE;`

Bloc à remplacer :
```ada
  BUTTON_WAS_ON, BUTTON_IS_ON           : BOOLEAN := FALSE;  --| INDICATEURS DE L'ETAT DU BOUTON DE SOURIS

  SYS_EVT_MASK                          : EVENT_MASK                  := (MOUSE_DOWN .. KEY_DOWN => TRUE,  --| MASQUE SYSTEME DES EVENEMENTS
                                                                          KEY_UP => FALSE,
                                                                          AUTO_KEY .. NULL_EVENT => TRUE);  --| EVENEMENTS PASSES PAR DEFAUT

  RECYCLABLES                           : constant EVENT_MASK:= (MOUSE_MOVE => TRUE,
                                                                 AUTO_KEY   => TRUE,
                                                                 MOUSE_DOWN .. MOUSE_UP   => FALSE,
                                                                 KEY_DOWN   .. KEY_UP     => FALSE,
                                                                 DISK_EVENT .. NULL_EVENT => FALSE);
```
Bloc à insérer :
```ada
  BOUTON_ENFONCE                        : BOOLEAN                     := FALSE;  --| LOT 6M : SUIT LES MOUSE_DOWN ET MOUSE_UP
                                                             --| POSTES, MASQUES OU NON (BUTTON ETAIT
                                                             --| TOUJOURS FAUX : PERSONNE NE LE TENAIT)

  FILE_PORTABLE                         : constant EVENT_MASK         := ( MOUSE_DOWN .. DISK_EVENT => TRUE,  --| LOT 6M : CE QUE POST_EVENT MET DANS LA
                                                                           EN_ARRIERE_PLAN .. OPEN_EVENT => FALSE,  --| FILE ; LES AUTRES GENRES SONT FABRIQUES
                                                                           DYN_EVENT => TRUE,  --| PAR GET_NEXT_EVENT POUR UN PROGRAMME
                                                                           NULL_EVENT => FALSE );
  MASQUE_PAR_DEFAUT                     : constant EVENT_MASK         := ( MOUSE_DOWN .. KEY_DOWN => TRUE,  --| TOUT SAUF KEY_UP, COMME LE MACINTOSH
                                                                           KEY_UP => FALSE,
                                                                           AUTO_KEY .. NULL_EVENT => TRUE );
```


Trois fonctions nouvelles, avant `FREE_OLDEST` : l'état des touches, le masque d'un programme, le masque qui filtre un événement :

`src/impl_sys/kalinda-events-impl.adb`, ligne 148 de ton commit. **Ancre :** `----------- (le trait avant FREE_OLDEST)`

Bloc à remplacer :
```ada
                                        -----------
```
Bloc à insérer :
```ada
                                        -----------
          function                      ETAT_DES_MODIFICATIONS        return MODIFIERS is  --| LOT 6M : L'ETAT DES TOUCHES DE
                                                             --| MODIFICATION, DONNE PAR LE PILOTE CLAVIER
  M       : MODIFIERS;                                       --| (ACTIVATION N'EST VRAI QUE DANS UN
begin                                                        --| EVENEMENT D'ACTIVATION)
  M := KEYBOARD_DRVR.KEYBOARD_MODIFIERS;
  M( ACTIVATION ) := FALSE;
  return M;
exception
  when others => return ( others => FALSE );
end       ETAT_DES_MODIFICATIONS;

                                        ----------
          function                      MASQUE_DE                     ( T :NOYAU.TSK ) return EVENT_MASK is  --| LOT 6M : LE MASQUE DU PROGRAMME T (SES
                                                             --| GLOBALES ; CELLES DU SYSTEME POUR NO_TSK)
  A       : constant SYSTEM.ADDRESS           := NOYAU.GADR( T );
begin
  if SYSTEM."="( A, SYSTEM.NULL_ADDRESS ) then
    return MASQUE_PAR_DEFAUT;
  end if;
  return GLOBALES.GLOBS( A ).all.MASQUE_EVENEMENTS;
end       MASQUE_DE;

                                        -----------
          function                      MASQUE_POUR                   ( T :EVENT_TYPE ) return EVENT_MASK is  --| LOT 6M : LE MASQUE QUI FILTRE UN
begin                                                        --| EVENEMENT POSTE : CELUI DU PROGRAMME AU
  if T in MOUSE_DOWN .. AUTO_KEY then                        --| PREMIER PLAN POUR LA SOURIS ET LE
    return MASQUE_DE( GLOBALES.INTERACTIVE_TSK );            --| CLAVIER, CELUI DU BUREAU POUR LES
  elsif T = DISK_EVENT then                                  --| DISQUES, CELUI DU PROGRAMME QUI POSTE
    return MASQUE_DE( GLOBALES.FINDER_TSK );                 --| POUR DYN_EVENT (IL ETAIT COMMUN A TOUS)
  else
    return MASQUE_DE( NOYAU.CUR_TSK );
  end if;
end       MASQUE_POUR;

                                        -----------
```


L'événement nul de `RETIRE_OU_DISPO_SYSTEME` :

`src/impl_sys/kalinda-events-impl.adb`, ligne 178 de ton commit. **Ancre :** `NIL_EVENT : constant EVENT_RECORD := (NULL_EVENT, 0, null, CALENDAR.CLOCK, GET_MOUSE, GLOB`

Bloc à remplacer :
```ada
  NIL_EVENT         : constant EVENT_RECORD       := (NULL_EVENT, 0, null, CALENDAR.CLOCK, GET_MOUSE, GLOBALES.CUR_MODIFIERS);
```
Bloc à insérer :
```ada
  NIL_EVENT         : constant EVENT_RECORD       := (NULL_EVENT, 0, null, CALENDAR.CLOCK, GET_MOUSE, ETAT_DES_MODIFICATIONS);
```


`POST_EVENT`, dont le corps est récrit (l'en-tête ne change pas) :

`src/impl_sys/kalinda-events-impl.adb`, lignes 225–296 de ton commit (72 lignes, voir le patch). **Ancre :** `begin (celui de POST_EVENT, sous son en-tête ; les déclarations nouvelles se mettent avant lui)`

Bloc à insérer à la place :
```ada
  MODIFS        : constant MODIFIERS          := ETAT_DES_MODIFICATIONS;  --| LOT 6M : L'ETAT DES TOUCHES AU MOMENT OU
  PRIS          : BOOLEAN                     := FALSE;      --| L'EVENEMENT EST POSTE (IL N'ETAIT JAMAIS
begin                                                        --| TENU : LES EQUIVALENTS CLAVIER DES MENUS
  if T = MOUSE_DOWN then                                     --| NE MARCHAIENT PAS)
    BOUTON_ENFONCE := TRUE;
  elsif T = MOUSE_UP then
    BOUTON_ENFONCE := FALSE;
  end if;
  GLOBALES.CUR_MODIFIERS := MODIFS;                          --| LU PAR DRAG_WINDOW ET TE_KEY
  if not ( T / FILE_PORTABLE ) or else not ( T / MASQUE_POUR( T ) ) then  --| LOT 6M : UN GENRE QUE LA FILE NE PORTE
    return;                                                  --| PAS, OU QUE LE MASQUE DU PROGRAMME QUI
  end if;                                                    --| LE RECEVRA REFUSE, N'EST PAS POSTE
  EXCLUSIVITE.DEBUT;
  PRIS := TRUE;
  declare
    ME          : EVT                         := FREE_EVT;   --| PRENDRE UN ELEMENT LIBRE
  begin
    if ME /= NO_EVT then
      FREE_EVT := EVB( FREE_EVT ).NEXT;
    else                                                     --| LA FILE EST PLEINE : LE PLUS ANCIEN
      declare                                                --| MOUSE_MOVE OU AUTO_KEY EST RECYCLE, SINON
        PREC    : EVT                         := NO_EVT;     --| LE PLUS ANCIEN EVENEMENT (LOT 6M : LE
      begin                                                  --| NOUVEAU ETAIT PERDU, UN MOUSE_UP AUSSI)
        ME := OLDEST;
        while ME /= NO_EVT loop
          exit when EVB( ME ).EV.WHAT = MOUSE_MOVE or else EVB( ME ).EV.WHAT = AUTO_KEY;
          PREC := ME;
          ME := EVB( ME ).NEXT;
        end loop;
        if ME = NO_EVT then
          ME := OLDEST;
          PREC := NO_EVT;
        end if;
        if PREC /= NO_EVT then
          EVB( PREC ).NEXT := EVB( ME ).NEXT;
        else
          OLDEST := EVB( ME ).NEXT;
        end if;
        if RECENT = ME then
          RECENT := PREC;
        end if;
      end;
    end if;

    if RECENT /= NO_EVT then                                 --| CHAINER EN FIN DE FILE
      EVB( RECENT ).NEXT := ME;
    end if;
    RECENT := ME;
    if OLDEST = NO_EVT then
      OLDEST := ME;
    end if;
    EVB( ME ) := ( NEXT => NO_EVT,
                   EV   => ( WHAT    => T,
                             VALUE   => VAL,
                             MESSAGE => MESSAGE,
                             TIME    => CALENDAR.CLOCK,
                             WHERE   => GET_MOUSE,
                             MODIF   => MODIFS ) );
  end;
  EXCLUSIVITE.FIN_POSTAGE;                                   --| RENDRE LE VERROU ET REVEILLER UN
                                                             --| GET_NEXT_EVENT EN ATTENTE
exception
  when others =>                                             --| NE JAMAIS GARDER LE VERROU SUR EXCEPTION
    if PRIS then EXCLUSIVITE.FIN; end if;
```


`SET_EVENT_MASK` :

`src/impl_sys/kalinda-events-impl.adb`, lignes 372–375 de ton commit. **Ancre :** `procedure SET_EVENT_MASK ( M :EVENT_MASK ) is`

Bloc à remplacer :
```ada
          procedure                     SET_EVENT_MASK                ( M :EVENT_MASK ) is
begin
  SYS_EVT_MASK := M;

```
Bloc à insérer :
```ada
          procedure                     SET_EVENT_MASK                ( M :EVENT_MASK ) is  --| LOT 6M : LE MASQUE DU PROGRAMME QUI
                                                             --| APPELLE (IL ETAIT COMMUN A TOUS : CELUI
  A       : constant SYSTEM.ADDRESS           := NOYAU.GADR( NOYAU.CUR_TSK );  --| D'UNE APPLICATION VALAIT POUR LE BUREAU,
begin                                                        --| ET LE BUREAU EFFACAIT CELUI DES AUTRES)
  if SYSTEM."/="( A, SYSTEM.NULL_ADDRESS ) then
    GLOBALES.GLOBS( A ).all.MASQUE_EVENEMENTS := M;
  end if;
```


Dans `RETIRE_OU_DISPO_APPLICATION`, l'état des touches pris une fois, et le bit d'activation propre à l'événement :

`src/impl_sys/kalinda-events-impl.adb`, ligne 394 de ton commit. **Ancre :** `NIL_EVENT : constant EVENT_RECORD := (NULL_EVENT, 0, null, CALENDAR.CLOCK, PT, GLOBALES.CU`

Bloc à remplacer :
```ada
  NIL_EVENT         : constant EVENT_RECORD       := (NULL_EVENT, 0, null, CALENDAR.CLOCK, PT, GLOBALES.CUR_MODIFIERS);  --| INITIALISE AVEC UN WHAT = NULL_EVENT
```
Bloc à insérer :
```ada
  MODIFS            : constant MODIFIERS          := ETAT_DES_MODIFICATIONS;  --| LOT 6M : L'ETAT DES TOUCHES (ACTIVATION
  ACTIVE            : MODIFIERS                   := MODIFS;  --| N'EST POSE QUE DANS L'EVENEMENT ; IL
  NIL_EVENT         : constant EVENT_RECORD       := (NULL_EVENT, 0, null, CALENDAR.CLOCK, PT, MODIFS);  --| RESTAIT DANS LA GLOBALE, ET DANS TOUS
                                                             --| LES EVENEMENTS SUIVANTS)
```


`src/impl_sys/kalinda-events-impl.adb`, ligne 402 de ton commit. **Ancre :** `E := ( EN_ARRIERE_PLAN, 0, null, T, PT, CUR_MODIFIERS );`

Bloc à remplacer :
```ada
      E := ( EN_ARRIERE_PLAN, 0, null, T, PT, CUR_MODIFIERS );
```
Bloc à insérer :
```ada
      E := ( EN_ARRIERE_PLAN, 0, null, T, PT, MODIFS );
```


`src/impl_sys/kalinda-events-impl.adb`, ligne 408 de ton commit. **Ancre :** `E := ( EN_AVANT_PLAN, 0, null, T, PT, CUR_MODIFIERS );`

Bloc à remplacer :
```ada
      E := ( EN_AVANT_PLAN, 0, null, T, PT, CUR_MODIFIERS );
```
Bloc à insérer :
```ada
      E := ( EN_AVANT_PLAN, 0, null, T, PT, MODIFS );
```


`src/impl_sys/kalinda-events-impl.adb`, ligne 416 de ton commit. **Ancre :** `E := ( STOP_EVENT, 0, null, T, PT, CUR_MODIFIERS );`

Bloc à remplacer :
```ada
      E := ( STOP_EVENT, 0, null, T, PT, CUR_MODIFIERS );    --| MULTIFINDER FAISAIT A L'ARRET), ET DES
```
Bloc à insérer :
```ada
      E := ( STOP_EVENT, 0, null, T, PT, MODIFS );           --| MULTIFINDER FAISAIT A L'ARRET), ET DES
```


`src/impl_sys/kalinda-events-impl.adb`, ligne 422 de ton commit. **Ancre :** `E := ( OPEN_EVENT, 0, null, T, PT, CUR_MODIFIERS );`

Bloc à remplacer :
```ada
      E := ( OPEN_EVENT, 0, null, T, PT, CUR_MODIFIERS );
```
Bloc à insérer :
```ada
      E := ( OPEN_EVENT, 0, null, T, PT, MODIFS );
```


`src/impl_sys/kalinda-events-impl.adb`, ligne 435 de ton commit. **Ancre :** `CUR_MODIFIERS( ACTIVATION ) := FALSE;`

Bloc à remplacer :
```ada
      CUR_MODIFIERS( ACTIVATION ) := FALSE;                  --| INDIQUER UNE DESACTIVATION
```
Bloc à insérer :
```ada
      ACTIVE( ACTIVATION ) := FALSE;                         --| INDIQUER UNE DESACTIVATION
```


`src/impl_sys/kalinda-events-impl.adb`, ligne 442 de ton commit. **Ancre :** `MODIF => CUR_MODIFIERS`

Bloc à remplacer :
```ada
                    MODIF     => CUR_MODIFIERS
```
Bloc à insérer :
```ada
                    MODIF     => ACTIVE
```


`src/impl_sys/kalinda-events-impl.adb`, ligne 453 de ton commit. **Ancre :** `CUR_MODIFIERS( ACTIVATION ) := TRUE;`

Bloc à remplacer :
```ada
      CUR_MODIFIERS( ACTIVATION ) := TRUE;                   --| INDIQUER UNE ACTIVATION
```
Bloc à insérer :
```ada
      ACTIVE( ACTIVATION ) := TRUE;                          --| INDIQUER UNE ACTIVATION
```


`src/impl_sys/kalinda-events-impl.adb`, ligne 460 de ton commit. **Ancre :** `MODIF => CUR_MODIFIERS`

Bloc à remplacer :
```ada
                    MODIF     => CUR_MODIFIERS
```
Bloc à insérer :
```ada
                    MODIF     => ACTIVE
```


Le `MOUSE_MOVE` de `WAIT_NEXT_EVENT` :

`src/impl_sys/kalinda-events-impl.adb`, ligne 584 de ton commit. **Ancre :** `E := ( MOUSE_MOVE, 0, null, CALENDAR.CLOCK, P, GLOBALES.CUR_MODIFIERS );`

Bloc à remplacer :
```ada
          E := ( MOUSE_MOVE, 0, null, CALENDAR.CLOCK, P, GLOBALES.CUR_MODIFIERS );
```
Bloc à insérer :
```ada
          E := ( MOUSE_MOVE, 0, null, CALENDAR.CLOCK, P, ETAT_DES_MODIFICATIONS );
```


`BUTTON`, `STILL_DOWN`, `WAIT_MOUSE_UP`, `GET_KEYS` :

`src/impl_sys/kalinda-events-impl.adb`, lignes 622–625 de ton commit. **Ancre :** `function BUTTON return BOOLEAN is`

Bloc à remplacer :
```ada
          function            BUTTON                        return BOOLEAN is

begin
  return BUTTON_IS_ON;
```
Bloc à insérer :
```ada
          function            BUTTON                        return BOOLEAN is  --| LOT 6M : LE BOUTON, D'APRES LES
begin                                                        --| MOUSE_DOWN ET MOUSE_UP POSTES
  return BOUTON_ENFONCE;
```


`src/impl_sys/kalinda-events-impl.adb`, lignes 630–636 de ton commit. **Ancre :** `function STILL_DOWN return BOOLEAN is`

Bloc à remplacer :
```ada
          function            STILL_DOWN                    return BOOLEAN is

  E       : EVENT_RECORD;
begin
  OS_EVENT_AVAIL( NONE+MOUSE_UP, E );                        --| EXAMINER S'IL Y A UNE REMONTEE DE BOUTON DE SOURIS
  return E.WHAT = NULL_EVENT;                                --| S'IL N'Y EN A PAS C'EST QUE LE BOUTON EST TOUJOURS ENFONCE

```
Bloc à insérer :
```ada
          function            STILL_DOWN                    return BOOLEAN is  --| LOT 6M : LE BOUTON EST ENFONCE ET AUCUN
                                                             --| MOUSE_DOWN NI MOUSE_UP N'ATTEND (INSIDE
  E       : EVENT_RECORD;                                    --| MACINTOSH I-259). SEULE L'ABSENCE D'UN
begin                                                        --| MOUSE_UP ETAIT REGARDEE : PERDU, MASQUE OU
  if not BOUTON_ENFONCE then                                 --| PRIS AILLEURS, LE BOUTON RESTAIT
    return FALSE;                                            --| "ENFONCE" ET LES BOUCLES DE GLISSEMENT
  end if;                                                    --| NE FINISSAIENT PAS
  OS_EVENT_AVAIL( NONE + MOUSE_DOWN + MOUSE_UP, E );
  return E.WHAT = NULL_EVENT;
```


`src/impl_sys/kalinda-events-impl.adb`, lignes 641–652 de ton commit. **Ancre :** `function WAIT_MOUSE_UP return BOOLEAN is`

Bloc à remplacer :
```ada
          function            WAIT_MOUSE_UP                 return BOOLEAN is

  E       : EVENT_RECORD;
  FOUND   : BOOLEAN;
begin
  OS_EVENT_AVAIL( NONE+MOUSE_UP, E );                        --| EXAMINER S'IL Y A UNE REMONTEE DE BOUTON DE SOURIS
  FOUND := (E.WHAT /= NULL_EVENT);
  if FOUND then                                              --| S'IL Y A UN RELACHE DE BOUTON SOURIS
    GET_OS_EVENT( NONE+MOUSE_UP, E );                        --| LE RETIRER
  end if;
  return not FOUND;                                          --| PAS DE REMONTEE TROUVEE, WAIT_MOUSE_UP TRUE

```
Bloc à insérer :
```ada
          function            WAIT_MOUSE_UP                 return BOOLEAN is  --| LOT 6M : COMME STILL_DOWN ; SINON LE
                                                             --| MOUSE_UP QUI ATTEND EST RETIRE
  E       : EVENT_RECORD;
begin
  if STILL_DOWN then
    return TRUE;
  end if;
  GET_OS_EVENT( NONE + MOUSE_UP, E );
  return FALSE;
```


`src/impl_sys/kalinda-events-impl.adb`, lignes 664–666 de ton commit. **Ancre :** `procedure GET_KEYS ( THE_KEYS :out KEY_MAP ) is`

Bloc à remplacer :
```ada
          procedure           GET_KEYS                      ( THE_KEYS :out KEY_MAP ) is
begin
  THE_KEYS := (others => FALSE);                             --| DEVRAIT REFLETER L'ETAT DU CLAVIER (TRUE SI TOUCHE ENFONCEE
```
Bloc à insérer :
```ada
          procedure           GET_KEYS                      ( THE_KEYS :out KEY_MAP ) is  --| LOT 6M : LA CARTE TENUE PAR LE PILOTE
                                                             --| CLAVIER (CODES DE TOUCHE X11 ; ELLE
  CARTE   : KEY_MAP                           := ( others => FALSE );  --| ETAIT TOUJOURS VIDE)
begin
  KALINDA.DEVICES.STATUS_DRIVER( KEYBOARD_DRVR.KEYBOARD_PERIPHERAL, CARTE'ADDRESS );
  THE_KEYS := CARTE;
exception
  when others => THE_KEYS := ( others => FALSE );
```


### `src/impl_sys/kalinda-menus-impl.adb` : `MENU_KEY`

`src/impl_sys/kalinda-menus-impl.adb`, ligne 1093 de ton commit. **Ancre :** `NOLI : LINE_ID := 0;`

Bloc à remplacer :
```ada
    NOLI            : LINE_ID           := 0;                --| NUMERO DE LIGNE DE MENU (INITIALEMENT LIGNE TITRE)
```
Bloc à insérer :
```ada
    NOLI            : LINE_ID           := 0;                --| NUMERO DE LIGNE DE MENU (INITIALEMENT LIGNE TITRE)
                                                             --| LOT 6M :
    function  CAPITALE ( C :CHAR ) return CHAR is            --| UNE LETTRE, SANS LA CASSE (Commande-n
    begin                                                    --| EST Commande-N, COMME SUR LE MACINTOSH)
      if C in 'a' .. 'z' then
        return CHAR'VAL( CHAR'POS( C ) - 32 );
      end if;
      return C;
    end CAPITALE;
```


`src/impl_sys/kalinda-menus-impl.adb`, ligne 1104 de ton commit. **Ancre :** `IC := IC + L + 1;`

Bloc à remplacer :
```ada
      IC := IC + L + 1;                                      --| LONGUEUR DE LA CHAINE TITRE ET PASSER AU DELA
```
Bloc à insérer :
```ada
      IC := IC + L + 1;                                      --| LONGUEUR DE LA CHAINE TITRE ET PASSER AU DELA
      NOLI := 0;                                             --| LOT 6M : LES LIGNES SE COMPTENT DANS CHAQUE MENU (LE COMPTE CONTINUAIT D'UN MENU A L'AUTRE)
```


`src/impl_sys/kalinda-menus-impl.adb`, ligne 1110 de ton commit. **Ancre :** `if M.all.all.T( IC + L + 2 ) = CH then`

Bloc à remplacer :
```ada
        if M.all.all.T( IC + L + 2 ) = CH then               --| EQUIVALENT CLAVIER CORRESPONDANT AU CARACTERE PASSE
```
Bloc à insérer :
```ada
        if CAPITALE( M.all.all.T( IC + L + 2 ) ) = CAPITALE( CH ) then  --| EQUIVALENT CLAVIER CORRESPONDANT AU CARACTERE PASSE
```


`src/impl_sys/kalinda-menus-impl.adb`, ligne 1138 de ton commit. **Ancre :** `end loop TRAITEMENU;`

Bloc à remplacer :
```ada
  end loop TRAITEMENU;
```
Bloc à insérer :
```ada
  end loop TRAITEMENU;
  if NOM = 0 then                                            --| LOT 6M : RIEN TROUVE, (0, 0)
    NOLI := 0;
  end if;
```


### `src/api/kalinda.ads` : les commentaires de `EVENTS`

`src/api/kalinda.ads`, ligne 654 de ton commit. **Ancre :** `MODIF : MODIFIERS;`

Bloc à remplacer :
```ada
                                          MODIF   : MODIFIERS;
```
Bloc à insérer :
```ada
                                          MODIF   : MODIFIERS;  --| LOT 6M : LES TOUCHES AU MOMENT OU L'EVENEMENT EST POSTE ; ACTIVATION : DANS UN ACTIVATE_EVENT SEULEMENT
```


`src/api/kalinda.ads`, lignes 670–677 de ton commit. **Ancre :** `function GET_MOUSE return DRAW.POINT;`

Bloc à remplacer :
```ada
  function  GET_MOUSE                                                                     return DRAW.POINT;
  function  BUTTON                                                                        return BOOLEAN;
  function  STILL_DOWN                                                                    return BOOLEAN;
  function  WAIT_MOUSE_UP                                                                 return BOOLEAN;

                    --  READING THE KEYBOARD AND KEYPAD

  procedure GET_KEYS                    ( THE_KEYS :out KEY_MAP );
```
Bloc à insérer :
```ada
  function  GET_MOUSE                                                                     return DRAW.POINT;  --| EN COORDONNEES GLOBALES (LE MACINTOSH REND DES COORDONNEES LOCALES AU PORT)
  function  BUTTON                                                                        return BOOLEAN;  --| LOT 6M : D'APRES LES MOUSE_DOWN ET MOUSE_UP POSTES
  function  STILL_DOWN                                                                    return BOOLEAN;  --| LOT 6M : BOUTON ENFONCE ET AUCUN MOUSE_DOWN NI MOUSE_UP EN ATTENTE
  function  WAIT_MOUSE_UP                                                                 return BOOLEAN;  --| LOT 6M : COMME STILL_DOWN ; SINON RETIRE LE MOUSE_UP EN ATTENTE

                    --  READING THE KEYBOARD AND KEYPAD

  procedure GET_KEYS                    ( THE_KEYS :out KEY_MAP );  --| LOT 6M : LES TOUCHES TENUES, PAR LEUR CODE X11 (CELUI DE VALUE / 256)
```


`src/api/kalinda.ads`, lignes 694–698 de ton commit. **Ancre :** `procedure POST_EVENT ( T :EVENT_TYPE; VAL :LONG; MESSAGE :MEMORY.HDL );`

Bloc à remplacer :
```ada
  procedure POST_EVENT                  ( T :EVENT_TYPE; VAL :LONG; MESSAGE :MEMORY.HDL );
  procedure FLUSH_EVENTS                ( FLUSH_MASK, STOP_MASK :EVENT_MASK );
  procedure GET_OS_EVENT                ( M :EVENT_MASK; E :out EVENT_RECORD );
  procedure OS_EVENT_AVAIL              ( M :EVENT_MASK; E :out EVENT_RECORD );
  procedure SET_EVENT_MASK              ( M :EVENT_MASK );
```
Bloc à insérer :
```ada
  procedure POST_EVENT                  ( T :EVENT_TYPE; VAL :LONG; MESSAGE :MEMORY.HDL );  --| LOT 6M : SOURIS, CLAVIER, DISK_EVENT, DYN_EVENT ; FILE PLEINE : LE PLUS ANCIEN MOUSE_MOVE OU AUTO_KEY, SINON LE PLUS ANCIEN, EST PERDU
  procedure FLUSH_EVENTS                ( FLUSH_MASK, STOP_MASK :EVENT_MASK );
  procedure GET_OS_EVENT                ( M :EVENT_MASK; E :out EVENT_RECORD );
  procedure OS_EVENT_AVAIL              ( M :EVENT_MASK; E :out EVENT_RECORD );
  procedure SET_EVENT_MASK              ( M :EVENT_MASK );   --| LOT 6M : LE MASQUE DU PROGRAMME QUI APPELLE (SOURIS ET CLAVIER QUAND IL EST DEVANT)
```


### Le banc, le scénario et le guide

Dans le patch, premier commit :
- `src/essais/banc_evenements.ad[sb]`, `src/essais/essai_evenements.adb`, `scripts/essai_evenements.sh` : le banc (nouveau) ;
- `src/essais/eprouvette_corps.adb` : la commande `MASQ` ; `src/essais/banc_chargeur.adb` : la scène 19 ; `scripts/essai_chargeur.sh` : 19 scènes ;
- `src/essais/essai_texte.adb` : pour suivre un clic (`CLICK_LOOP`), le banc de `TEXT_EDIT` enfonce le bouton (il poste et retire un `MOUSE_DOWN`), comme après un vrai clic ; sans cela, `WAIT_MOUSE_UP`, qui regarde maintenant le bouton, rendait faux tout de suite ;
- `scripts/essai_x11.sh` : la fonction `touche` et le scénario `commandes` (42 scénarios) ;
- `.gitignore` : `essai_evenements_x86_64_X11`.

Second commit : `doc/KALINDA_APPLICATIONS.md` gagne un paragraphe « Événements » (Commande est `ALT`, `MENU_KEY`, `MODIF`, `VALUE` et `GET_KEYS`, coordonnées globales, `WAIT_MOUSE_UP`, le masque de l'application, `POST_EVENT`, la file).

La suite : `KALINDA_LOT_6M_BANC.md`.
