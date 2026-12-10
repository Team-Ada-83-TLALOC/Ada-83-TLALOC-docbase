# KALINDA — Lot 6t : le banc, les mutations, l'avant et l'après, la régression, les points à valider

Suite de `KALINDA_LOT_6T.md`.

## 6t.5 Le banc

`scripts/essai_noyau.sh [NB_GRAINES] [OPERATIONS] [PREMIERE] [SCENE]` (par défaut 10, 300, 1, 0 pour toutes les scènes ; −N : toutes sauf la scène N) construit le banc (`src/essais/essai_noyau.adb`, le corps dans `banc_noyau.adb`) et le lance une fois par graine sous Xvfb (`:70`, ou `KALINDA_ECRAN`). La sortie est dans `/tmp/essai_noyau.txt` (ou `KALINDA_SORTIE`). Dix graines prennent moins d'une minute.

Le banc tient la place du Bureau. Il déclare et rend des tâches, leur donne des globales prises dans une réserve à lui (quarante blocs), change la tâche courante, et tient **un modèle** : les tâches en service avec leurs globales, la tâche courante, et les numéros **rendus** qui n'ont pas été redonnés depuis. Après chaque opération, `CONTROLE` compare `NOYAU` au modèle :
- `CUR_TSK` est la tâche courante du modèle ;
- `GADR` de chaque tâche en service rend ses globales ;
- les tâches en service sont toutes différentes, aucune n'est nulle ni celle du Bureau ;
- `GADR( NO_TSK )` donne les globales du système ;
- `GADR` de chaque numéro rendu lève une exception ;
- `GADR` du Bureau donne toujours les siennes.

**L'adaptateur.** Le banc appelle `NOYAU` par quatre routines à lui, `DECLARE_TACHE`, `REND_TACHE`, `DEMARRE` et `GLOBALES_DU_BUREAU`, et une constante, `CAPACITE`. Dans le commit du banc elles parlent au noyau du lot 6s : une tâche y est déclarée dans un programme (`NEW_PROG` puis `DECLARE_TSK`), rendue avec lui, la capacité est de 8 (les blocs programmes libres), et les globales du Bureau sont posées par `SET_GADR`. Dans le commit du lot, elles appellent `DECLARE_TSK( G )`, `DISPOSE_TSK( T )` et `GO( CODE, GLOBS )`, la capacité est de 30, et `GLOBALES_DU_BUREAU` ne fait rien. Le reste du banc est le même des deux côtés.

Les six scènes :

1. **Au démarrage.** Avant `GO` : `CUR_TSK` nulle, `GADR( NO_TSK )` non nulle. Dans le Bureau, dès son premier pas : `GADR` de sa tâche rend les globales données à `GO`. Un second `GO` n'appelle pas son code et ne change rien.
2. **Déclarer et rendre.** Une déclaration sans globales (refusée) ; la table remplie, une déclaration de trop (refusée) ; toutes les tâches rendues dans le désordre (les paires, puis les impaires en descendant) ; la table remplie une seconde fois.
3. **Les refus.** La tâche nulle donnée à `DISPOSE_TSK` (rien) et à `SET_CUR_TSK` (une exception). Une tâche rendue : son `GADR` et `SET_CUR_TSK` lèvent une exception, la tâche courante ne change pas ; puis un second `DISPOSE_TSK` suivi de deux déclarations, qui doivent donner deux tâches différentes. Enfin `DISPOSE_TSK` de la tâche courante (celle du Bureau) : une exception, et rien n'est rendu. C'est le dernier pas : sur un noyau qui la rend, la suite n'a plus de sens.
4. **Le jeton.** `JETON.RENDRE` puis `JETON.PRENDRE( T )` : `T` devient courante, avec ses globales ; la rendre tant qu'elle l'est lève une exception, une autre est rendue ; le jeton revient au Bureau, et elle peut alors être rendue.
5. **Au hasard contre le modèle** : 300 opérations tirées parmi la déclaration (une fois sur huit sans globales), `DISPOSE_TSK` d'une tâche en service, d'une tâche rendue ou nulle, de celle du Bureau quand il est courant, `SET_CUR_TSK` d'une tâche en service, du Bureau, d'une tâche rendue, de la tâche nulle.
6. **Le Toolbox suit la tâche courante.** Une tâche devient courante : `DRAW.GET_PORT` lit le port de ses globales, `SET_PORT` y écrit et ne touche ni celui du Bureau ni celui des globales du système. Le Bureau retrouve son port.

### Avant et après

Le relevé du lot 6s est fait scène par scène, graine 1, 300 opérations.

| | Scène | Lot 6s | Les sortes d'échec |
|---|---|---|---|
| 1 | Au démarrage | **1 échec** | DES SON PREMIER PAS, GADR DU BUREAU N'EST PAS LES GLOBALES DONNEES A GO |
| 2 | Déclarer et rendre | **45 échecs** | UNE TACHE EST DECLAREE SANS GLOBALES<br>GADR D'UNE TACHE RENDUE NE LEVE PAS D'EXCEPTION |
| 3 | Les refus | **11 échecs** | GADR D'UNE TACHE RENDUE NE LEVE PAS D'EXCEPTION<br>SET\_CUR\_TSK D'UNE TACHE RENDUE NE LEVE PAS D'EXCEPTION<br>SET\_CUR\_TSK D'UNE TACHE RENDUE CHANGE LA TACHE COURANTE<br>APRES DEUX DISPOSE\_TSK DE LA MEME TACHE, DEUX DECLARATIONS RENDENT LA MEME TACHE<br>GADR D'UNE TACHE EN SERVICE N'EST PAS SES GLOBALES<br>DEUX TACHES EN SERVICE ONT LE MEME NUMERO<br>DISPOSE\_TSK DE LA TACHE COURANTE NE LEVE PAS D'EXCEPTION<br>DISPOSE\_TSK DE LA TACHE COURANTE CHANGE SON PARAMETRE<br>APRES DISPOSE\_TSK DE LA TACHE COURANTE, UNE DECLARATION REND LA TACHE DU BUREAU |
| 4 | Le jeton | **6 échecs** | DISPOSE\_TSK DE LA TACHE COURANTE NE LEVE PAS D'EXCEPTION<br>LE PARAMETRE EST CHANGE PAR UN DISPOSE\_TSK REFUSE (TACHE COURANTE)<br>GADR D'UNE TACHE RENDUE NE LEVE PAS D'EXCEPTION |
| 5 | Au hasard contre le modèle | **60 échecs** | UNE TACHE EST DECLAREE SANS GLOBALES<br>DISPOSE\_TSK DU BUREAU COURANT N'EST PAS REFUSE PAR UNE EXCEPTION<br>GADR DU BUREAU N'EST PLUS SES GLOBALES<br>UNE TACHE EN SERVICE EST NULLE OU CELLE DU BUREAU<br>DISPOSE\_TSK DE LA TACHE COURANTE NE LEVE PAS D'EXCEPTION<br>LE PARAMETRE EST CHANGE PAR UN DISPOSE\_TSK REFUSE (TACHE COURANTE)<br>GADR D'UNE TACHE EN SERVICE N'EST PAS SES GLOBALES<br>DEUX TACHES EN SERVICE ONT LE MEME NUMERO |
| 6 | Le Toolbox suit la tâche courante | **1 échec** | GADR D'UNE TACHE RENDUE NE LEVE PAS D'EXCEPTION |

Toutes les scènes finissent. L'échec le plus fréquent est « `GADR` d'une tâche rendue ne lève pas d'exception » : le noyau du lot 6s rend l'ancienne adresse, et le contrôle le redit pour chaque numéro rendu ; la dernière colonne donne une fois chaque sorte d'échec. La scène 6 ne montre rien de plus : son seul échec est ce même contrôle, à la fin. Dans la scène 5, « une tâche en service est nulle ou celle du Bureau », « deux tâches en service ont le même numéro » et « `GADR` du Bureau n'est plus ses globales » viennent après une double libération ou la libération de la tâche courante : la liste libre du noyau du lot 6s n'est plus juste, et il donne le bloc du Bureau à une autre tâche.

Depuis le lot 6t : **0 échec sur 10 graines de 300 opérations**.

### Les bancs voisins

Sur le lot (`tools/voisins6t.sh`), tous sans échec :

| Banc | Joué | Pourquoi |
|---|---|---|
| `essai_chargeur.sh` | les 20 scènes | c'est `SEGMENT_LOADER` qui déclare et rend les tâches ; la scène 16 lance quarante programmes : si une tâche n'était pas rendue, la table serait pleine au trente et unième (mutation S2) |
| `essai_evenements.sh` | 2 graines de 2000 opérations | le jeton est rendu et repris dans `GET_NEXT_EVENT` |
| `essai_fenetres.sh` | 2 graines de 300 opérations | le propriétaire d'une fenêtre est une tâche |
| `essai_menus.sh` | 2 graines de 150 opérations | la barre des menus est dans les globales de la tâche |
| `essai_dialogues.sh` | 1 graine de 300 opérations, toutes les scènes | les dialogues ouverts sont dans les globales |
| `essai_controles.sh` | 2 graines de 150 opérations | |
| `essai_texte.sh` | 2 graines de 300 opérations | le texte actif est dans les globales |
| `essai_outils.sh` | 2 graines de 300 opérations | |
| `essai_pilotes.sh` | 3 graines de 300 opérations | le banc du lot 6s |
| `essai_ressources.sh` | 3 graines de 600 opérations | `RESOURCES` lit `GADR` dix-sept fois |
| `essai_fichiers.sh` | 3 graines de 600 opérations | le dossier courant est dans les globales |
| `essai_catalogue.sh` | 64 puis 11 contrôles | deux sessions sur un même volume |

Huit de ces bancs appellent `NOYAU.GO` : ils lui donnent maintenant leurs globales et ne font plus `SET_GADR`. Aucun ne lève `NO_TSK_GIVEN` : rien, dans ce qu'ils exercent, ne se sert d'une tâche rendue.

## 6t.6 Les mutations

`tools/mutations6t.py` remet un défaut à la fois dans une copie du dépôt et joue le banc ; une mutation est **vue** si le banc échoue (un arrêt du banc, « pas de bilan », compte). Chacune est jouée contre la scène qui doit la voir, une graine de 150 opérations. Les mutations N sont dans `kalinda-noyau-impl.adb`, les A dans le corps de saut, les S dans `SEGMENT_LOADER` et sont jouées par le banc du chargeur.

| Mutation | Vue | Premier échec |
|---|---|---|
| N1 EN\_SERVICE ne regarde pas la fiche | oui | SET\_CUR\_TSK D'UNE TACHE RENDUE NE LEVE PAS D'EXCEPTION |
| N2 un second GO repart | oui | UN SECOND GO APPELLE SON CODE |
| N3 GO ne note pas qu'il est parti | oui | UN SECOND GO APPELLE SON CODE |
| N4 GO ne rend pas courante la tache du Bureau | oui | DANS LE BUREAU, CUR\_TSK EST NO\_TSK |
| N5 GO n'appelle pas le code | oui | PAS DE BILAN (ARRET, BOUCLE SANS FIN OU EXCEPTION NON RATTRAPEE) |
| N6 DECLARE\_TSK ne sort pas la fiche de la liste libre | oui | TABLE REMPLIE : GADR DU BUREAU N'EST PLUS SES GLOBALES |
| N7 DECLARE\_TSK ne met pas la fiche en service | oui | : ECHEC EXCEPTION NON RATTRAPEE (VOIR LE MESSAGE QUI SUIT) |
| N8 DECLARE\_TSK ne range pas les globales | oui | : ECHEC EXCEPTION NON RATTRAPEE (VOIR LE MESSAGE QUI SUIT) |
| N9 DECLARE\_TSK accepte une tache sans globales | oui | SANS GLOBALES : UNE TACHE EST DECLAREE SANS GLOBALES |
| N10 DISPOSE\_TSK d'une tache rendue ne remet pas NO\_TSK | oui | DISPOSE\_TSK D'UNE TACHE RENDUE NE REMET PAS SON PARAMETRE A NO\_TSK |
| N11 DISPOSE\_TSK rend deux fois la meme fiche (comme avant) | oui | APRES DEUX DISPOSE\_TSK DE LA MEME TACHE, DEUX DECLARATIONS RENDENT LA MEME TACHE |
| N12 DISPOSE\_TSK rend la tache courante | oui | DISPOSE\_TSK DE LA TACHE COURANTE NE LEVE PAS D'EXCEPTION |
| N13 DISPOSE\_TSK refuse la tache courante sans le signaler | oui | DISPOSE\_TSK DE LA TACHE COURANTE NE LEVE PAS D'EXCEPTION |
| N14 DISPOSE\_TSK ne rechaine pas la fiche | oui | SECOND REMPLISSAGE : DECLARATION REFUSEE DANS UNE TABLE QUI A DE LA PLACE |
| N15 DISPOSE\_TSK laisse la fiche en service | oui | GADR D'UNE TACHE RENDUE NE LEVE PAS D'EXCEPTION |
| N16 DISPOSE\_TSK garde les globales dans la fiche rendue (GADR ne les lit pas) | **non** |  |
| N17 DISPOSE\_TSK ne remet pas son parametre a NO\_TSK | oui | RENDRE : DISPOSE\_TSK NE REMET PAS SON PARAMETRE A NO\_TSK |
| N18 DISPOSE\_TSK perd la liste libre | oui | SECOND REMPLISSAGE : DECLARATION REFUSEE DANS UNE TABLE QUI A DE LA PLACE |
| N19 CUR\_TSK rend NO\_TSK | oui | DANS LE BUREAU, CUR\_TSK EST NO\_TSK |
| N20 SET\_CUR\_TSK accepte une tache rendue | oui | SET\_CUR\_TSK D'UNE TACHE RENDUE NE LEVE PAS D'EXCEPTION |
| N21 SET\_CUR\_TSK accepte la tache nulle | oui | SET\_CUR\_TSK( NO\_TSK ) NE LEVE PAS D'EXCEPTION |
| N22 SET\_CUR\_TSK refuse sans le signaler | oui | SET\_CUR\_TSK( NO\_TSK ) NE LEVE PAS D'EXCEPTION |
| N23 SET\_CUR\_TSK ne fait rien | oui | JETON A LA PREMIERE : CUR\_TSK N'EST PAS LA TACHE COURANTE DU MODELE |
| N24 GADR d'une tache rendue rend les globales du systeme sans le signaler | oui | GADR D'UNE TACHE RENDUE NE LEVE PAS D'EXCEPTION |
| N25 GADR lit la fiche d'une tache rendue | oui | GADR D'UNE TACHE RENDUE NE LEVE PAS D'EXCEPTION |
| N26 GADR rend toujours les globales du systeme | oui | DES SON PREMIER PAS, GADR DU BUREAU N'EST PAS LES GLOBALES DONNEES A GO |
| N27 GADR ne connait pas NO\_TSK | oui | PAS DE BILAN (ARRET, BOUCLE SANS FIN OU EXCEPTION NON RATTRAPEE) |
| N28 une fiche de moins dans la liste libre | oui | TABLE REMPLIE : DECLARATION REFUSEE DANS UNE TABLE QUI A DE LA PLACE |
| N29 la liste libre commence a la deuxieme fiche | oui | TABLE REMPLIE : DECLARATION REFUSEE DANS UNE TABLE QUI A DE LA PLACE |
| N30 la liste libre boucle sur la premiere fiche | oui | TABLE REMPLIE : DECLARATION REFUSEE DANS UNE TABLE QUI A DE LA PLACE |
| N31 GO sans globales ne signale rien (le banc ne peut pas l'essayer : GO ne sert qu'une fois) | **non** |  |
| A1 le saut de CUR\_TSK va a DECLARE\_TSK | oui | PAS DE BILAN (ARRET, BOUCLE SANS FIN OU EXCEPTION NON RATTRAPEE) |
| A2 le saut de SET\_CUR\_TSK va a GADR | oui | JETON A LA PREMIERE : CUR\_TSK N'EST PAS LA TACHE COURANTE DU MODELE |
| A3 le saut de DISPOSE\_TSK va a SET\_CUR\_TSK | oui | RENDRE : DISPOSE\_TSK NE REMET PAS SON PARAMETRE A NO\_TSK |
| S1 LAUNCH declare la tache sans ses globales | oui | LAUNCH( Eprouvette A ) REND NOT\_ENOUGH\_MEMORY |
| S2 GET\_EXITED ne rend pas la tache | oui | LAUNCH( Eprouvette E ) REND NOT\_ENOUGH\_MEMORY |
| S3 RENONCE ne rend pas la tache | **non** |  |

**34 mutations sur 37 sont vues.**

**N16 n'est pas vue parce qu'elle est équivalente** : garder l'adresse des globales dans une fiche rendue ne change rien, puisque `GADR` refuse une fiche qui n'est pas en service avant de la lire, et que `DECLARE_TSK` la récrit.

**N31 n'est pas vue parce que le banc ne peut pas l'essayer** : `GO` ne sert qu'une fois, et le banc l'a déjà appelé, avec des globales, pour exister. Un `GO` sans globales qui ne signalerait rien laisserait simplement le Bureau sans lancement ; la ligne est lue, pas essayée.

**S3 n'est pas vue et n'est pas équivalente** : si `RENONCE` ne rendait pas la tâche d'un lancement abandonné après sa déclaration, une fiche serait perdue à chaque abandon de cette sorte. Le banc du chargeur n'abandonne pas trente lancements à cet endroit ; il verrait la fuite à la trente et unième tâche. Le code de `RENONCE` n'a pas changé à cet endroit depuis le lot 6k.

Trois mutations arrêtent le banc au lieu de donner un échec (N5, N27, A1) : sans Bureau lancé, ou avec un appel qui lève une exception avant `GO`, le banc ne rend pas son bilan, et le script le dit.

N11 remet le défaut le plus grave d'avant le lot (la fiche rendue deux fois) : la scène 3 le voit aux deux déclarations qui suivent. N13, N22 et N24 remettent les refus silencieux de la première livraison : le banc les voit tous les trois.

## 6t.7 La régression

La base du lot est le lot 6s plus le banc de `NOYAU`, qui ne touche pas au système : sa régression n'a pas été rejouée. Les captures du lot sont comparées à celles de la régression du lot 6s, jouée la veille sur le même clone (`tools/compare6t.sh`). Sur le lot : `regression.sh` (les 46 scénarios), puis `persistances.sh` (les six persistances et le catalogue).

- **Les 46 scénarios passent** : 43 restent vivants, `arret`, `barres` et `refus` finissent sur le code 0 avec un volume et des fichiers de ressources cohérents. Les consoles n'ont aucune exception du Bureau ; les deux `CONSTRAINT_ERROR_RAISED` sont celles que Bonjour déclenche exprès (`application`, `multiprogramme`).
- **`NO_TSK_GIVEN` n'est levée nulle part** dans les 46 scénarios, les persistances, le catalogue et les douze bancs voisins : maintenant qu'une tâche rendue est signalée au lieu d'être servie par les globales du système, cela montre que rien, dans ce qui est exercé, ne se servait d'une tâche rendue.
- **Les six persistances** laissent un volume cohérent ; **le catalogue** : 64 puis 11 contrôles réussis.
- **386 captures comparées à celles du lot 6s, 43 différentes**, aucune par le lot : 29 par le cadran de l'Horloge (`multiprogramme`, `barres`, `accessoires`), 14 par les fenêtres d'informations (`infos`, `application`, `liasse`, `lancements`, `commandes` : l'heure des dates, et la taille du fichier de Bonjour, recompilé).
- **Douze scénarios lancent des programmes** (`application`, `liasse`, `multiprogramme`, `barres`, `accessoires`, `fichiers`, `dossiers`, `liste`, `occupe`, `refus`, `lancements`, `controles`) : c'est là que `SEGMENT_LOADER` déclare et rend les tâches par les nouvelles routines, et que le jeton change la tâche courante.

**Une réserve du lot 6s est levée en passant.** J'avais écrit que je n'avais pas vérifié qu'un scénario capture le « Remplacer ? » de Standard File : `fichiers/14_remplacer.png` le montre, avec son icône. Cette capture est identique au point près sur le lot 6r, le lot 6s et le lot 6t.

Le patch a été appliqué sur une copie neuve du lot 6s (`git worktree`, `git apply`) : l'arbre obtenu est identique à celui de la branche `lot6t`. `git apply` ne donne aucun avertissement.

## 6t.8 Points à valider

1. **`TSK` est le programme** (ses globales, ses fenêtres, partagées par ses tâches Ada) ; le nom reste, le renommage en `PROG` est pour un lot à part. Il n'y a plus de second niveau (un bloc programme au-dessus des tâches).
2. **Un programme a ses globales dès sa déclaration** : `GO( CODE, GLOBS )`, `DECLARE_TSK` refuse l'adresse nulle (`NO_TSK`), `SET_GADR` n'existe plus. Les globales d'un programme ne changent donc plus d'adresse pendant sa vie.
3. **`NO_TSK_GIVEN`** est levée par `GADR` d'une tâche rendue, `SET_CUR_TSK` d'une tâche nulle ou rendue, `DISPOSE_TSK` de la tâche courante, `GO` sans globales. Une application ne la rattrape pas par son nom (lot 6j) ; elle ne peut la provoquer qu'en appelant elle-même ces routines du système.
4. **`GADR( NO_TSK )` rend les globales du système**, comme avant le lot : c'est le contexte des appels faits avant `GO`. Il ne lève pas d'exception.
5. **`DISPOSE_TSK` d'une tâche nulle ou déjà rendue ne fait rien** et remet son paramètre à `NO_TSK` : le seul refus silencieux.
6. **Un second `GO` ne fait rien.** Quand le code du Bureau revient, sa tâche reste déclarée et courante.
7. **La table de sauts est renumérotée** (0 à 5) : les applications sont à reconstruire.
8. **Les globales du système** gardent leurs valeurs d'avant (`MEM_SIZE` de 128 Ko, `STK_SIZE` de 32 Ko, qui ne correspondent à rien de réel).
9. **`ASM_CODE`** : la commutation est retirée ; `SEMA` et `REMA` restent sans appelant ; le `pragma ADA_95` est passé de `SWITCH` à `SEMA`.
10. **Le champ `INFOAPPLITACHE`** est retiré des globales (ni lu ni écrit ; dis-moi si tu préfères le garder).
11. **La table garde 31 fiches** : à réduire plus tard.
12. **L'IDE est retiré du dépôt** : cinq fichiers et une ligne du `.gitignore`.
13. **Le banc passe par un adaptateur** (quatre routines), pour se construire sur le lot 6s comme sur le lot 6t.
14. **`MENUS` garde un contrôle devenu inutile** (`GADR( T ) /= NULL_ADDRESS`).

## Outils

`outils_claude_6u.tar.gz` contient `/home/claude/tools` : le banc, ses deux adaptateurs et les corps écrits en blancs (`de6t/banc_noyau.adb`, `adaptateur_base.adb`, `adaptateur_lot.adb`, `noyau_corps.adb`, `spec_noyau.txt`, `noyau_saut.txt`, `fix_docs.py`), `pose6t.sh` et `fix6t.py` qui les posent, `rejoue6t.sh`, `avant6t.sh`, `voisins6t.sh`, `mutations6t.py`, `compare6t.sh`, `persistances.sh`, les modèles de ces textes et `doc6t.sh`, les relevés dans `docs6t/`. `LISEZMOI.md` les décrit.
