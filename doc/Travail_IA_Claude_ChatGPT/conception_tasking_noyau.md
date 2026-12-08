# Tasking, étape 2 : le noyau (note de conception)

*8 décembre 2026. Suite de `claude/conception_tasking_etape1.md` (lot T1, appliqué par l'utilisateur ; dépôt à `4e0b71d`). Rien n'est codé. Sources : thèse de J.-P. Rosen, chapitres IV et V ; LRM chapitre 9 et 11.5 ; `LLIR_hardware_support_V8`.*

## 1. Périmètre

Le noyau est le corps du paquetage `TASKING` : tout ce qui fait vivre les tâches, écrit en Ada 83 sur la seule primitive `BASCULER` du lot T1. L'expanseur n'est pas touché à cette étape : le noyau est essayé par des programmes écrits « déjà expansés », c'est-à-dire de l'Ada séquentiel avec des appels explicites au noyau, comme l'expanseur en produira.

Conçu pour N processeurs, mis au point avec un seul. Les endroits où N compte sont marqués **[N]** et réunis au § 9.

## 2. Vocabulaire

| Terme | Sens |
|---|---|
| point froid | la tâche attend : son statut dit pourquoi |
| point chaud | exécutable, dans une file, aucun processeur ne l'a |
| point pris | un processeur l'exécute |
| statut | posé par la tâche elle-même quand elle se refroidit |
| événement | posé par celle qui la réchauffe : pourquoi elle repart |

## 3. Le bloc de contrôle d'une tâche

La valeur d'un objet tâche est un accès à ce bloc (8 octets).

| Groupe | Champs |
|---|---|
| exécution | `POINT` (contexte et bloc mémoire, lot T1) ; `STATUT` ; `EVENEMENT` ; `SUIVANT` (file chaude ou file d'une entrée) |
| priorité | `PRIORITE` (du type, LRM 9.8) ; `PRIORITE_COURANTE` (relevée pendant un rendez-vous) |
| attente multiple | `ATTENDUS` : nombre d'événements encore attendus (activation des filles, terminaison des dépendantes) |
| famille | `MAITRE` (tâche) et `NIVEAU_MAITRE` (construction maîtresse dans cette tâche) ; `FRERE` ; `FILLES` ; `NON_TERMINEES` (dépendantes ni terminées ni terminables) ; `PROFONDEUR` (constructions maîtresses ouvertes) |
| entrées | table par indice absolu d'entrée : premier et dernier appelant, drapeau « ouverte » et numéro de l'alternative |
| rendez-vous, côté serveur | `SERVIS` : pile des appelants en cours de service (des `accept` peuvent s'emboîter) |
| rendez-vous, côté appelant | `SERVEUR`, `ENTREE`, `PARAMETRES` (adresse du bloc construit par l'appelant), `EXCEPTION_RECUE` |
| horloge | `ECHEANCE`, `SUIVANT_HORLOGE` |
| avortement | `A_AVORTER` **[N]** |

Statuts, ceux de Rosen : `ACTIVE`, `EN_ACTIVATION`, `APPELANTE`, `APPELANTE_TEMPORISEE`, `EN_SELECTION`, `EN_SELECTION_TERMINATE`, `TERMINABLE`, `ACHEVEE`, `TERMINEE`, `ANORMALE`.

Événements : `AUCUN`, `ACTIVATION_FAITE`, `ACTIVATION_ECHOUEE`, `APPEL_RECU`, `FIN_DE_RENDEZ_VOUS`, `EXCEPTION_DE_RENDEZ_VOUS`, `ERREUR_DE_TACHE`, `ECHEANCE_ATTEINTE`, `ORDRE_DE_TERMINER`, `DEPENDANTES_FINIES`.

## 4. Ordonnancement

- **Files chaudes** : une par priorité (`SYSTEM.PRIORITY`, 0 à 10), premier arrivé, premier servi.
- **`REFROIDIR (statut, délai)`**, le `WAIT` de Rosen : seul endroit où une tâche quitte son point. Elle choisit la tâche chaude la plus prioritaire et fait `BASCULER`.
- **`RECHAUFFER (tâche, événement)`**, le `SIGNAL` : met la tâche dans sa file. **`RECHAUFFER_AU_DERNIER`**, le `MULTI_SIGNAL` : décompte `ATTENDUS` et ne réchauffe qu'à zéro.
- **Préemption par priorité** (LRM 9.8) : si la tâche réchauffée est plus prioritaire que la tâche en cours, celle-ci cède la main à la sortie du noyau, en restant chaude et en tête de sa file.
- **Verrou** : `VERROUILLER` et `DEVERROUILLER`, emboîtables ; la cession de main est différée au dernier `DEVERROUILLER`. Avec un processeur, c'est un compteur **[N]**.
- **Aucune tâche chaude** :
  - s'il y a des échéances, le noyau boucle sur l'horloge jusqu'à la première (attente active, décision du lot T1) **[N]** ;
  - sinon c'est une étreinte fatale : message sur la sortie d'erreur et arrêt du programme (question 2).
- **Échéances** : chaîne triée par heure absolue, examinée à chaque passage par `REFROIDIR` et à chaque cession de main. Heure lue par `SYS_CLOCK_GETTIME`, comme `CALENDAR`.

## 5. Vie d'une tâche

### 5.1 Création et activation (LRM 9.3)

- `CREER_TACHE (patron, liste d'activation)` : alloue le bloc de contrôle, le point (bloc mémoire repris d'une liste de blocs libres de même taille, sinon `new`), chaîne la tâche à son maître et à la liste d'activation. Le patron, élaboré avec le type tâche, donne : adresse du corps, nombre d'entrées, priorité, taille.
- `ACTIVER (liste)`, au `begin` de la partie déclarative ou après un allocateur : réchauffe chaque tâche de la liste ; le créateur se refroidit jusqu'à la fin de toutes les activations, puis lève `TASKING_ERROR` si l'une a échoué.
- Une exception avant `ACTIVER` : les tâches créées et non activées deviennent terminées (LRM 9.3(4)), à la sortie du maître.

### 5.2 Le corps de tâche, tel que l'expanseur l'enveloppera

Le corps est une procédure sans paramètre, entrée directement par le point (c'est son adresse qui est dans le patron). L'enveloppe est **dans** cette procédure, et non dans une procédure du noyau qui l'appellerait : une procédure de niveau 1 du noyau remplacerait `DISPLAY[1]`, que le corps lit pour atteindre les variables de son créateur.

```ada
  procedure CORPS_DE_T is								-- niveau du corps de tache
  begin
    begin
      declare
	<declarations du corps>
      begin
	TASKING.ACTIVER( ... );								-- ses propres filles, s'il en declare
	TASKING.FIN_D_ACTIVATION( REUSSIE => TRUE );
	<instructions du corps>
      exception
	<traite-exceptions du corps>
      end;
    exception
      when others =>  TASKING.EXCEPTION_NON_TRAITEE;					-- echec d'activation si elle n'etait pas finie
    end;
    TASKING.ACHEVER;									-- attend ses dependantes, termine ; ne revient pas
  end CORPS_DE_T;
```

### 5.3 Maîtres et terminaison (LRM 9.4)

- `ENTRER_MAITRE` et `QUITTER_MAITRE`, émis seulement pour une construction qui peut avoir des dépendantes. Une dépendante garde sa tâche maîtresse et le rang de la construction ; pour une tâche allouée, c'est le rang relevé à l'élaboration du type accès.
- `QUITTER_MAITRE` : tant qu'une dépendante de ce rang n'est ni terminée ni terminable, la tâche se refroidit (`ACHEVEE` si c'est la fin de son corps). Quand toutes sont terminées ou terminables, elle envoie `ORDRE_DE_TERMINER` aux terminables et attend leur fin.
- **Alternative `terminate`** : l'algorithme de Rosen (ch. IV § 7.2). `NON_TERMINEES` nul rend la tâche `TERMINABLE` et décrémente le compteur de son maître, en remontant tant que les maîtres sont eux-mêmes en sélection avec `terminate` ; un appel d'entrée qui arrive défait ce chemin dans l'autre sens.
- **Bloc mémoire d'une tâche terminée** : une tâche ne peut pas rendre la pile sur laquelle elle s'exécute. Elle le note, et la tâche qui reprend la main le range dans la liste des blocs libres.
- **Le bloc de contrôle n'est pas rendu** : une fonction peut rendre une tâche locale terminée, et `T'TERMINATED` doit alors répondre. Sans `UNCHECKED_DEALLOCATION`, il reste alloué (une centaine d'octets et la table des entrées).

### 5.4 Avortement (LRM 9.10)

Algorithme de Rosen (ch. IV § 7.3) :

1. avorter les dépendantes ;
2. retirer la tâche de toutes ses chaînes (file chaude, file d'entrée, horloge) ;
3. `TASKING_ERROR` chez tous les appelants de `SERVIS` et des files d'entrées ;
4. si elle n'est pas cliente d'un rendez-vous en cours, et aucune dépendante non plus : terminée ; sinon `ANORMALE`, jusqu'à la fin de ce rendez-vous, où le maître anormal le plus lointain est ré-avorté.

Avec un processeur, la victime est toujours froide ou chaude, jamais prise, sauf si elle s'avorte elle-même. `A_AVORTER` est quand même posé et testé à chaque entrée dans le noyau : c'est ce qui servira quand la victime tourne sur un autre processeur **[N]**, et LRM 9.10 le permet (arrêt au prochain point de synchronisation).

## 6. Rendez-vous

Deux opérations, par les équivalences de Rosen (`accept` simple = sélection à une branche ; `else` = délai nul ; pas de délai = délai infini).

- **`APPELER (tâche, entrée, paramètres, délai, acceptée)`** : appel simple, conditionnel ou temporisé.
  - Serveur terminé, achevé ou anormal : `TASKING_ERROR`.
  - Serveur en sélection avec cette entrée ouverte : il est réchauffé avec `APPEL_RECU`. Sinon l'appelant entre dans la file de l'entrée. Dans les deux cas il se refroidit.
  - À son réveil, c'est le code de `APPELER`, dans le contexte de l'appelant, qui lève l'exception due : aucune exception n'est injectée dans une autre tâche.
- **`ATTENDRE_UN_APPEL (alternatives, délai, terminate, choisie, paramètres)`** : chaque alternative donne une entrée et sa garde déjà évaluée.
  - Un appelant attend sur une entrée ouverte : il est pris (le premier dans l'ordre des alternatives ; le langage laisse le choix libre).
  - Sinon la tâche ouvre ses entrées et se refroidit, avec l'échéance s'il y en a une.
  - Aucune alternative ouverte et pas de `else` : `PROGRAM_ERROR` (LRM 9.7.1).
- **`FIN_DE_RENDEZ_VOUS`** : dépile l'appelant de `SERVIS`, le réchauffe, rend sa priorité au serveur. Pendant le rendez-vous, le serveur a la plus haute des deux priorités (LRM 9.8).
- **Exception dans le corps d'`accept`** (LRM 11.5) : l'enveloppe de l'`accept` appelle `FIN_DE_RENDEZ_VOUS_EN_EXCEPTION`, qui la note pour l'appelant, puis la relève chez le serveur.
- **Attributs** : `APPELABLE`, `TERMINEE`, `NOMBRE_D_APPELANTS` (`'CALLABLE`, `'TERMINATED`, `'COUNT`).

Lever chez l'appelant une exception connue par son identité demande une petite procédure en code machine : ranger l'identité dans `EXCEPTIONS_CURRENT` et brancher sur le point de levée du run-time. `MACHINE_CODE` recevra pour cela un branchement vers une étiquette nommée du run-time, sur le modèle d'`ASM_OP_S` (à vérifier : que l'identité est bien la seule chose à ranger).

## 7. Partie visible prévue

```ada
  type TACHE		is private;								-- valeur d'un objet tache
  type LISTE_D_ACTIVATION	is private;
  type PATRON_DE_TACHE	is record
			  CORPS	: SYSTEM.ADDRESS;
			  ENTREES	: NATURAL;
			  PRIORITE	: SYSTEM.PRIORITY;
			  TAILLE	: NATURAL;
			end record;
  type ALTERNATIVE		is record
			  ENTREE	: NATURAL;
			  OUVERTE	: BOOLEAN;
			end record;
  type ALTERNATIVES		is array( POSITIVE range <> ) of ALTERNATIVE;
  SANS_FIN		:constant DURATION	:= DURATION'LAST;

  procedure CREER_TACHE	( T :out TACHE; PATRON :PATRON_DE_TACHE; LISTE :in out LISTE_D_ACTIVATION );
  procedure ACTIVER		( LISTE :in out LISTE_D_ACTIVATION );
  procedure FIN_D_ACTIVATION	( REUSSIE :BOOLEAN );
  procedure EXCEPTION_NON_TRAITEE;
  procedure ACHEVER;

  procedure ENTRER_MAITRE;
  procedure QUITTER_MAITRE;

  procedure APPELER		( T :TACHE; ENTREE :NATURAL; PARAMETRES :SYSTEM.ADDRESS;
			  DELAI :DURATION; ACCEPTEE :out BOOLEAN );
  procedure ATTENDRE_UN_APPEL	( CHOIX :ALTERNATIVES; DELAI :DURATION; TERMINATE :BOOLEAN;
			  CHOISIE :out NATURAL; PARAMETRES :out SYSTEM.ADDRESS );		-- CHOISIE = 0 : echeance
  procedure FIN_DE_RENDEZ_VOUS;
  procedure FIN_DE_RENDEZ_VOUS_EN_EXCEPTION;

  procedure ATTENDRE		( DELAI :DURATION );						-- delay
  procedure AVORTER		( T :TACHE );
  function  APPELABLE	( T :TACHE )				return BOOLEAN;
  function  TERMINEE		( T :TACHE )				return BOOLEAN;
  function  NOMBRE_D_APPELANTS	( ENTREE :NATURAL )			return NATURAL;
```

Les points (`POINT`, `CREER`, `BASCULER`) du lot T1 restent visibles, pour le témoin `points1`.

## 8. Découpage et essais

Le corps de `TASKING` aura quatre sous-unités (`separate`), pour rester lisible : ordonnancement et horloge ; vie des tâches ; rendez-vous ; avortement.

| Lot | Contenu | Témoins écrits « déjà expansés » |
|---|---|---|
| **N1** | blocs de contrôle, files chaudes, `REFROIDIR` / `RECHAUFFER`, création, activation, maîtres, terminaison simple, `delay`, appel d'entrée et `accept` simples, recyclage des blocs | producteur et consommateur ; tâches emboîtées et maîtres ; échec d'activation ; `delay` et ordre des réveils ; 10 000 tâches créées et terminées en boucle |
| **N2** | sélection complète (gardes, `else`, `delay`), appels conditionnels et temporisés, familles d'entrées, attributs, priorités et préemption | tampon borné à gardes ; appels temporisés des deux côtés ; `'COUNT` ; inversion de priorité en rendez-vous |
| **N3** | alternative `terminate`, avortement, exceptions en rendez-vous | arbre de serveurs à `terminate` ; avortement d'une cliente en rendez-vous, d'un serveur, d'une tâche à dépendantes ; `TASKING_ERROR` et exception propagée |

Critère de chaque lot : les témoins avec T1 et T2, par les deux chaînes ; campagnes, témoins et point fixe inchangés (TLALOC ne nomme pas `TASKING`).

## 9. Ce qui changera pour N processeurs

| Lieu | Un processeur | N processeurs |
|---|---|---|
| verrou du noyau | compteur | échange atomique |
| tâche courante | variable du noyau | par processeur |
| `REFROIDIR` | la tâche sortante choisit la suivante et bascule vers elle | le processeur passe d'abord sur son propre point, puis déclare le point sortant froid |
| aucune tâche chaude | boucle sur l'horloge | attente du système |
| avortement | victime jamais prise | `A_AVORTER`, testé à l'entrée du noyau (déjà en place) |
| cellule de sommet d'exception | niveau 0 | par processeur : à définir avec la spécification matérielle |
| tas | `R12` unique | une arène par processeur |

Le noyau n'atteint ces lieux que par six sous-programmes internes, pour que le passage à N ne touche pas le reste.

## 10. Questions

1. Le découpage en trois lots N1, N2, N3, chacun essayé par des témoins « déjà expansés » avant de toucher à l'expanseur : d'accord ?
2. Étreinte fatale (aucune tâche chaude, aucune échéance) : message et arrêt du programme, d'accord ?
3. Tâches des paquetages de bibliothèque à la fin du programme principal (LRM 9.4 laisse le choix) : les attendre (proposé), ou arrêter le programme ?
4. Noms : français comme ci-dessus, d'accord ?
