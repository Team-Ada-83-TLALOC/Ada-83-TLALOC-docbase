# Lot 71 : runtime des fichiers (SEQUENTIAL_IO, DIRECT_IO, TEXT_IO)

*Après le lot 70 (commit `68a0b16b`). Patch équivalent : `lot71.patch`. Note : `conception_runtime_fichiers.md` (validée, réalisation au § 8). Témoins : `temoins_lot71.md`.*

**Ce que fait le lot.**
- SEQUENTIAL_IO et DIRECT_IO suivent le LRM 14.2 : fichiers temporaires (nom nul, détruits à `CLOSE`), STATUS_ERROR et NAME_ERROR, `RESET` vers OUT_FILE qui recommence le fichier.
- Taille d'un élément : sa cellule jusqu'à un mot de 64 bits, `'SIZE` arrondi à l'octet au-delà. Les fichiers de TLALOC (pages, tables) gardent leur format.
- Un flottant simple (FLOAT, `DIGITS` 6 au plus) occupe **4 octets IEEE simple** dans un fichier : conversion double ↔ simple dans `APPELS_SYSTEME`, qui lit et écrit le double par les instructions indirectes `LIQ` / `SIQ` (MACHINE_CODE les admet désormais dans `ASM_OP_2`).
- Expanseur : `X'ADDRESS` d'un objet ou d'un paramètre d'accès rend l'adresse de la cellule, sans déréférence (LRM 13.7.2).
- TEXT_IO : `RESET` du fichier d'entrée ou de sortie par défaut vers un autre mode lève MODE_ERROR.

**Modules entiers** (convenu) : corps de `sequential_io.adb` et de `direct_io.adb`. Le reste par ancres et blocs.

**Hors sources.** `campagne_acvc.py` (hors dépôt) exécute les tests en paire (ce2108a→b… ce3112c→d) dans un même répertoire : nouvelle version dans le doc projet `claude/outils/campagne_acvc.py`. Rien à changer dans `comp_PREDEFS`, `comp_TLALOC` ni `TLALOC.X86_64LFAS` (pas d'unité nouvelle).

**Amorçage.** Le T2 du lot 70 compile ces sources, runtime compris ; il donne le même T2 que le nouveau compilateur (`T_a` = `T_b` = T2t).

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `appels_systeme.adb`

### COMPTEUR_TEMPORAIRE, with IO_EXCEPTIONS

**Ancre**

```ada
(rien)
```

**Bloc à remplacer**

```ada
with MACHINE_CODE;
use  MACHINE_CODE;
					--------------
	package body			APPELS_SYSTEME
is					--------------
--|
--|	Fonctions de bibliotheque, niveau statique 1 : parametres en -8, -16, -24 (un mot
--|	chacun, le descripteur pour une chaine), resultat au mot suivant.  Memes macros et
--|	meme ordre d'empilement que l'ancien code des corps generiques, qui avait en plus le
--|	GFP entre les parametres et le resultat.
--|

```

**Bloc à insérer à la place**

```ada
with MACHINE_CODE, IO_EXCEPTIONS;
use  MACHINE_CODE;
					--------------
	package body			APPELS_SYSTEME
is					--------------
--|
--|	Fonctions de bibliotheque, niveau statique 1 : parametres en -8, -16, -24 (un mot
--|	chacun, le descripteur pour une chaine), resultat au mot suivant.  Memes macros et
--|	meme ordre d'empilement que l'ancien code des corps generiques, qui avait en plus le
--|	GFP entre les parametres et le resultat.
--|

  COMPTEUR_TEMPORAIRE	: NATURAL	:= 0;								-- lot 71 : NOM_TEMPORAIRE

```

### NOM_TEMPORAIRE, LIRE_DOUBLE, ECRIRE_DOUBLE, EN_SIMPLE, DE_SIMPLE (nouveaux)

**Ancre**

```ada
    ASM_OP_2'( OPCODE => SD, LVL => 1, OFS => -32 );

  end	ECRIRE;
	------


```

**Bloc à insérer après l'ancre**

```ada
			--------------
  function		NOM_TEMPORAIRE		return STRING
  is			--------------
		--| Lot 71 : CREATE de SEQUENTIAL_IO, DIRECT_IO avec un nom nul (LRM 14.2.1(3)).  Le
		--| compteur est commun a toutes les instances (il est ici, hors des corps generiques
		--| copies) ; un nom deja pris par un fichier existant est saute.  Prefixe distinct de
		--| celui des fichiers temporaires de TEXT_IO.
    ID		: INTEGER;
    R		: INTEGER;
  begin
    loop
      COMPTEUR_TEMPORAIRE := COMPTEUR_TEMPORAIRE + 1;
      declare
        N	:constant STRING	:= INTEGER'IMAGE( COMPTEUR_TEMPORAIRE );
        NOM	:constant STRING	:= "TLALOC_TMPF_" & N( N'FIRST + 1 .. N'LAST ) & ".tmp";
      begin
        ID := OUVRIR( NOM );
        if  ID < 0  then
	return NOM;
        end if;
        R := FERMER( ID );
      end;
    end loop;

  end	NOM_TEMPORAIRE;
	--------------


			-----------
  function		LIRE_DOUBLE	( ADR :SYSTEM.ADDRESS )		return LONG_FLOAT
  is			-----------
  begin
    ASM_OP_2'( OPCODE => LIQ, LVL => 1, OFS => -8 );							-- le mot a l'adresse ADR
    ASM_OP_2'( OPCODE => SQ,  LVL => 1, OFS => -16 );							-- resultat

  end	LIRE_DOUBLE;
	-----------


			-------------
  procedure		ECRIRE_DOUBLE	( ADR :SYSTEM.ADDRESS; V :LONG_FLOAT )
  is			-------------
  begin
    ASM_OP_2'( OPCODE => LQ,  LVL => 1, OFS => -16 );							-- V
    ASM_OP_2'( OPCODE => SIQ, LVL => 1, OFS => -8 );							-- range a l'adresse ADR

  end	ECRIRE_DOUBLE;
	-------------


			---------
  function		EN_SIMPLE		( V :LONG_FLOAT )		return INTEGER
  is			---------
		--| Motif IEEE 754 simple (signe, exposant 8 bits biaise de 127, mantisse 23 bits) d'un
		--| double, arrondi au plus proche.  Puissances de 2 exactes en double : la mise a
		--| l'echelle est exacte, la conversion en entier arrondit (LRM 4.6).  Hors de l'etendue
		--| du simple : infini signe.
    A		: LONG_FLOAT	:= V;
    E		: INTEGER	:= 0;
    M		: INTEGER;
    MOTIF		: INTEGER;
    NEGATIF	: BOOLEAN	:= FALSE;
  begin
    if  V = 0.0  then
      return 0;
    end if;
    if  A < 0.0  then
      NEGATIF := TRUE;
      A := -A;
    end if;
    while  A >= 2.0  loop										-- A dans [1.0, 2.0[, V = A * 2**E
      A := A / 2.0;
      E := E + 1;
      exit when  E > 128;
    end loop;
    while  A < 1.0  loop
      A := A * 2.0;
      E := E - 1;
      exit when  E < -160;
    end loop;
    if  E >= -126  then										-- normalise
      M := INTEGER( A * 2.0 ** 23 );									-- dans [2**23, 2**24]
      if  M = 2 ** 24  then
        M := 2 ** 23;
        E := E + 1;
      end if;
      if  E > 127  then
        MOTIF := 255 * 2 ** 23;									-- infini
      else
        MOTIF := ( E + 127 ) * 2 ** 23 + ( M - 2 ** 23 );
      end if;
    elsif  E >= -150  then										-- denormalise : V / 2**(-149)
      MOTIF := INTEGER( A * 2.0 ** ( E + 149 ) );							-- 2**23 : plus petit normalise
    else
      MOTIF := 0;
    end if;
    if  NEGATIF  then
      MOTIF := MOTIF + INTEGER'FIRST;									-- bit de signe
    end if;
    return MOTIF;

  end	EN_SIMPLE;
	---------


			---------
  function		DE_SIMPLE		( MOTIF :INTEGER )		return LONG_FLOAT
  is			---------
		--| Valeur (exacte en double) d'un motif IEEE 754 simple.  Infini ou NaN : DATA_ERROR
		--| (LRM 14.2.2, element qui ne peut etre interprete).
    B		: INTEGER	:= MOTIF;
    NEGATIF	: BOOLEAN	:= FALSE;
    E, M		: INTEGER;
    V		: LONG_FLOAT;
  begin
    if  B < 0  then
      NEGATIF := TRUE;
      B := B - INTEGER'FIRST;
    end if;
    E := B / 2 ** 23;
    M := B mod 2 ** 23;
    if  E = 255  then
      raise IO_EXCEPTIONS.DATA_ERROR;
    elsif  E = 0  then
      V := LONG_FLOAT( M ) * 2.0 ** ( -149 );
    else
      V := ( 1.0 + LONG_FLOAT( M ) * 2.0 ** ( -23 ) ) * 2.0 ** ( E - 127 );
    end if;
    if  NEGATIF  then
      V := -V;
    end if;
    return V;

  end	DE_SIMPLE;
	---------


```


## `appels_systeme.ads`

### declarations nouvelles

**Ancre**

```ada
  function  POSITION		( ID :INTEGER )						return INTEGER;
  function  TAILLE		( ID :INTEGER )						return INTEGER;

  function  LIRE		( ID :INTEGER; LONGUEUR :INTEGER; ADR :SYSTEM.ADDRESS )	return INTEGER;
  function  ECRIRE		( ID :INTEGER; LONGUEUR :INTEGER; ADR :SYSTEM.ADDRESS )	return INTEGER;

```

**Bloc à insérer après l'ancre**

```ada
  function  NOM_TEMPORAIRE								return STRING;	-- lot 71 : nom d'un fichier
											-- temporaire (LRM 14.2.1) inexistant

		-- Lot 71 : un flottant simple (FLOAT, DIGITS 6 au plus) est calcule et range en double,
		-- mais occupe 4 octets (IEEE simple) dans un fichier de SEQUENTIAL_IO ou de DIRECT_IO.
  function  LIRE_DOUBLE	( ADR :SYSTEM.ADDRESS )					return LONG_FLOAT;
  procedure ECRIRE_DOUBLE	( ADR :SYSTEM.ADDRESS; V :LONG_FLOAT );
  function  EN_SIMPLE		( V :LONG_FLOAT )						return INTEGER;	-- motif IEEE simple
  function  DE_SIMPLE		( MOTIF :INTEGER )						return LONG_FLOAT;

```


## `direct_io.adb`

### Module entier (remplace le fichier)

```ada
with SYSTEM, APPELS_SYSTEME;
use  SYSTEM;
					----------
	package body			DIRECT_IO
is					----------
--|
--|	Lot 69 (temps 2 des generiques) : les instances sont des copies de ce corps, compilees a
--|	la profondeur de l'instance.  Plus de code machine ici (niveau statique et place du
--|	GFP figes) : les appels systeme passent par APPELS_SYSTEME.
--|
--|	Lot 71 : regles du LRM 14.2.1 et 14.2.4.  Fichier temporaire (nom nul), detruit a la
--|	fermeture ; STATUS_ERROR sur un fichier deja ouvert (CREATE, OPEN) ou non ouvert (CLOSE,
--|	DELETE, RESET...) ; NAME_ERROR quand le fichier externe ne peut etre cree ou ouvert ;
--|	taille d'un element : sa cellule.  L'index courant est la position du fichier.
--|

			--------
  type		PAIRE		is array( 1 .. 2 ) of ELEMENT_TYPE;

			----------
  function		EST_SIMPLE	return BOOLEAN
  is			----------
		--| Flottant simple (FLOAT, DIGITS 6 au plus, et leurs derives) : 32 bits de modele, mais
		--| calcule et range en double (cellule de 64 bits).  Dans le fichier, 4 octets IEEE
		--| simple, comme on l'attend d'un FLOAT : conversion a l'ecriture et a la lecture.
  begin
    return  ELEMENT_TYPE'SIZE = 32  and then  PAIRE'SIZE / 2 = 64;

  end	EST_SIMPLE;
	----------


			------
  function		OCTETS		return INTEGER
  is			------
		--| Octets d'un element dans le fichier.  ELEMENT_TYPE'SIZE / 8 ne convient pas a un
		--| scalaire plus petit qu'un octet (BOOLEAN : 1 bit).  Flottant simple : 4 octets.
		--| Jusqu'a un mot, la cellule (pas d'un tableau) ; au-dela, la taille en bits arrondie
		--| a l'octet (format inchange des fichiers de TLALOC : SECTOR, tables de la grammaire,
		--| sans le remplissage d'alignement final).
    PAS		:constant INTEGER	:= PAIRE'SIZE / 2;
  begin
    if  EST_SIMPLE  then
      return 4;
    elsif  PAS <= 64  then
      return PAS / STORAGE_UNIT;
    else
      return ( ELEMENT_TYPE'SIZE + STORAGE_UNIT - 1 ) / STORAGE_UNIT;
    end if;

  end	OCTETS;
	------


			--------
  procedure		INSTALLER		( FILE :in out FILE_TYPE; ID :INTEGER; NAME :STRING;
					  MODE :FILE_MODE; TEMP :BOOLEAN )
  is			--------
  begin
    FILE.ID := ID;
    FILE.NAME( 1 .. NAME'LENGTH ) := NAME;
    FILE.NAME_LEN := NAME'LENGTH;
    FILE.IS_OPENED := TRUE;
    FILE.IS_TEMP := TEMP;
    FILE.MODE := MODE;
    FILE.INDEX := 1;
    FILE.AT_END_OF_FILE := FALSE;

  end	INSTALLER;
	--------


			--   F I L E   M A N A G E M E N T

			------
  procedure		CREATE		( FILE :in out FILE_TYPE;
					  MODE :in FILE_MODE	:= INOUT_FILE;
					  NAME :in STRING		:= "";
					  FORM :in STRING		:= ""
					)
  is			------

    ERR_OR_ID	: INTEGER;

  begin
    if  FILE.IS_OPENED  then raise STATUS_ERROR; end if;							-- LRM 14.2.1(4)
    if  NAME'LENGTH = 0  then										-- LRM 14.2.1(3) : nom nul ->
      declare												-- fichier temporaire
        NOM	:constant STRING	:= APPELS_SYSTEME.NOM_TEMPORAIRE;
      begin
        ERR_OR_ID := APPELS_SYSTEME.CREER( NOM );
        if  ERR_OR_ID < 0  then raise USE_ERROR; end if;
        INSTALLER( FILE, ERR_OR_ID, NOM, MODE, TEMP => TRUE );
      end;
      return;
    end if;
    if  NAME'LENGTH > FILE_NAME_BUFFER'LENGTH  then raise NAME_ERROR; end if;
    ERR_OR_ID := APPELS_SYSTEME.CREER( NAME );
    if  ERR_OR_ID < 0  then raise NAME_ERROR; end if;							-- LRM 14.2.1(5)
    INSTALLER( FILE, ERR_OR_ID, NAME, MODE, TEMP => FALSE );

  end	CREATE;
	------


			----
  procedure		OPEN		( FILE : in out FILE_TYPE;
					  MODE : in FILE_MODE;
					  NAME : in STRING;
					  FORM : in STRING		:= ""
					)
  is			----

    ERR_OR_ID	: INTEGER;

  begin
    if  FILE.IS_OPENED  then raise STATUS_ERROR; end if;							-- LRM 14.2.1(4)
    if  NAME'LENGTH = 0  or else  NAME'LENGTH > FILE_NAME_BUFFER'LENGTH  then raise NAME_ERROR; end if;
    ERR_OR_ID := APPELS_SYSTEME.OUVRIR( NAME );
    if  ERR_OR_ID < 0  then raise NAME_ERROR; end if;							-- LRM 14.2.1(7)
    INSTALLER( FILE, ERR_OR_ID, NAME, MODE, TEMP => FALSE );

  end	OPEN;
	----


			-----
  procedure		CLOSE		( FILE :in out FILE_TYPE )
  is			-----

    ERR_CODE	: INTEGER;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;						-- LRM 14.2.1(10)
    ERR_CODE := APPELS_SYSTEME.FERMER( FILE.ID );
    if  FILE.IS_TEMP  then										-- temporaire : detruit a la fermeture
      ERR_CODE := APPELS_SYSTEME.DETRUIRE( FILE.NAME( 1 .. FILE.NAME_LEN ) );
    end if;
    FILE.ID := -1;
    FILE.IS_OPENED := FALSE;
    FILE.IS_TEMP := FALSE;

  end	CLOSE;
	-----


			------
  procedure		DELETE		( FILE :in out FILE_TYPE )
  is			------

    ERR_CODE	: INTEGER;
    TEMP		:constant BOOLEAN	:= FILE.IS_TEMP;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;						-- LRM 14.2.1(13)
    CLOSE( FILE );
    if  not TEMP  then											-- CLOSE a deja detruit un temporaire
      ERR_CODE := APPELS_SYSTEME.DETRUIRE( FILE.NAME( 1 .. FILE.NAME_LEN ) );
    end if;

  end	DELETE;
	------


			-----
  procedure		RESET		( FILE :in out FILE_TYPE; MODE :in FILE_MODE )
  is			-----

    ERR_CODE	: INTEGER;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;						-- LRM 14.2.1(16)
    ERR_CODE := APPELS_SYSTEME.POSITIONNER( FILE.ID, 0 );						-- index courant : 1 (LRM 14.2.1(15))
    FILE.MODE := MODE;
    FILE.INDEX := 1;
    FILE.AT_END_OF_FILE := FALSE;

  end	RESET;
	-----


			-----
  procedure		RESET		( FILE :in out FILE_TYPE )
  is			-----
  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    RESET( FILE, FILE.MODE );

  end	RESET;
	-----


			----
  function		MODE		( FILE :in FILE_TYPE )		return FILE_MODE
  is			----
  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    return FILE.MODE;

  end	MODE;
	----


			----
  function		NAME		( FILE :in FILE_TYPE )		return STRING
  is			----
  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    return FILE.NAME( 1 .. FILE.NAME_LEN );

  end	NAME;
	----


			----
  function		FORM		( FILE :in FILE_TYPE )		return STRING
  is			----
  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    return "";

  end	FORM;
	----


			-------
  function		IS_OPEN		( FILE :in FILE_TYPE )		return BOOLEAN
  is			-------
  begin
    return FILE.IS_OPENED;

  end	IS_OPEN;
	-------


			--   I N P U T   /	 O U T P U T   O P E R A T I O N S


			----
  procedure		READ		( FILE :in  FILE_TYPE;
					  ITEM :out ELEMENT_TYPE;
					  FROM :in  POSITIVE_COUNT
					)
  is			----

    BYTES_READ	: INTEGER;
    SIZE_BYTES	: INTEGER := OCTETS;
    MOTIF		: INTEGER;
    DUMMY		: INTEGER;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    if  FILE.MODE = OUT_FILE  then raise MODE_ERROR; end if;
    DUMMY	     := APPELS_SYSTEME.POSITIONNER( FILE.ID, ( INTEGER( FROM ) - 1 ) * SIZE_BYTES );
    if  EST_SIMPLE  then										-- 4 octets IEEE simple -> double
      BYTES_READ := APPELS_SYSTEME.LIRE( FILE.ID, 4, MOTIF'ADDRESS );
      if  BYTES_READ = 4  then
        APPELS_SYSTEME.ECRIRE_DOUBLE( ITEM'ADDRESS, APPELS_SYSTEME.DE_SIMPLE( MOTIF ) );
      end if;
    else
      BYTES_READ := APPELS_SYSTEME.LIRE( FILE.ID, SIZE_BYTES, ITEM'ADDRESS );
    end if;
    if  BYTES_READ < SIZE_BYTES  then
      raise END_ERROR;											-- LRM 14.2.4(4) : index au-dela de la taille
    end if;

  end	READ;
	----


			----
  procedure		READ		( FILE :in  FILE_TYPE;
					  ITEM :out ELEMENT_TYPE
					)
  is			----

    BYTES_READ	: INTEGER;
    SIZE_BYTES	: INTEGER := OCTETS;
    MOTIF		: INTEGER;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    if  FILE.MODE = OUT_FILE  then raise MODE_ERROR; end if;
				-- Lit a la position courante du fichier (qui est l'index courant)
    if  EST_SIMPLE  then										-- 4 octets IEEE simple -> double
      BYTES_READ := APPELS_SYSTEME.LIRE( FILE.ID, 4, MOTIF'ADDRESS );
      if  BYTES_READ = 4  then
        APPELS_SYSTEME.ECRIRE_DOUBLE( ITEM'ADDRESS, APPELS_SYSTEME.DE_SIMPLE( MOTIF ) );
      end if;
    else
      BYTES_READ := APPELS_SYSTEME.LIRE( FILE.ID, SIZE_BYTES, ITEM'ADDRESS );
    end if;
    if  BYTES_READ < SIZE_BYTES  then
      raise END_ERROR;
    end if;

  end	READ;
	----


			-----
  procedure		WRITE		( FILE :in FILE_TYPE;
					  ITEM :in ELEMENT_TYPE;
					  TO   :in POSITIVE_COUNT
					)
  is			-----

    ERR_CODE	: INTEGER;
    SIZE_BYTES	: INTEGER := OCTETS;
    MOTIF		: INTEGER;
    DUMMY		: INTEGER;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    if  FILE.MODE = IN_FILE  then raise MODE_ERROR; end if;
    DUMMY	   := APPELS_SYSTEME.POSITIONNER( FILE.ID, ( INTEGER( TO ) - 1 ) * SIZE_BYTES );
    if  EST_SIMPLE  then										-- double -> 4 octets IEEE simple
      MOTIF := APPELS_SYSTEME.EN_SIMPLE( APPELS_SYSTEME.LIRE_DOUBLE( ITEM'ADDRESS ) );
      ERR_CODE := APPELS_SYSTEME.ECRIRE( FILE.ID, 4, MOTIF'ADDRESS );
    else
      ERR_CODE := APPELS_SYSTEME.ECRIRE( FILE.ID, SIZE_BYTES, ITEM'ADDRESS );
    end if;
    if  ERR_CODE < SIZE_BYTES  then raise USE_ERROR; end if;

  end	WRITE;
	-----


			-----
  procedure		WRITE		( FILE :in FILE_TYPE;
					  ITEM :in ELEMENT_TYPE )
  is			-----

    ERR_CODE	: INTEGER;
    SIZE_BYTES	: INTEGER := OCTETS;
    MOTIF		: INTEGER;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    if  FILE.MODE = IN_FILE  then raise MODE_ERROR; end if;
				-- Ecrit a la position courante
    if  EST_SIMPLE  then										-- double -> 4 octets IEEE simple
      MOTIF := APPELS_SYSTEME.EN_SIMPLE( APPELS_SYSTEME.LIRE_DOUBLE( ITEM'ADDRESS ) );
      ERR_CODE := APPELS_SYSTEME.ECRIRE( FILE.ID, 4, MOTIF'ADDRESS );
    else
      ERR_CODE := APPELS_SYSTEME.ECRIRE( FILE.ID, SIZE_BYTES, ITEM'ADDRESS );
    end if;
    if  ERR_CODE < SIZE_BYTES  then raise USE_ERROR; end if;

  end	WRITE;
	-----


			---------
  procedure		SET_INDEX ( FILE :in FILE_TYPE; TO :in POSITIVE_COUNT )
  is			---------

    ERR_CODE	: INTEGER;
    SIZE_BYTES	: INTEGER := OCTETS;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
				-- Repositionne physiquement le fichier ; INDEX() lira la
				-- nouvelle position via lseek SEEK_CUR.
    ERR_CODE := APPELS_SYSTEME.POSITIONNER( FILE.ID, ( INTEGER( TO ) - 1 ) * SIZE_BYTES );

  end	SET_INDEX;
	---------


			-----
  function		INDEX		( FILE :in FILE_TYPE )		return POSITIVE_COUNT
  is			-----

    BYTES		: INTEGER;
    SIZE_BYTES	: INTEGER := OCTETS;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    BYTES := APPELS_SYSTEME.POSITION( FILE.ID );
				-- INDEX en base 1 : position 0 octet -> index 1
    return POSITIVE_COUNT( ( BYTES / SIZE_BYTES ) + 1 );

  end	INDEX;
	-----


			----
  function		SIZE		( FILE :in FILE_TYPE )		return COUNT
  is			----

    BYTES		: INTEGER;
    SIZE_BYTES	: INTEGER := OCTETS;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    BYTES := APPELS_SYSTEME.TAILLE( FILE.ID );
    return COUNT( BYTES / SIZE_BYTES );

  end	SIZE;
	----


			-----------
  function		END_OF_FILE	( FILE :in FILE_TYPE )		return BOOLEAN
  is			-----------

    POS_BYTES	: INTEGER;
    SIZ_BYTES	: INTEGER;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    if  FILE.MODE = OUT_FILE  then raise MODE_ERROR; end if;
    POS_BYTES := APPELS_SYSTEME.POSITION( FILE.ID );
    SIZ_BYTES := APPELS_SYSTEME.TAILLE( FILE.ID );
    return POS_BYTES >= SIZ_BYTES;

  end	END_OF_FILE;
	-----------


	---------
end	DIRECT_IO;
	---------
```

## `direct_io.ads`

### FILE_TYPE (partie privee) : NAME_LEN, IS_TEMP

**Ancre**

```ada

  subtype FILE_NAME_BUFFER	is STRING( 1 .. 256 );

  type FILE_TYPE		is record
			  ID		: INTEGER		:= -1;
			  NAME		: FILE_NAME_BUFFER;
```

**Bloc à remplacer**

```ada
			  NAME_LEN	: POSITIVE;
			  IS_OPENED	: BOOLEAN		:= FALSE;
```

**Bloc à insérer à la place**

```ada
			  NAME_LEN	: NATURAL		:= 0;
			  IS_OPENED	: BOOLEAN		:= FALSE;
			  IS_TEMP		: BOOLEAN		:= FALSE;				-- lot 71 : detruit a CLOSE
```


## `machine_code.ads`

### ASM_OPCODE_2 : instructions indirectes

**Ancre**

```ada
			    LIB,  LIW,	LID,	LIQ,	LIA,
			    SIB,  SIW,	SID,	SIQ,	SIA
			   );

  subtype ASM_OPCODE_0	is ASM_OPCODE range ET .. SYS_FILE_DELETE;
  subtype ASM_OPCODE_1	is ASM_OPCODE range DB .. UNLINK;
```

**Bloc à remplacer**

```ada
  subtype ASM_OPCODE_2	is ASM_OPCODE range LVA .. SA;
```

**Bloc à insérer à la place**

```ada
  subtype ASM_OPCODE_2	is ASM_OPCODE range LVA .. SIA;					-- lot 71 : aussi l'indirect (LIQ, SIQ...)
```


## `sequential_io.adb`

### Module entier (remplace le fichier)

```ada
with SYSTEM, APPELS_SYSTEME;

					--------------
	package body			SEQUENTIAL_IO
is					--------------
--|
--|	Lot 69 (temps 2 des generiques) : les instances sont des copies de ce corps, compilees a
--|	la profondeur de l'instance.  Plus de code machine ici (niveau statique et place du
--|	GFP figes) : les appels systeme passent par APPELS_SYSTEME.
--|
--|	Lot 71 : regles du LRM 14.2.1 et 14.2.2.  Fichier temporaire (nom nul), detruit a la
--|	fermeture ; STATUS_ERROR sur un fichier deja ouvert (CREATE, OPEN) ou non ouvert (CLOSE,
--|	DELETE, RESET...) ; NAME_ERROR quand le fichier externe ne peut etre cree ou ouvert ;
--|	RESET vers OUT_FILE recommence le fichier ; taille d'un element : sa cellule.
--|

			--------
  type		PAIRE		is array( 1 .. 2 ) of ELEMENT_TYPE;

			----------
  function		EST_SIMPLE	return BOOLEAN
  is			----------
		--| Flottant simple (FLOAT, DIGITS 6 au plus, et leurs derives) : 32 bits de modele, mais
		--| calcule et range en double (cellule de 64 bits).  Dans le fichier, 4 octets IEEE
		--| simple, comme on l'attend d'un FLOAT : conversion a l'ecriture et a la lecture.
  begin
    return  ELEMENT_TYPE'SIZE = 32  and then  PAIRE'SIZE / 2 = 64;

  end	EST_SIMPLE;
	----------


			------
  function		OCTETS		return INTEGER
  is			------
		--| Octets d'un element dans le fichier.  ELEMENT_TYPE'SIZE / 8 ne convient pas a un
		--| scalaire plus petit qu'un octet (BOOLEAN : 1 bit).  Flottant simple : 4 octets.
		--| Jusqu'a un mot, la cellule (pas d'un tableau) ; au-dela, la taille en bits arrondie
		--| a l'octet (format inchange des fichiers de TLALOC : SECTOR, tables de la grammaire,
		--| sans le remplissage d'alignement final).
    PAS		:constant INTEGER	:= PAIRE'SIZE / 2;
  begin
    if  EST_SIMPLE  then
      return 4;
    elsif  PAS <= 64  then
      return PAS / SYSTEM.STORAGE_UNIT;
    else
      return ( ELEMENT_TYPE'SIZE + SYSTEM.STORAGE_UNIT - 1 ) / SYSTEM.STORAGE_UNIT;
    end if;

  end	OCTETS;
	------


			--------
  procedure		INSTALLER		( FILE :in out FILE_TYPE; ID :INTEGER; NAME :STRING;
					  MODE :FILE_MODE; TEMP :BOOLEAN )
  is			--------
  begin
    FILE.ID := ID;
    FILE.NAME( 1 .. NAME'LENGTH ) := NAME;
    FILE.NAME_LEN := NAME'LENGTH;
    FILE.IS_OPENED := TRUE;
    FILE.IS_TEMP := TEMP;
    FILE.MODE := MODE;
    FILE.AT_END_OF_FILE := FALSE;

  end	INSTALLER;
	--------


			--   F I L E   M A N A G E M E N T

			------
  procedure		CREATE		( FILE :in out FILE_TYPE;
					  MODE :in FILE_MODE	:= OUT_FILE;
					  NAME :in STRING	:= "";
					  FORM :in STRING	:= ""
					)
  is			------

    ERR_OR_ID	: INTEGER;

  begin
    if  FILE.IS_OPENED  then raise STATUS_ERROR; end if;							-- LRM 14.2.1(4)
    if  NAME'LENGTH = 0  then										-- LRM 14.2.1(3) : nom nul ->
      declare												-- fichier temporaire
        NOM	:constant STRING	:= APPELS_SYSTEME.NOM_TEMPORAIRE;
      begin
        ERR_OR_ID := APPELS_SYSTEME.CREER( NOM );
        if  ERR_OR_ID < 0  then raise USE_ERROR; end if;
        INSTALLER( FILE, ERR_OR_ID, NOM, MODE, TEMP => TRUE );
      end;
      return;
    end if;
    if  NAME'LENGTH > FILE_NAME_BUFFER'LENGTH  then raise NAME_ERROR; end if;
    ERR_OR_ID := APPELS_SYSTEME.CREER( NAME );
    if  ERR_OR_ID < 0  then raise NAME_ERROR; end if;							-- LRM 14.2.1(5)
    INSTALLER( FILE, ERR_OR_ID, NAME, MODE, TEMP => FALSE );

  end	CREATE;
	------


			----
  procedure		OPEN		( FILE :in out FILE_TYPE;
					  MODE :in FILE_MODE;
					  NAME :in STRING;
					  FORM :in STRING	:= ""
					)
  is			----

    ERR_OR_ID	: INTEGER;

  begin
    if  FILE.IS_OPENED  then raise STATUS_ERROR; end if;							-- LRM 14.2.1(4)
    if  NAME'LENGTH = 0  or else  NAME'LENGTH > FILE_NAME_BUFFER'LENGTH  then raise NAME_ERROR; end if;
    ERR_OR_ID := APPELS_SYSTEME.OUVRIR( NAME );
    if  ERR_OR_ID < 0  then raise NAME_ERROR; end if;							-- LRM 14.2.1(7)
    INSTALLER( FILE, ERR_OR_ID, NAME, MODE, TEMP => FALSE );

  end	OPEN;
	----


			-----
  procedure		CLOSE		( FILE :in out FILE_TYPE )
  is			-----

    ERR_CODE	: INTEGER;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;						-- LRM 14.2.1(10)
    ERR_CODE := APPELS_SYSTEME.FERMER( FILE.ID );
    if  FILE.IS_TEMP  then										-- temporaire : detruit a la fermeture
      ERR_CODE := APPELS_SYSTEME.DETRUIRE( FILE.NAME( 1 .. FILE.NAME_LEN ) );
    end if;
    FILE.ID := -1;
    FILE.IS_OPENED := FALSE;
    FILE.IS_TEMP := FALSE;

  end	CLOSE;
	-----


			------
  procedure		DELETE		( FILE :in out FILE_TYPE )
  is			------

    ERR_CODE	: INTEGER;
    TEMP		:constant BOOLEAN	:= FILE.IS_TEMP;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;						-- LRM 14.2.1(13)
    CLOSE( FILE );
    if  not TEMP  then											-- CLOSE a deja detruit un temporaire
      ERR_CODE := APPELS_SYSTEME.DETRUIRE( FILE.NAME( 1 .. FILE.NAME_LEN ) );
    end if;

  end	DELETE;
	------


			-----
  procedure		RESET		( FILE :in out FILE_TYPE; MODE :in FILE_MODE )
  is			-----

    ERR_CODE	: INTEGER;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;						-- LRM 14.2.1(16)
    if  MODE = OUT_FILE  then										-- LRM 14.2.1(15) : l'ecriture
      ERR_CODE := APPELS_SYSTEME.FERMER( FILE.ID );							-- recommence au debut du fichier,
      ERR_CODE := APPELS_SYSTEME.CREER( FILE.NAME( 1 .. FILE.NAME_LEN ) );				-- dont l'ancien contenu disparait
      if  ERR_CODE < 0  then
        FILE.IS_OPENED := FALSE;
        raise USE_ERROR;
      end if;
      FILE.ID := ERR_CODE;
    else
      ERR_CODE := APPELS_SYSTEME.POSITIONNER( FILE.ID, 0 );
    end if;
    FILE.MODE := MODE;
    FILE.AT_END_OF_FILE := FALSE;

  end	RESET;
	-----


			-----
  procedure		RESET		( FILE :in out FILE_TYPE )
  is			-----
  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    RESET( FILE, FILE.MODE );

  end	RESET;
	-----


			----
  function		MODE		( FILE :in FILE_TYPE )		return FILE_MODE
  is			----
  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    return FILE.MODE;

  end	MODE;
	----


			----
  function		NAME		( FILE :in FILE_TYPE )		return STRING
  is			----
  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    return FILE.NAME( 1 .. FILE.NAME_LEN );

  end	NAME;
	----


			----
  function		FORM		( FILE :in FILE_TYPE )		return STRING
  is			----
  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    return "";

  end	FORM;
	----


			-------
  function		IS_OPEN		( FILE :in FILE_TYPE )		return BOOLEAN
  is			-------
  begin
    return FILE.IS_OPENED;

  end	IS_OPEN;
	-------


			--   I N P U T   /	 O U T P U T   O P E R A T I O N S


			----
  procedure		READ		( FILE :in  FILE_TYPE;
					  ITEM :out ELEMENT_TYPE
					)
  is			----

    BYTES_READ	: INTEGER;
    SIZE_BYTES	: INTEGER := OCTETS;
    MOTIF		: INTEGER;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    if  FILE.MODE = OUT_FILE	  then raise MODE_ERROR;   end if;
				-- Lit a la position courante (avancement sequentiel)
    if  EST_SIMPLE  then										-- 4 octets IEEE simple -> double
      BYTES_READ := APPELS_SYSTEME.LIRE( FILE.ID, 4, MOTIF'ADDRESS );
      if  BYTES_READ = 4  then
        APPELS_SYSTEME.ECRIRE_DOUBLE( ITEM'ADDRESS, APPELS_SYSTEME.DE_SIMPLE( MOTIF ) );
      end if;
    else
      BYTES_READ := APPELS_SYSTEME.LIRE( FILE.ID, SIZE_BYTES, ITEM'ADDRESS );
    end if;
    if  BYTES_READ < SIZE_BYTES  then
      raise END_ERROR;
    end if;

  end	READ;
	----


			-----
  procedure		WRITE		( FILE :in FILE_TYPE;
					  ITEM :in ELEMENT_TYPE
					)
  is			-----

    ERR_CODE	: INTEGER;
    SIZE_BYTES	: INTEGER := OCTETS;
    MOTIF		: INTEGER;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    if  FILE.MODE = IN_FILE	  then raise MODE_ERROR;   end if;
				-- Ecrit a la position courante (avancement sequentiel)
    if  EST_SIMPLE  then										-- double -> 4 octets IEEE simple
      MOTIF := APPELS_SYSTEME.EN_SIMPLE( APPELS_SYSTEME.LIRE_DOUBLE( ITEM'ADDRESS ) );
      ERR_CODE := APPELS_SYSTEME.ECRIRE( FILE.ID, 4, MOTIF'ADDRESS );
    else
      ERR_CODE := APPELS_SYSTEME.ECRIRE( FILE.ID, SIZE_BYTES, ITEM'ADDRESS );
    end if;
    if  ERR_CODE < SIZE_BYTES  then raise USE_ERROR; end if;

  end	WRITE;
	-----


			-----------
  function		END_OF_FILE	( FILE :in FILE_TYPE )		return BOOLEAN
  is			-----------

    POS_BYTES	: INTEGER;
    SIZ_BYTES	: INTEGER;

  begin
    if  not FILE.IS_OPENED  then raise STATUS_ERROR; end if;
    if  FILE.MODE = OUT_FILE	  then raise MODE_ERROR;   end if;
    POS_BYTES := APPELS_SYSTEME.POSITION( FILE.ID );
    SIZ_BYTES := APPELS_SYSTEME.TAILLE( FILE.ID );
    return POS_BYTES >= SIZ_BYTES;

  end	END_OF_FILE;
	-----------


	--------------
end	SEQUENTIAL_IO;
	--------------
```

## `sequential_io.ads`

### FILE_TYPE (partie privee) : NAME_LEN, IS_TEMP

**Ancre**

```ada

  subtype FILE_NAME_BUFFER	is STRING( 1 .. 256 );

  type FILE_TYPE		is record
			  ID		: INTEGER		:= -1;
			  NAME		: FILE_NAME_BUFFER;
```

**Bloc à remplacer**

```ada
			  NAME_LEN	: POSITIVE;
			  IS_OPENED	: BOOLEAN		:= FALSE;
```

**Bloc à insérer à la place**

```ada
			  NAME_LEN	: NATURAL		:= 0;
			  IS_OPENED	: BOOLEAN		:= FALSE;
			  IS_TEMP		: BOOLEAN		:= FALSE;				-- lot 71 : detruit a CLOSE
```


## `text_io.adb`

### RESET : MODE_ERROR d'un fichier par defaut

**Ancre**

```ada

    end	CREATE_SYSTEM_CALL;
	------------------

  begin
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
```

**Bloc à insérer après l'ancre**

```ada
    if  ( FILE.SLOT = DEFAULT_OUTPUT.SLOT  and then  MODE /= OUT_FILE )				-- lot 71 (AI-00048, ce3102h) : le mode
      or else  ( FILE.SLOT = DEFAULT_INPUT.SLOT  and then  MODE /= IN_FILE )				-- d'un fichier par defaut ne change pas
    then
      raise MODE_ERROR;
    end if;
```


## `expander-expressions.adb`

### CODE_OBJECT_ADDRESS : objet ou parametre d'acces

**Ancre**

```ada
	PUT( tab & "LA" & tab & IMAGE( DEFN_LVL ) & ", " );
	REGIONS_PATH( DEFN );
	PUT_LINE( DEFN_STR & "_disp" );

        elsif  DEFN.TY in CLASS_PARAM_NAME  then
        -- Paramètre scalaire in : adresse de la copie locale.
```

**Bloc à remplacer**

```ada
	if  DEFN.TY = DN_IN_ID  and then  OBJ_TYPE.TY in CLASS_SCALAR  then
	  PUT_LINE( tab & "LVA" & tab & IMAGE( DEFN_LVL ) & ", -" & DEFN_STR & "_ofs" );

        -- Paramètre out/in_out scalaire : le slot contient déjà @destination.
	elsif  OBJ_TYPE.TY in CLASS_SCALAR  then
	  PUT_LINE( tab & "LA" & tab & IMAGE( DEFN_LVL ) & ", -" & DEFN_STR & "_ofs" );

        -- Paramètre composite : le slot contient @doublet ; on extrait data_ptr.
	else
	  PUT_LINE( tab & "LA" & tab & IMAGE( DEFN_LVL ) & ", -" & DEFN_STR & "_ofs" );
	  PUT_LINE( tab & "LA" & tab & ", 0" );
	end if;

        else
        -- Variable autonome.
	if  OBJ_TYPE.TY in CLASS_SCALAR  then
```

**Bloc à insérer à la place**

```ada
	if  DEFN.TY = DN_IN_ID  and then  ( OBJ_TYPE.TY in CLASS_SCALAR  or else  EST_ACCES( OBJ_TYPE ) )  then	--| lot 71 : un acces est
	  PUT_LINE( tab & "LVA" & tab & IMAGE( DEFN_LVL ) & ", -" & DEFN_STR & "_ofs" );					--| une cellule (LRM 13.7.2 :
													--| pas de dereference)

        -- Paramètre out/in_out scalaire : le slot contient déjà @destination.
	elsif  OBJ_TYPE.TY in CLASS_SCALAR  or else  EST_ACCES( OBJ_TYPE )  then
	  PUT_LINE( tab & "LA" & tab & IMAGE( DEFN_LVL ) & ", -" & DEFN_STR & "_ofs" );

        -- Paramètre composite : le slot contient @doublet ; on extrait data_ptr.
	else
	  PUT_LINE( tab & "LA" & tab & IMAGE( DEFN_LVL ) & ", -" & DEFN_STR & "_ofs" );
	  PUT_LINE( tab & "LA" & tab & ", 0" );
	end if;

        else
        -- Variable autonome.
	if  OBJ_TYPE.TY in CLASS_SCALAR  or else  EST_ACCES( OBJ_TYPE )  then
```


## `fichflt1.ada`

### temoin fichflt1.ada (nouveau)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
WITH REPORT; USE REPORT;
WITH SEQUENTIAL_IO, DIRECT_IO;
PROCEDURE FICHFLT1 IS
     -- LOT 71 : UN FLOTTANT SIMPLE (FLOAT) OCCUPE 4 OCTETS (IEEE SIMPLE) DANS UN
     -- FICHIER, UN LONG_FLOAT 8 ; BOOLEAN UN OCTET.  VALEURS RELUES EXACTEMENT
     -- (VALEURS EXACTES EN SIMPLE), DENORMALISE, NEGATIF, ZERO ; UNE VALEUR
     -- QUELCONQUE EST ARRONDIE A LA SIMPLE PRECISION ; FICHIER TEMPORAIRE.
     TYPE F5 IS DIGITS 5 RANGE -1.0E10 .. 1.0E10;
     PACKAGE SF IS NEW SEQUENTIAL_IO (FLOAT);
     PACKAGE DF IS NEW DIRECT_IO (F5);
     PACKAGE DL IS NEW DIRECT_IO (LONG_FLOAT);
     PACKAGE DB IS NEW DIRECT_IO (BOOLEAN);
     TYPE TABF IS ARRAY (1 .. 6) OF FLOAT;
     V : CONSTANT TABF := (0.0, 1.5, -3.25, 2.0 ** 120, 2.0 ** (-140), -1.0);
     S : SF.FILE_TYPE;
     D : DF.FILE_TYPE;
     L : DL.FILE_TYPE;
     B : DB.FILE_TYPE;
     X : FLOAT := 0.0;
     Y : F5;
     Z : LONG_FLOAT;
     Q : BOOLEAN;
BEGIN
     TEST ("FICHFLT1", "FLOAT SUR 4 OCTETS DANS LES FICHIERS");
     SF.CREATE (S, SF.OUT_FILE, "fichflt1_s.tmp");
     FOR I IN V'RANGE LOOP
          SF.WRITE (S, V (I));
     END LOOP;
     SF.CLOSE (S);
     DL.OPEN (L, DL.IN_FILE, "fichflt1_s.tmp");
     IF INTEGER (DL.SIZE (L)) /= 3 THEN FAILED ("TAILLE : 6 FLOAT /= 24 OCTETS"); END IF;
     DL.CLOSE (L);
     SF.OPEN (S, SF.IN_FILE, "fichflt1_s.tmp");
     FOR I IN V'RANGE LOOP
          SF.READ (S, X);
          IF X /= V (I) THEN FAILED ("FLOAT RELU" & INTEGER'IMAGE (I)); END IF;
     END LOOP;
     IF NOT SF.END_OF_FILE (S) THEN FAILED ("FIN DE FICHIER"); END IF;
     SF.RESET (S, SF.OUT_FILE);
     SF.WRITE (S, 0.1);
     SF.RESET (S, SF.IN_FILE);
     SF.READ (S, X);
     IF ABS (X - 0.1) > 0.1 * 2.0 ** (-23) THEN FAILED ("0.1 ARRONDI"); END IF;
     IF NOT SF.END_OF_FILE (S) THEN FAILED ("RESET OUT_FILE : ANCIEN CONTENU"); END IF;
     SF.DELETE (S);

     DF.CREATE (D);
     DF.WRITE (D, 2.5, 3);
     DF.WRITE (D, -7.0, 1);
     IF INTEGER (DF.SIZE (D)) /= 3 THEN FAILED ("DIRECT_IO F5 : SIZE"); END IF;
     DF.READ (D, Y, 3);
     IF Y /= 2.5 THEN FAILED ("DIRECT_IO F5 : READ 3"); END IF;
     DF.READ (D, Y, 1);
     IF Y /= -7.0 THEN FAILED ("DIRECT_IO F5 : READ 1"); END IF;
     DF.CLOSE (D);

     DL.CREATE (L);
     DL.WRITE (L, 1.0 / 3.0);
     DL.RESET (L);
     DL.READ (L, Z);
     IF Z /= 1.0 / 3.0 THEN FAILED ("LONG_FLOAT RELU"); END IF;
     DL.CLOSE (L);

     DB.CREATE (B);
     DB.WRITE (B, TRUE); DB.WRITE (B, FALSE); DB.WRITE (B, TRUE);
     IF INTEGER (DB.SIZE (B)) /= 3 THEN FAILED ("BOOLEAN : SIZE"); END IF;
     DB.READ (B, Q, 2);
     IF Q THEN FAILED ("BOOLEAN RELU"); END IF;
     DB.CLOSE (B);
     RESULT;
END FICHFLT1;
```


## `fichtmp1.ada`

### temoin fichtmp1.ada (nouveau)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
WITH REPORT; USE REPORT;
WITH SEQUENTIAL_IO, DIRECT_IO;
PROCEDURE FICHTMP1 IS
     -- LOT 71 : SEQUENTIAL_IO ET DIRECT_IO.  FICHIERS TEMPORAIRES (NOM NUL),
     -- DETRUITS A LA FERMETURE ; STATUS_ERROR (DEJA OUVERT, NON OUVERT) ;
     -- NAME_ERROR (OUVERTURE IMPOSSIBLE) ; MODE_ERROR ; ELEMENT D'ACCES
     -- (ITEM'ADDRESS D'UN ACCES, LRM 13.7.2) ; DEUX FICHIERS INTERNES SUR UN
     -- MEME FICHIER EXTERNE.
     TYPE ACC IS ACCESS INTEGER;
     PACKAGE SA IS NEW SEQUENTIAL_IO (ACC);
     PACKAGE DI IS NEW DIRECT_IO (INTEGER);
     PACKAGE SI IS NEW SEQUENTIAL_IO (INTEGER);
     F, G : SA.FILE_TYPE;
     D, E : DI.FILE_TYPE;
     S : SI.FILE_TYPE;
     P : ACC := NEW INTEGER'(7);
     Q : ACC;
     N : INTEGER;
BEGIN
     TEST ("FICHTMP1", "SEQUENTIAL_IO ET DIRECT_IO : TEMPORAIRES, EXCEPTIONS");

     SA.CREATE (F);
     SA.WRITE (F, P);
     SA.WRITE (F, NULL);
     SA.RESET (F, SA.IN_FILE);
     SA.READ (F, Q);
     IF Q /= P OR ELSE Q.ALL /= 7 THEN FAILED ("ACCES RELU"); END IF;
     SA.READ (F, Q);
     IF Q /= NULL THEN FAILED ("NULL RELU"); END IF;
     DECLARE
          NOM : CONSTANT STRING := SA.NAME (F);
     BEGIN
          SA.CLOSE (F);
          BEGIN
               SA.OPEN (G, SA.IN_FILE, NOM);
               FAILED ("TEMPORAIRE NON DETRUIT A CLOSE");
               SA.CLOSE (G);
          EXCEPTION
               WHEN SA.NAME_ERROR => NULL;
          END;
     END;

     BEGIN
          SA.CLOSE (F);
          FAILED ("STATUS_ERROR ATTENDU : CLOSE");
     EXCEPTION
          WHEN SA.STATUS_ERROR => NULL;
     END;
     BEGIN
          DI.DELETE (D);
          FAILED ("STATUS_ERROR ATTENDU : DELETE");
     EXCEPTION
          WHEN DI.STATUS_ERROR => NULL;
     END;
     BEGIN
          DI.OPEN (D, DI.IN_FILE, "fichtmp1_absent.tmp");
          FAILED ("NAME_ERROR ATTENDU : OPEN");
     EXCEPTION
          WHEN DI.NAME_ERROR => NULL;
     END;

     DI.CREATE (D, DI.INOUT_FILE, "fichtmp1_d.tmp");
     BEGIN
          DI.CREATE (D);
          FAILED ("STATUS_ERROR ATTENDU : CREATE");
     EXCEPTION
          WHEN DI.STATUS_ERROR => NULL;
     END;
     DI.WRITE (D, 11, 2);
     DI.OPEN (E, DI.IN_FILE, "fichtmp1_d.tmp");
     DI.READ (E, N, 2);
     IF N /= 11 THEN FAILED ("DEUX FICHIERS INTERNES"); END IF;
     BEGIN
          DI.WRITE (E, 3);
          FAILED ("MODE_ERROR ATTENDU : WRITE EN IN_FILE");
     EXCEPTION
          WHEN DI.MODE_ERROR => NULL;
     END;
     DI.CLOSE (E);
     DI.DELETE (D);

     SI.CREATE (S, SI.OUT_FILE);
     BEGIN
          IF SI.END_OF_FILE (S) THEN NULL; END IF;
          FAILED ("MODE_ERROR ATTENDU : END_OF_FILE EN OUT_FILE");
     EXCEPTION
          WHEN SI.MODE_ERROR => NULL;
     END;
     SI.CLOSE (S);
     RESULT;
END FICHTMP1;
```


## `txtdef1.ada`

### temoin txtdef1.ada (nouveau)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
WITH REPORT; USE REPORT;
WITH TEXT_IO; USE TEXT_IO;
PROCEDURE TXTDEF1 IS
     -- LOT 71 (AI-00048) : RESET NE CHANGE PAS LE MODE DU FICHIER DE SORTIE OU
     -- D'ENTREE PAR DEFAUT (MODE_ERROR) ; RESET SANS CHANGER DE MODE PERMIS.
     F : FILE_TYPE;
     S : STRING (1 .. 10);
     L : NATURAL;
BEGIN
     TEST ("TXTDEF1", "RESET D'UN FICHIER PAR DEFAUT");
     CREATE (F, OUT_FILE);
     SET_OUTPUT (F);
     BEGIN
          RESET (F, IN_FILE);
          SET_OUTPUT (STANDARD_OUTPUT);
          FAILED ("MODE_ERROR ATTENDU (SORTIE PAR DEFAUT)");
     EXCEPTION
          WHEN MODE_ERROR => NULL;
     END;
     RESET (F, OUT_FILE);
     PUT_LINE (F, "ABC");
     SET_OUTPUT (STANDARD_OUTPUT);
     RESET (F, IN_FILE);
     SET_INPUT (F);
     BEGIN
          RESET (F, OUT_FILE);
          FAILED ("MODE_ERROR ATTENDU (ENTREE PAR DEFAUT)");
     EXCEPTION
          WHEN MODE_ERROR => NULL;
     END;
     GET_LINE (S, L);
     IF S (1 .. L) /= "ABC" THEN FAILED ("LIGNE RELUE"); END IF;
     SET_INPUT (STANDARD_INPUT);
     CLOSE (F);
     RESULT;
END TXTDEF1;
```

