# Tasking, lot N2 : attente sélective, appels conditionnels et temporisés, priorités (blocs sur le lot N1)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `tasking.adb`

### type BLOC_DE_CONTROLE (priorité)

**Ancre**

```ada
  type BLOC_DE_CONTROLE	is record
			  PT		: POINT;
			  STATUT		: STATUT_DE_TACHE;
			  EVENEMENT	: EVENEMENT_DE_TACHE;					-- pourquoi elle a ete rechauffee
			  FROIDE		: BOOLEAN;						-- ni chaude ni prise
			  SUIVANT		: TACHE;							-- file chaude, ou file d'une entree
```

**Bloc à remplacer**

```ada
			  PRIORITE	: NATURAL;
```

**Bloc à insérer à la place**

```ada
			  PRIORITE	: NATURAL;						-- courante : relevee pendant un rendez-vous
			  PRIORITE_AVANT	: NATURAL;						-- appelant servi : celle du serveur avant le rendez-vous
```

### type BLOC_DE_CONTROLE (appel en file)

**Ancre**

```ada

			  NB_ENTREES	: NATURAL;
			  ENTREES		: ACCES_ENTREES;
			  SERVIS		: TACHE;							-- pile des appelants en cours de service
			  SERVI_SUIVANT	: TACHE;
			  PARAMETRES	: SYSTEM.ADDRESS;					-- bloc des parametres de l'appel en cours
```

**Bloc à insérer après l'ancre**

```ada
			  SERVEUR		: TACHE;							-- appelante en file : la tache et l'entree appelees
			  ENTREE_APPELEE	: NATURAL;
```

### variables du noyau

**Ancre**

```ada
  COURANTE		: TACHE;										-- [N] par processeur
  PREMIERE_CHAUDE	: FILES_CHAUDES;
  DERNIERE_CHAUDE	: FILES_CHAUDES;
  HORLOGE		: TACHE;										-- echeances, la plus proche en tete
  DEBUT		: CALENDAR.TIME;
  DEBUT_PRIS	: BOOLEAN	:= FALSE;
```

**Bloc à insérer après l'ancre**

```ada
  CEDER		: BOOLEAN	:= FALSE;									-- une tache plus prioritaire a ete rechauffee
```

### après METTRE_HORLOGE : files des entrées

**Ancre**

```ada
    T.EN_HORLOGE := TRUE;

  end	METTRE_HORLOGE;
	------------


```

**Bloc à insérer après l'ancre**

```ada
			-- 1.1 bis FILES DES ENTREES

			--------------
  procedure		METTRE_EN_FILE	( T :TACHE; ENTREE :POSITIVE; C :TACHE )			-- C en queue de la file de l'entree de T
  is			--------------
    E	: ACCES_ENTREES	:= T.ENTREES;
  begin
    C.SUIVANT        := null;
    C.SERVEUR        := T;
    C.ENTREE_APPELEE := ENTREE;
    if  E( ENTREE ).PREMIER = null  then
      E( ENTREE ).PREMIER := C;
    else
      E( ENTREE ).DERNIER.SUIVANT := C;
    end if;
    E( ENTREE ).DERNIER := C;

  end	METTRE_EN_FILE;
	--------------


			---------------
  procedure		RETIRER_DE_FILE	( C :TACHE )							-- C quitte la file ou elle attend
  is			---------------
    E		: ACCES_ENTREES	:= C.SERVEUR.ENTREES;
    N		: NATURAL		:= C.ENTREE_APPELEE;
    F, AVANT	: TACHE;
  begin
    F := E( N ).PREMIER;
    while  F /= C  loop
      AVANT := F;
      F     := F.SUIVANT;
    end loop;
    if  AVANT = null  then  E( N ).PREMIER := C.SUIVANT;  else  AVANT.SUIVANT := C.SUIVANT;  end if;
    if  E( N ).DERNIER = C  then
      E( N ).DERNIER := AVANT;
    end if;
    C.SUIVANT        := null;
    C.SERVEUR        := null;
    C.ENTREE_APPELEE := 0;

  end	RETIRER_DE_FILE;
	---------------


```

### RECHAUFFER

**Ancre**

```ada
  begin
    if  T.FROIDE  then
      T.FROIDE    := FALSE;
      T.EVENEMENT := EVENEMENT;
      RETIRER_HORLOGE( T );
      METTRE_CHAUDE( T );
```

**Bloc à insérer après l'ancre**

```ada
      if  T.PRIORITE > COURANTE.PRIORITE  then								-- LRM 9.8 : la tache courante cedera la main
        CEDER := TRUE;											-- a la sortie du noyau
      end if;
```

### REVEILLER_ECHEANCES

**Ancre**

```ada
    H	: DURATION;
  begin
    if  HORLOGE /= null  then
      H := HEURE;
      while  HORLOGE /= null  and then  HORLOGE.ECHEANCE <= H  loop
        T := HORLOGE;
```

**Bloc à insérer après l'ancre**

```ada
        if  T.STATUT = APPELANTE  then									-- appel temporise echu : il est annule
          RETIRER_DE_FILE( T );
        end if;
```

### PASSER_LA_MAIN

**Ancre**

```ada

			--------------
  procedure		PASSER_LA_MAIN								-- la tache courante est froide, ou deja dans
  is			--------------								-- une file chaude. [N] passage par le point
    SUIVANTE	: TACHE;									-- du processeur
  begin
```

**Bloc à insérer après l'ancre**

```ada
    CEDER := FALSE;
```

### ENTRER_NOYAU, SORTIR_NOYAU

**Ancre**

```ada

			------------
  procedure		ENTRER_NOYAU								-- [N] verrou ; lot N3 : avortement demande
  is			------------
  begin
    RENDRE_LES_POINTS;
```

**Bloc à remplacer**

```ada

  end	ENTRER_NOYAU;
	------------


```

**Bloc à insérer à la place**

```ada
    REVEILLER_ECHEANCES;

  end	ENTRER_NOYAU;
	------------


			------------
  procedure		SORTIR_NOYAU								-- [N] verrou. Cede la main si une tache plus
  is			------------								-- prioritaire est devenue chaude (LRM 9.8)
    MOI	: TACHE		:= COURANTE;
    R	: RANG_DE_PRIORITE	:= MOI.PRIORITE;
  begin
    if  CEDER  then
      MOI.SUIVANT := PREMIERE_CHAUDE( R );								-- reste chaude, en tete de sa file
      PREMIERE_CHAUDE( R ) := MOI;
      if  MOI.SUIVANT = null  then
        DERNIERE_CHAUDE( R ) := MOI;
      end if;
      PASSER_LA_MAIN;
    end if;

  end	SORTIR_NOYAU;
	------------


```

### CREER_TACHE

**Ancre**

```ada
    B.PT	      := P;
    B.STATUT      := NON_ACTIVEE;
    B.EVENEMENT   := AUCUN;
    B.FROIDE      := TRUE;
    B.SUIVANT     := null;
    B.PRIORITE    := PATRON.PRIORITE;
```

**Bloc à insérer après l'ancre**

```ada
    B.PRIORITE_AVANT := 0;
    B.SERVEUR     := null;
    B.ENTREE_APPELEE := 0;
```

### ACTIVER

**Ancre**

```ada
    end loop;

    if  MOI.ECHEC  then
      MOI.ECHEC := FALSE;
      raise TASKING_ERROR;										-- LRM 9.3(7)
    end if;
```

**Bloc à insérer après l'ancre**

```ada
    SORTIR_NOYAU;
```

### FIN_D_ACTIVATION

**Ancre**

```ada
      end if;
      A.ATTENDUS := A.ATTENDUS - 1;
      if  A.ATTENDUS = 0  then										-- le MULTI_SIGNAL de Rosen
        RECHAUFFER( A, ACTIVATIONS_FINIES );
      end if;
    end if;
```

**Bloc à insérer après l'ancre**

```ada
    SORTIR_NOYAU;
```

### QUITTER_MAITRE

**Ancre**

```ada
  procedure		QUITTER_MAITRE
  is			--------------
  begin
    ENTRER_NOYAU;
    ATTENDRE_DEPENDANTES( COURANTE.PROFONDEUR, ATTEND_DEPENDANTES );
    COURANTE.PROFONDEUR := COURANTE.PROFONDEUR - 1;
```

**Bloc à insérer après l'ancre**

```ada
    SORTIR_NOYAU;
```

### ACHEVER

**Ancre**

```ada
      C := E( I ).PREMIER;
      E( I ).PREMIER := null;
      E( I ).DERNIER := null;
      while  C /= null  loop
        S := C.SUIVANT;
        C.SUIVANT := null;
```

**Bloc à insérer après l'ancre**

```ada
        C.SERVEUR := null;
```

### section 1.5, rendez-vous (remplacée en entier)

**Ancre**

```ada
  end	ACHEVER;
	-------


			-- 1.5 RENDEZ-VOUS

```

**Bloc à remplacer**

```ada
			-------
  procedure		APPELER		( T		:TACHE;
				  ENTREE		:POSITIVE;
				  PARAMETRES	:SYSTEM.ADDRESS )
  is			-------
    MOI	: TACHE		:= COURANTE;
    E	: ACCES_ENTREES	:= T.ENTREES;
  begin
    ENTRER_NOYAU;
    if  T.STATUT = ACHEVEE  or else  T.STATUT = TERMINEE  then
      raise TASKING_ERROR;										-- LRM 9.5(16)
    end if;

    MOI.PARAMETRES := PARAMETRES;
    MOI.ERREUR     := FALSE;
    MOI.SUIVANT    := null;
    if  E( ENTREE ).PREMIER = null  then								-- en queue de la file de l'entree
      E( ENTREE ).PREMIER := MOI;
    else
      E( ENTREE ).DERNIER.SUIVANT := MOI;
    end if;
    E( ENTREE ).DERNIER := MOI;

    if  T.FROIDE  and then  T.STATUT = EN_SELECTION  and then  E( ENTREE ).OUVERTE  then
      RECHAUFFER( T, APPEL_RECU );
    end if;

    REFROIDIR( APPELANTE );										-- jusqu'a la fin du rendez-vous

    if  MOI.ERREUR  then
      MOI.ERREUR := FALSE;
      raise TASKING_ERROR;
    end if;

  end	APPELER;
	-------


			--------
  procedure		ACCEPTER		( ENTREE		:POSITIVE;
				  PARAMETRES	:out SYSTEM.ADDRESS )
  is			--------
    MOI	: TACHE		:= COURANTE;
    E	: ACCES_ENTREES	:= MOI.ENTREES;
    C	: TACHE;
  begin
    ENTRER_NOYAU;
    while  E( ENTREE ).PREMIER = null  loop
      E( ENTREE ).OUVERTE := TRUE;
      REFROIDIR( EN_SELECTION );
      E( ENTREE ).OUVERTE := FALSE;
    end loop;

    C := E( ENTREE ).PREMIER;										-- premier arrive, premier servi (LRM 9.5(15))
    E( ENTREE ).PREMIER := C.SUIVANT;
    if  C.SUIVANT = null  then
      E( ENTREE ).DERNIER := null;
    end if;
    C.SUIVANT       := null;
    C.SERVI_SUIVANT := MOI.SERVIS;									-- des accept peuvent s'emboiter
    MOI.SERVIS      := C;
    PARAMETRES      := C.PARAMETRES;

  end	ACCEPTER;
	--------


			------------------
  procedure		FIN_DE_RENDEZ_VOUS
  is			------------------
    MOI	: TACHE	:= COURANTE;
    C	: TACHE	:= MOI.SERVIS;
  begin
    ENTRER_NOYAU;
    MOI.SERVIS      := C.SERVI_SUIVANT;
    C.SERVI_SUIVANT := null;
    RECHAUFFER( C, FIN_DU_RENDEZ_VOUS );
```

**Bloc à insérer à la place**

```ada
			------------
  function		SERVEUR_PRET	( T :TACHE; ENTREE :POSITIVE )	return BOOLEAN		-- T attend, cette entree ouverte
  is			------------
    E	: ACCES_ENTREES	:= T.ENTREES;
  begin
    return  T.FROIDE  and then  T.STATUT = EN_SELECTION  and then  E( ENTREE ).OUVERTE;

  end	SERVEUR_PRET;
	------------


			-------
  procedure		PRENDRE		( ENTREE		:POSITIVE;				-- le serveur prend le premier appelant de l'entree
				  PARAMETRES	:out SYSTEM.ADDRESS )
  is			-------
    MOI	: TACHE		:= COURANTE;
    E	: ACCES_ENTREES	:= MOI.ENTREES;
    C	: TACHE		:= E( ENTREE ).PREMIER;						-- premier arrive, premier servi (LRM 9.5(15))
  begin
    RETIRER_DE_FILE( C );
    RETIRER_HORLOGE( C );										-- appel temporise : le rendez-vous a commence
    C.SERVI_SUIVANT  := MOI.SERVIS;									-- des accept peuvent s'emboiter
    MOI.SERVIS       := C;
    C.PRIORITE_AVANT := MOI.PRIORITE;
    if  C.PRIORITE > MOI.PRIORITE  then								-- LRM 9.8(5) : la plus haute des deux priorites
      MOI.PRIORITE := C.PRIORITE;
    end if;
    PARAMETRES := C.PARAMETRES;

  end	PRENDRE;
	-------


			-------
  procedure		APPELER		( T		:TACHE;
				  ENTREE		:POSITIVE;
				  PARAMETRES	:SYSTEM.ADDRESS )
  is			-------
    MOI	: TACHE		:= COURANTE;
  begin
    ENTRER_NOYAU;
    if  T.STATUT = ACHEVEE  or else  T.STATUT = TERMINEE  then
      raise TASKING_ERROR;										-- LRM 9.5(16)
    end if;

    MOI.PARAMETRES := PARAMETRES;
    MOI.ERREUR     := FALSE;
    METTRE_EN_FILE( T, ENTREE, MOI );
    if  SERVEUR_PRET( T, ENTREE )  then
      RECHAUFFER( T, APPEL_RECU );
    end if;

    REFROIDIR( APPELANTE );										-- jusqu'a la fin du rendez-vous

    if  MOI.ERREUR  then
      MOI.ERREUR := FALSE;
      raise TASKING_ERROR;
    end if;
    SORTIR_NOYAU;

  end	APPELER;
	-------


			-------------
  procedure		APPELER_AVANT	( T		:TACHE;
				  ENTREE		:POSITIVE;
				  PARAMETRES	:SYSTEM.ADDRESS;
				  DELAI		:DURATION;
				  ACCEPTEE	:out BOOLEAN )
  is			-------------
    MOI	: TACHE		:= COURANTE;
  begin
    ENTRER_NOYAU;
    if  T.STATUT = ACHEVEE  or else  T.STATUT = TERMINEE  then
      raise TASKING_ERROR;
    end if;
    MOI.PARAMETRES := PARAMETRES;
    MOI.ERREUR     := FALSE;

    if  DELAI <= 0.0  then										-- appel conditionnel (LRM 9.7.2)
      if  not SERVEUR_PRET( T, ENTREE )  then								-- point de synchronisation : les taches chaudes
        METTRE_CHAUDE( MOI );										-- de meme priorite passent, le serveur peut
        PASSER_LA_MAIN;											-- atteindre son accept
        if  T.STATUT = ACHEVEE  or else  T.STATUT = TERMINEE  then
          raise TASKING_ERROR;
        end if;
      end if;
      if  not SERVEUR_PRET( T, ENTREE )  then
        ACCEPTEE := FALSE;
        SORTIR_NOYAU;
        return;
      end if;
      METTRE_EN_FILE( T, ENTREE, MOI );
      RECHAUFFER( T, APPEL_RECU );
      REFROIDIR( APPELANTE );

    else													-- appel temporise (LRM 9.7.3)
      METTRE_EN_FILE( T, ENTREE, MOI );
      if  SERVEUR_PRET( T, ENTREE )  then
        RECHAUFFER( T, APPEL_RECU );
      end if;
      METTRE_HORLOGE( MOI, HEURE + DELAI );
      REFROIDIR( APPELANTE );
      if  MOI.EVENEMENT = ECHEANCE_ATTEINTE  then							-- REVEILLER_ECHEANCES l'a sortie de la file
        ACCEPTEE := FALSE;
        SORTIR_NOYAU;
        return;
      end if;
    end if;

    if  MOI.ERREUR  then
      MOI.ERREUR := FALSE;
      raise TASKING_ERROR;
    end if;
    ACCEPTEE := TRUE;
    SORTIR_NOYAU;

  end	APPELER_AVANT;
	-------------


			--------
  procedure		ACCEPTER		( ENTREE		:POSITIVE;
				  PARAMETRES	:out SYSTEM.ADDRESS )
  is			--------
    MOI	: TACHE		:= COURANTE;
    E	: ACCES_ENTREES	:= MOI.ENTREES;
  begin
    ENTRER_NOYAU;
    while  E( ENTREE ).PREMIER = null  loop
      E( ENTREE ).OUVERTE := TRUE;
      REFROIDIR( EN_SELECTION );
      E( ENTREE ).OUVERTE := FALSE;
    end loop;
    PRENDRE( ENTREE, PARAMETRES );
    SORTIR_NOYAU;

  end	ACCEPTER;
	--------


			-----------------
  procedure		ATTENDRE_UN_APPEL	( CHOIX		:ALTERNATIVES;
				  DELAI		:DURATION;
				  CHOISIE		:out NATURAL;
				  PARAMETRES	:out SYSTEM.ADDRESS )
  is			-----------------
    MOI		: TACHE		:= COURANTE;
    E		: ACCES_ENTREES	:= MOI.ENTREES;
    UNE_OUVERTE	: BOOLEAN;
    PREMIER_TOUR	: BOOLEAN		:= TRUE;
    ECHEANCE	: DURATION;

    procedure	OUVRIR	( OUVERTE :BOOLEAN )
    is
    begin
      for  I in CHOIX'RANGE  loop
        if  CHOIX( I ).OUVERTE  then
          E( CHOIX( I ).ENTREE ).OUVERTE := OUVERTE;
        end if;
      end loop;
    end	OUVRIR;

  begin
    ENTRER_NOYAU;
    loop
      UNE_OUVERTE := FALSE;
      for  I in CHOIX'RANGE  loop									-- un appelant attend deja : le premier dans
        if  CHOIX( I ).OUVERTE  then									-- l'ordre des alternatives (le choix est libre,
          UNE_OUVERTE := TRUE;										-- LRM 9.7.1(6))
          if  E( CHOIX( I ).ENTREE ).PREMIER /= null  then
            PRENDRE( CHOIX( I ).ENTREE, PARAMETRES );
            CHOISIE := I;
            SORTIR_NOYAU;
            return;
          end if;
        end if;
      end loop;

      if  DELAI = SANS_FIN  then									-- ni DELAY ni ELSE
        if  not UNE_OUVERTE  then
          raise PROGRAM_ERROR;										-- LRM 9.7.1(11)
        end if;
        OUVRIR( TRUE );
        REFROIDIR( EN_SELECTION );
        OUVRIR( FALSE );

      elsif  DELAI <= 0.0  then										-- ELSE, ou DELAY nul ou negatif
        if  not PREMIER_TOUR  then
          CHOISIE    := 0;
          PARAMETRES := 0;
          SORTIR_NOYAU;
          return;
        end if;
        METTRE_CHAUDE( MOI );										-- point de synchronisation : un appelant chaud
        PASSER_LA_MAIN;											-- de meme priorite peut arriver

      else													-- DELAY
        if  PREMIER_TOUR  then
          ECHEANCE := HEURE + DELAI;
        end if;
        OUVRIR( TRUE );
        METTRE_HORLOGE( MOI, ECHEANCE );
        REFROIDIR( EN_SELECTION );
        OUVRIR( FALSE );
        if  MOI.EVENEMENT = ECHEANCE_ATTEINTE  then
          CHOISIE    := 0;
          PARAMETRES := 0;
          SORTIR_NOYAU;
          return;
        end if;
      end if;
      PREMIER_TOUR := FALSE;
    end loop;

  end	ATTENDRE_UN_APPEL;
	-----------------


			------------------
  procedure		FIN_DE_RENDEZ_VOUS
  is			------------------
    MOI	: TACHE	:= COURANTE;
    C	: TACHE	:= MOI.SERVIS;
  begin
    ENTRER_NOYAU;
    MOI.SERVIS      := C.SERVI_SUIVANT;
    C.SERVI_SUIVANT := null;
    MOI.PRIORITE    := C.PRIORITE_AVANT;								-- le serveur retrouve sa priorite
    RECHAUFFER( C, FIN_DU_RENDEZ_VOUS );
    SORTIR_NOYAU;
```

### ATTENDRE

**Ancre**

```ada
      METTRE_CHAUDE( MOI );										-- taches chaudes de meme priorite
      PASSER_LA_MAIN;
    else
      METTRE_HORLOGE( MOI, HEURE + DELAI );
      REFROIDIR( EN_DELAI );
    end if;
```

**Bloc à insérer après l'ancre**

```ada
    SORTIR_NOYAU;
```

### élaboration du corps (tâche principale)

**Ancre**

```ada
  COURANTE.PT	       := COURANT;
  COURANTE.STATUT      := ACTIVE;
  COURANTE.EVENEMENT   := AUCUN;
  COURANTE.FROIDE      := FALSE;
  COURANTE.SUIVANT     := null;
  COURANTE.PRIORITE    := PRIORITE_PAR_DEFAUT;
```

**Bloc à insérer après l'ancre**

```ada
  COURANTE.PRIORITE_AVANT := 0;
  COURANTE.SERVEUR     := null;
  COURANTE.ENTREE_APPELEE := 0;
```


## `tasking.ads`

### en-tête de la spécification

**Ancre**

```ada
			-- Noyau des taches Ada 83, d'apres le modele de J.-P. Rosen (these ENST, 1986).
			-- Le code engendre pour les taches est de l'Ada sequentiel qui appelle ce paquetage.
			-- Rien ici ne depend de la machine : tout passe par la LLIR (services CTX_SAVE et
			-- CTX_RESTORE de LLIR_hardware_support V8).
			--
			-- Lot N1 : creation, activation, maitres, terminaison, delay, appel d'entree et accept.
```

**Bloc à insérer après l'ancre**

```ada
			-- Lot N2 : attente selective, appels conditionnels et temporises, priorites.
```

### après FIN_DE_RENDEZ_VOUS

**Ancre**

```ada
			  ENTREE		:POSITIVE;
			  PARAMETRES	:SYSTEM.ADDRESS );
  procedure ACCEPTER		( ENTREE		:POSITIVE;
			  PARAMETRES	:out SYSTEM.ADDRESS );
  procedure FIN_DE_RENDEZ_VOUS;

```

**Bloc à insérer après l'ancre**

```ada
			-- Appel conditionnel ou temporise (LRM 9.7.2, 9.7.3). DELAI <= 0.0 : appel conditionnel.
  procedure APPELER_AVANT	( T		:TACHE;
			  ENTREE		:POSITIVE;
			  PARAMETRES	:SYSTEM.ADDRESS;
			  DELAI		:DURATION;
			  ACCEPTEE	:out BOOLEAN );						-- FALSE : l'appel est annule

			-- Attente selective (LRM 9.7.1). Une alternative ACCEPT par element, sa garde deja evaluee.
			-- DELAI : SANS_FIN s'il n'y a ni DELAY ouvert ni ELSE ; 0.0 pour ELSE ; sinon le plus
			-- court des DELAY ouverts. CHOISIE : rang de l'alternative acceptee dans CHOIX, ou 0 si
			-- c'est le DELAY ou le ELSE. PROGRAM_ERROR si rien n'est ouvert.
  type ALTERNATIVE		is record
			  ENTREE	: POSITIVE;
			  OUVERTE	: BOOLEAN;
			end record;
  type ALTERNATIVES		is array( POSITIVE range <> ) of ALTERNATIVE;

  procedure ATTENDRE_UN_APPEL	( CHOIX		:ALTERNATIVES;
			  DELAI		:DURATION;
			  CHOISIE		:out NATURAL;
			  PARAMETRES	:out SYSTEM.ADDRESS );

```

