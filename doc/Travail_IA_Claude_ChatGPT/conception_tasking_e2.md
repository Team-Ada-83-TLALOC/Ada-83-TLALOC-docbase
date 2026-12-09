# Tasking, expanseur — lot E2 : tâches simples

Note de réalisation. Fait suite à `conception_tasking_expanseur.md` et à `conception_tasking_e1.md`.
Référence : l'état livré au lot E1 (sur `a8582f9`).

## 1. Ce que fait le lot

Un vrai programme Ada 83 à tâches se compile et s'exécute, sans `with TASKING` :

- type tâche et tâche simple, déclarés dans un bloc, un sous-programme ou un corps de tâche ;
- objets d'un type tâche ; tâche en paramètre d'un sous-programme ;
- corps de tâche ; activation au `begin` ; échec d'activation (`TASKING_ERROR`) ;
- blocs et sous-programmes maîtres, quittés par la fin, `exit`, `goto`, `return` ou une exception ;
- appel d'entrée et `accept`, paramètres de tous modes et de tous types ; accept sans corps ; `return` dans un
  accept ; exception du corps d'un accept reçue par l'appelant ;
- attributs `'CALLABLE`, `'TERMINATED`, `'COUNT`.

Six des onze `TROU` sont tombés (`delay` au lot E1, puis `CODE_TASK_DECL`, `CODE_TASK_BODY`, `CODE_ENTRY_CALL`,
`CODE_ACCEPT` ici, et le `TROU` des attributs). Restent, pour E3 : attente sélective et ses alternatives,
appels conditionnel et temporisé, `terminate`, `abort`.

**Refusés pour l'instant, par un `TROU` qui nomme le lot** : familles d'entrées (E3) ; tâche déclarée dans un
paquetage, objet composé de tâches, allocateur de tâche, corps de tâche séparé (E4).

## 2. Un nouveau module : `expander-taches.adb`

Paquetage `TACHES`, interne à `EXPANDER` comme `INSTRUCTIONS` ou `STRUCTURES` ; sa spécification est dans
`expander.adb`, avant le corps de `EXPRESSIONS`. Toute l'expansion des tâches y est ; le reste de l'expanseur
ne reçoit que des points d'accroche (32 blocs, la plupart d'une à trois lignes). Ajouté à `comp_TLALOC` et à
`make_TLALOC`.

## 3. Représentation

**Objet tâche.** Une `TASKING.TACHE`, un mot. `CODI.EST_ACCES` rend vrai pour `DN_TASK_SPEC` : chargement,
rangement, passage en paramètre suivent le chemin des accès, sans autre retouche.

**Patron.** À la déclaration du type tâche (ou de la tâche simple) `N`, dans son cadre :

```
VAR N__patron_disp, Q
VAR N__patron__dat, STANDARD.TASKING._PATRON_DE_TACHE.size
```

un vrai `TASKING.PATRON_DE_TACHE`, rempli champ par champ avec les déplacements symboliques de la LLIR de
`TASKING` (`…_PATRON_DE_TACHE.CORPS`, `.ENTREES`, `.PRIORITE`, `.TAILLE`). Le champ `CORPS` vaut 0 jusqu'à
l'élaboration du corps de tâche.

**Noyau : l'adresse du corps est lue à l'activation.** `CREER_TACHE` garde l'adresse du patron ; `ACTIVER` y lit
`CORPS`. Une tâche déclarée avant son corps dans la même partie déclarative est donc correcte (c'est le cas
ordinaire). Corps non élaboré à l'activation : la tâche est terminée, `PROGRAM_ERROR` chez qui active
(LRM 3.9).

**Corps de tâche.** Deux procédures sans paramètre, au niveau de la déclaration plus un :

```
PRO _N                 le corps : CODE_BLOCK_BODY, comme un sous-programme
PRO _N__tache          l'enveloppe, point d'entrée de la tâche :
	<contexte de reprise>
	CALL  _N
	<dépilement> ; BRA fin
  dispatch:	CALL TASKING.EXCEPTION_NON_TRAITEE
  fin:		CALL TASKING.ACHEVER
LSPA _N__tache ; SIA patron.CORPS          élaboration du corps
```

Le nom `_N` (type tâche) ou `N` (tâche simple) est celui que `REGIONS_PATH` donne à la région des déclarations
du corps : les chemins des variables locales tombent juste. L'enveloppe est une sœur du corps, dans le même
environnement statique ; une exception de la partie déclarative du corps lui arrive, et le noyau y reconnaît
l'échec d'activation. `FIN_D_ACTIVATION (TRUE)` est émis par `CODE_BLOCK_BODY` après la partie déclarative.

## 4. Régions, activation, maîtres

`CODE_BLOCK_BODY` appelle `TACHES.OUVRIR_REGION` avant la partie déclarative, `ACTIVER_REGION` après,
`FERMER_REGION` à la fin.

- **Liste d'activation** : un `TASKING.LISTE_D_ACTIVATION` caché dans le cadre, créé à la première tâche de la
  région ; `ACTIVER` au `begin` si la liste existe.
- **Maître** : bloc ou sous-programme dont la partie déclarative déclare un objet tâche. `ENTRER_MAITRE`, puis
  un contexte de reprise propre au maître, empilé **sous** celui des traite-exceptions du bloc et couvrant
  aussi la partie déclarative. Fin normale : dépilement, `QUITTER_MAITRE`. Exception : `QUITTER_MAITRE`, puis
  l'exception est relancée.
- **`return`, `exit`, `goto`** : une table `CODI.MAITRE_AT`, jumelle de `HANDLER_CTX_AT`, consultée aux mêmes
  endroits (cinq sites, plus la photo des goto en avant) ; chaque maître traversé reçoit dépilement et
  `QUITTER_MAITRE`.
- Le corps d'une tâche n'est pas émis comme maître : `ACHEVER` attend ses dépendantes.

## 5. Rendez-vous

### 5.1 Appel d'entrée

`CODE_ENTRY_CALL` empile la valeur de la tâche, puis passe par `CODE_PROCEDURE_CALL` : empilement des
paramètres, temporaires de copie, contrôles, recopies au retour sont ceux d'un appel de procédure. À la place
du `CALL` :

```
namespace APPEL__n
ELB  L+1                 cadre vide : sa base est le sommet de la zone des paramètres
	LVA  L+1, 0          PARAMETRES
	LI   <numéro>        ENTREE
	LQ   L+1, -8(n+1)    T, sous les n paramètres
	CALL TASKING.APPELER
	UNLINKR L+1
endPRO
	DROP × (n+1)         ce qu'un appelé rend par RTD
```

Aucune opération nouvelle de la LLIR : c'est `LINK` qui donne l'adresse du sommet de pile.

### 5.2 Accept

```
	LVA L, acc__n ; LI <numéro> ; CALL TASKING.ACCEPTER
	LIQ L, acc__n, -8k   pour k = n .. 1 : les cellules de l'appelant, recopiées
namespace ACCEPT__n
PRMS / PRM <formel>_ofs … / endPRMS
ELB  L+1
	<contexte de reprise>
	<corps>
  fin:		BRA suite
  dispatch:	CALL TASKING.FIN_DE_RENDEZ_VOUS_EN_EXCEPTION ; l'exception est relancée
  suite:	UNLINKR L+1
endPRO
	DROP × n
	CALL TASKING.FIN_DE_RENDEZ_VOUS
```

**Écart par rapport à la note de conception (§ 4.3)**, qui prévoyait des formels « objets indirects » : les
formels sont ici de vrais paramètres d'un cadre. Les cellules de l'appelant (valeur pour un `in` scalaire,
adresse sinon) sont recopiées sur la pile du serveur, sous un cadre dont les `PRM` sont ceux de l'entrée. Tout
le code d'accès aux paramètres formels sert tel quel, tableaux non contraints compris, et aucun de ses sites
n'est retouché. Coût : un niveau de display par accept, comme un bloc.

`return` dans un accept : les blocs traversés sont refermés, puis saut à `fin`.

## 6. Autres points

- **Numéro d'entrée** : rang dans la spécification de tâche.
- **Attributs** : aiguillés avant `CODE_ATTRIBUTE` ; `APPELABLE`, `TERMINEE`, `NOMBRE_D_APPELANTS`.
- **`MAKE`** : le relevé des sources note le besoin de `TASKING` quand le source emploie les tâches
  (`idl-src_phase.adb`, trois lignes) ; la limite signalée au lot E1 est levée.
- **Priorité** : 5 pour toutes les tâches, taille par défaut ; `pragma PRIORITY` et `'STORAGE_SIZE` au lot E3.

## 7. Témoin

`vtaches1.ada`, en vrai Ada 83 : tampon, producteur et consommateur ; paramètres `in`, `out`, `in out`
scalaires, record, chaîne non contrainte ; accept sans corps ; `return` direct et dans un bloc d'un accept ;
exception d'accept chez l'appelant ; `'COUNT`, `'CALLABLE`, `'TERMINATED` ; maîtres quittés par la fin, `exit`,
`return`, exception ; tâche dans une tâche ; échec d'activation.

Les témoins « déjà expansés » `taches1` à `taches7`, `points1`, `fin1` restent la recette du noyau.

## 8. Recette

| Contrôle | Résultat |
|---|---|
| Point fixe T2 = T3 | 12 750 904 octets (lot E1 : 12 578 488) |
| Mêmes sources, deux compilateurs | T_a = T_b = T2 |
| `./T2.exe < make_TLALOC` | identique à T2 |
| `MAKE` d'un programme à tâches, bibliothèque vide | le noyau est compilé, le programme s'exécute |
| ACVC C, T1 et T2 | 1 886 PASSED, identique test par test au lot E1 ; T2 = T1 |
| ACVC A | 116, identique |
| ACVC B | 1 153 + 27, identique test par test |
| Témoins, T1 et T2 | 207 / 217 (206 / 216, plus `vtaches1`) |

Les 284 tests C et 23 tests A de tasking restent hors campagne jusqu'au lot E5.

## 9. Suite : lot E3

Attente sélective (gardes, `delay`, `else`, `terminate`), appels conditionnel et temporisé, `abort`, familles
d'entrées, `pragma PRIORITY`, `'STORAGE_SIZE`. Témoins : `taches4` à `taches7` récrits en vrai Ada.
