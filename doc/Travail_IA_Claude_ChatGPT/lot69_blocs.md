# Lot 69 : runtime générique par copie (temps 2b)

*1er décembre 2026, après le lot 68 (commit `5fe62494`). Temps 2b de la note `claude/conception_generiques_temps2.md` ; réalisation et écarts au § 8 de la note.*

**Ce que fait le lot.**

- **Génériques déclarés dans un paquetage de bibliothèque** (`TEXT_IO.INTEGER_IO`, `FLOAT_IO`, `FIXED_IO`, et ceux de l'utilisateur, c83024e) : instanciés par copie. LIB_PHASE charge le `.BDY` du paquetage quand la compilation mentionne un de ses génériques (`GENERIQUE_MENTIONNE`, par `FIND_SYM` : `TEXT_IO.BDY` fait plus de 500 Ko et presque tout withe TEXT_IO). SEM_PHASE note une fiche par corps générique de la partie déclarative du corps du paquetage, sur l'intervalle de son **sous-arbre** dans le `.BDY` (`FIN_DU_SOUS_ARBRE` : WRITE_LIB écrit l'unité par recopie en profondeur, chaque nœud alloué à sa première visite) ; seuls les nœuds de ce sous-arbre sont remis à l'état du frontal : le reste du corps du paquetage (sous-programmes et variables appelés ou lus par la copie) garde ses étiquettes.
- **SEQUENTIAL_IO et DIRECT_IO** : instanciés par copie. Leurs corps n'ont plus de code machine : le niveau statique et la place du GFP y étaient figés (`LVL => 2`, `OFS => -24` « après le GFP »), faux dans une copie compilée à la profondeur de l'instance. Les appels système passent par un **nouveau paquetage de bibliothèque `APPELS_SYSTEME`** (neuf fonctions de niveau 1, mêmes macros et même ordre d'empilement qu'avant) ; `DIRECT_IO` et `SEQUENTIAL_IO` sont donnés en **modules entiers**.
- **TEXT_IO.FLOAT_IO** : les calculs internes se font en `LONG_FLOAT` (dans une copie, `NUM` est le sous-type actuel : `FL RANGE -3.0 .. 3.0` faisait lever CONSTRAINT_ERROR à `VAL * 10.0`) ; `CONVERTIR` arrondit au double comme les littéraux (`NUM'MACHINE_MANTISSA`, exact dans une copie, vaut 24 pour un type de 6 chiffres au plus) ; `GET` sur chaîne change CONSTRAINT_ERROR (valeur hors du sous-type) en DATA_ERROR.
- **TEXT_IO.ENUMERATION_IO reste au modèle partagé** (son corps lit les images par le GFP en code machine) : il ne peut passer à `ENUM'IMAGE` qu'au lot 70 (amorçage, § 8.3 de la note). Ce lot prépare ce passage : l'expanseur ne plante plus sur `ENUM'IMAGE` d'un formel dans un corps générique partagé (image de position).
- **Expanseur** : `'AFT` et `'FORE` d'une copie (préfixe devenu l'actuel) ; un corps copié du `.BDY` ne réémet plus la spécification de l'instance (`CODE_PACKAGE_BODY`) ; `X'ADDRESS` d'un paramètre ou d'un objet de type privé à vue pleine scalaire (vue pleine).

**Fichiers hors sources du compilateur.** `bin/comp_PREDEFS` (`appels_systeme.ads` après `io_exceptions.ads`, `appels_systeme.adb` après `text_io.adb`), `bin/ADA__LIB/TLALOC.X86_64LFAS` (inclusion de `APPELS_SYSTEME.FINC`), et la liste `PREDEFS` de `acvc_campagne/campagne_acvc.py` (hors dépôt ; doc du projet `claude/outils/campagne_acvc.py` mise à jour). `tests_TLALOC/comp_PREDEFS` et les copies du runtime de `tests_TLALOC` (anciennes) ne sont pas touchés.

**Chiffres.** T1 et T2 : 1 252 → **1 258** PASSED (+6 : c83024e, ce2201f, ce2401f, ce3804d, ce3806c, ce3806f), **0 perdu**. 126 témoins avec T1 et T2. Point fixe 10 249 216 octets. **Le code produit de TLALOC change** (ses instances de `SEQUENTIAL_IO`, `DIRECT_IO`, `INTEGER_IO`, `FLOAT_IO` sont des copies) : T2 du lot 68 sur ces sources, `T_a` (10 229 672) ≠ T2t, expliqué ; `T_b` = T2t. fasmg assemble TLALOC entier (10 258 632 octets), T2 assemblé vérifié sur quatre témoins.

**Amorçage.** Le T2 du lot 68 compile tout (runtime compris) et donne le même T2 (`T_b` = T2t) : les nouveaux corps génériques marchent aussi au modèle partagé (vérifié en campagne partielle avec le compilateur du lot 68 et ce runtime).

**Témoins.** `fichgen1` (SEQUENTIAL_IO et DIRECT_IO à deux profondeurs, élément privé), `tiogen1` (génériques de TEXT_IO, sous-types contraints, défauts d'un fixe), `genpaq1` (+ `genpaq1_0` : générique d'un paquetage de bibliothèque compilé à part, état du corps du paquetage).

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `TLALOC.X86_64LFAS`

### Inclusions en tête (APPELS_SYSTEME avant DIRECT_IO)

**Ancre**

```ada
	EXC_MACH	0, EXC_CTX0__dat
	LCA	exc_uncaught_
	SA	0, EXC_CTX0__dat + _EXCEPTION_CONTEXT.DISPATCH
	LVA	0, EXC_CTX0__dat
	SA	0, EXCEPTIONS_TOP_CTX_disp

```

**Bloc à insérer après l'ancre**

```ada
if ~ definite APPELS_SYSTEME
include 'APPELS_SYSTEME.FINC'
end if
```


## `appels_systeme.adb`

### Fichier entier (nouveau)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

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

			-----
  function		CREER		( NOM :STRING )		return INTEGER
  is			-----
  begin
    ASM_OP_2'( OPCODE => LA, LVL => 1, OFS => -8 );							-- @descripteur de NOM
    ASM_OP_0'( OPCODE => SYS_FILE_CREATE );
    ASM_OP_2'( OPCODE => SD, LVL => 1, OFS => -16 );							-- descripteur de fichier

  end	CREER;
	-----


			------
  function		OUVRIR		( NOM :STRING )		return INTEGER
  is			------
  begin
    ASM_OP_2'( OPCODE => LA, LVL => 1, OFS => -8 );							-- @descripteur de NOM
    ASM_OP_0'( OPCODE => SYS_FILE_OPEN );
    ASM_OP_2'( OPCODE => SD, LVL => 1, OFS => -16 );							-- descripteur de fichier

  end	OUVRIR;
	------


			------
  function		FERMER		( ID :INTEGER )		return INTEGER
  is			------
  begin
    ASM_OP_2'( OPCODE => Ld, LVL => 1, OFS => -8 );							-- ID
    ASM_OP_0'( OPCODE => SYS_FILE_CLOSE );
    ASM_OP_2'( OPCODE => SD, LVL => 1, OFS => -16 );

  end	FERMER;
	------


			--------
  function		DETRUIRE		( NOM :STRING )		return INTEGER
  is			--------
  begin
    ASM_OP_2'( OPCODE => LA, LVL => 1, OFS => -8 );							-- @descripteur de NOM
    ASM_OP_0'( OPCODE => SYS_FILE_DELETE );
    ASM_OP_2'( OPCODE => SD, LVL => 1, OFS => -16 );

  end	DETRUIRE;
	--------


			-----------
  function		POSITIONNER	( ID :INTEGER; POSITION :INTEGER )	return INTEGER
  is			-----------
  begin
    ASM_OP_2'( OPCODE => Ld, LVL => 1, OFS => -16 );							-- POSITION en octets
    ASM_OP_2'( OPCODE => Ld, LVL => 1, OFS => -8 );							-- ID
    ASM_OP_0'( OPCODE => SYS_FILE_SET_POS );
    ASM_OP_2'( OPCODE => SD, LVL => 1, OFS => -24 );

  end	POSITIONNER;
	-----------


			--------
  function		POSITION		( ID :INTEGER )		return INTEGER
  is			--------
  begin
    ASM_OP_2'( OPCODE => Ld, LVL => 1, OFS => -8 );							-- ID
    ASM_OP_0'( OPCODE => SYS_FILE_GET_POS );
    ASM_OP_2'( OPCODE => SD, LVL => 1, OFS => -16 );

  end	POSITION;
	--------


			------
  function		TAILLE		( ID :INTEGER )		return INTEGER
  is			------
  begin
    ASM_OP_2'( OPCODE => Ld, LVL => 1, OFS => -8 );							-- ID
    ASM_OP_0'( OPCODE => SYS_FILE_GET_SIZE );
    ASM_OP_2'( OPCODE => SD, LVL => 1, OFS => -16 );

  end	TAILLE;
	------


			----
  function		LIRE		( ID :INTEGER; LONGUEUR :INTEGER; ADR :SYSTEM.ADDRESS )	return INTEGER
  is			----
  begin
    ASM_OP_2'( OPCODE => Ld, LVL => 1, OFS => -16 );							-- LONGUEUR en octets
    ASM_OP_2'( OPCODE => La, LVL => 1, OFS => -24 );							-- ADR, adresse de la zone destination
    ASM_OP_2'( OPCODE => Ld, LVL => 1, OFS => -8 );							-- ID
    ASM_OP_0'( OPCODE => SYS_FILE_READ );
    ASM_OP_2'( OPCODE => SD, LVL => 1, OFS => -32 );							-- nombre d'octets lus

  end	LIRE;
	----


			------
  function		ECRIRE		( ID :INTEGER; LONGUEUR :INTEGER; ADR :SYSTEM.ADDRESS )	return INTEGER
  is			------
  begin
    ASM_OP_2'( OPCODE => Ld, LVL => 1, OFS => -16 );							-- LONGUEUR en octets
    ASM_OP_2'( OPCODE => La, LVL => 1, OFS => -24 );							-- ADR, adresse de la zone source
    ASM_OP_2'( OPCODE => Ld, LVL => 1, OFS => -8 );							-- ID
    ASM_OP_0'( OPCODE => SYS_FILE_WRITE );
    ASM_OP_2'( OPCODE => SD, LVL => 1, OFS => -32 );

  end	ECRIRE;
	------


	--------------
end	APPELS_SYSTEME;
	--------------
```


## `appels_systeme.ads`

### Fichier entier (nouveau)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
with SYSTEM;
					--------------
	package			APPELS_SYSTEME
is					--------------
--|
--|	Lot 69 (temps 2 des generiques) : appels systeme des fichiers de SEQUENTIAL_IO et
--|	DIRECT_IO.  Leurs corps generiques sont copies a chaque instance et compiles comme du
--|	code ordinaire, a la profondeur de l'instance : le code machine, qui designe son cadre
--|	par un niveau statique fige, ne peut pas y rester.  Il est ici, dans des fonctions de
--|	bibliotheque (niveau 1), comme les appels de TEXT_IO dans son propre corps.
--|	Chaque fonction rend le resultat de l'appel systeme : descripteur ou nombre d'octets,
--|	negatif en cas d'echec.
--|

  function  CREER		( NOM :STRING )						return INTEGER;
  function  OUVRIR		( NOM :STRING )						return INTEGER;
  function  FERMER		( ID :INTEGER )						return INTEGER;
  function  DETRUIRE		( NOM :STRING )						return INTEGER;

  function  POSITIONNER	( ID :INTEGER; POSITION :INTEGER )				return INTEGER;	-- octets depuis le debut
  function  POSITION		( ID :INTEGER )						return INTEGER;
  function  TAILLE		( ID :INTEGER )						return INTEGER;

  function  LIRE		( ID :INTEGER; LONGUEUR :INTEGER; ADR :SYSTEM.ADDRESS )	return INTEGER;
  function  ECRIRE		( ID :INTEGER; LONGUEUR :INTEGER; ADR :SYSTEM.ADDRESS )	return INTEGER;

	--------------
end	APPELS_SYSTEME;
	--------------
```


## `comp_PREDEFS`

### Liste des unités prédéfinies

**Ancre**

```ada

./$AdaC _standrd.ads
./$AdaC system.ads
./$AdaC machine_code.ads
./$AdaC calendar.ads
./$AdaC io_exceptions.ads
```

**Bloc à remplacer**

```ada
./$AdaC text_io.ads
./$AdaC direct_io.ads
./$AdaC sequential_io.ads
./$AdaC unchecked_conversion.ads
./$AdaC unchecked_deallocation.ads

./$AdaC _standrd.adb
./$AdaC calendar.adb
./$AdaC text_io.adb
```

**Bloc à insérer à la place**

```ada
./$AdaC appels_systeme.ads
./$AdaC text_io.ads
./$AdaC direct_io.ads
./$AdaC sequential_io.ads
./$AdaC unchecked_conversion.ads
./$AdaC unchecked_deallocation.ads

./$AdaC _standrd.adb
./$AdaC calendar.adb
./$AdaC text_io.adb
./$AdaC appels_systeme.adb
```


## `direct_io.adb`

### Module entier (remplace le fichier)

Corps générique réécrit : plus de code machine, les appels système passent par `APPELS_SYSTEME`. Le reste du corps est inchangé (voir le patch pour le détail ligne à ligne).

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
    ERR_OR_ID := APPELS_SYSTEME.CREER( NAME );
    if  ERR_OR_ID >= 0  then
      FILE.ID := ERR_OR_ID;
      FILE.NAME( 1 .. NAME'LENGTH ) := NAME;
      FILE.NAME_LEN := NAME'LENGTH;
      FILE.IS_OPENED := TRUE;
      FILE.MODE := MODE;
      FILE.INDEX := 1;
      FILE.AT_END_OF_FILE := FALSE;
    end if;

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
    ERR_OR_ID := APPELS_SYSTEME.OUVRIR( NAME );
    if  ERR_OR_ID >= 0  then
      FILE.ID := ERR_OR_ID;
      FILE.NAME( 1 .. NAME'LENGTH ) := NAME;
      FILE.NAME_LEN := NAME'LENGTH;
      FILE.IS_OPENED := TRUE;
      FILE.MODE := MODE;
      FILE.INDEX := 1;
      FILE.AT_END_OF_FILE := FALSE;
    end if;

  end	OPEN;
	----


			-----
  procedure		CLOSE		( FILE :in out FILE_TYPE )
  is			-----

    ERR_CODE	: INTEGER;

  begin
    ERR_CODE := APPELS_SYSTEME.FERMER( FILE.ID );
    FILE.ID := -1;
    FILE.IS_OPENED := FALSE;

  end	CLOSE;
	-----


			------
  procedure		DELETE		( FILE :in out FILE_TYPE )
  is			------

    ERR_CODE	: INTEGER;

  begin
    CLOSE( FILE );
    ERR_CODE := APPELS_SYSTEME.DETRUIRE( FILE.NAME( 1 .. FILE.NAME_LEN ) );
    FILE.IS_OPENED := FALSE;

  end	DELETE;
	------


			-----
  procedure		RESET		( FILE :in out FILE_TYPE; MODE :in FILE_MODE )
  is			-----

    ERR_CODE	: INTEGER;

  begin
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    ERR_CODE := APPELS_SYSTEME.POSITIONNER( FILE.ID, 0 );
    FILE.MODE := MODE;
    FILE.INDEX := 1;
    FILE.AT_END_OF_FILE := FALSE;

  end	RESET;
	-----


			-----
  procedure		RESET		( FILE :in out FILE_TYPE )
  is			-----
  begin
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    RESET( FILE, FILE.MODE );

  end	RESET;
	-----


			----
  function		MODE		( FILE :in FILE_TYPE )		return FILE_MODE
  is			----
  begin
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    return FILE.MODE;

  end	MODE;
	----


			----
  function		NAME		( FILE :in FILE_TYPE )		return STRING
  is			----
  begin
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    return FILE.NAME( 1 .. FILE.NAME_LEN );

  end	NAME;
	----


			----
  function		FORM		( FILE :in FILE_TYPE )		return STRING
  is			----
  begin
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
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
    SIZE_BYTES	: INTEGER := ELEMENT_TYPE'SIZE / SYSTEM.STORAGE_UNIT;
    DUMMY : INTEGER;

  begin
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  FILE.MODE = OUT_FILE  then raise MODE_ERROR; end if;
    if  INTEGER( FROM ) <= 0  then raise USE_ERROR; end if;

    DUMMY	     := APPELS_SYSTEME.POSITIONNER( FILE.ID, ( INTEGER( FROM ) - 1 ) * SIZE_BYTES );
    BYTES_READ := APPELS_SYSTEME.LIRE( FILE.ID, SIZE_BYTES, ITEM'ADDRESS );
    if  BYTES_READ < SIZE_BYTES  then
      raise END_ERROR;
    end if;

  end	READ;
	----


			----
  procedure		READ		( FILE :in  FILE_TYPE;
					  ITEM :out ELEMENT_TYPE
					)
  is			----

    BYTES_READ	: INTEGER;
    SIZE_BYTES	: INTEGER := ELEMENT_TYPE'SIZE / SYSTEM.STORAGE_UNIT;

  begin
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  FILE.MODE = OUT_FILE  then raise MODE_ERROR; end if;
				-- Lit a la position courante du fichier (qui est l'index courant)
    BYTES_READ := APPELS_SYSTEME.LIRE( FILE.ID, SIZE_BYTES, ITEM'ADDRESS );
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
    SIZE_BYTES	: INTEGER := ELEMENT_TYPE'SIZE / SYSTEM.STORAGE_UNIT;
    DUMMY : INTEGER;

  begin
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  FILE.MODE = IN_FILE  then raise MODE_ERROR; end if;
    if  INTEGER( TO ) <= 0  then raise USE_ERROR; end if;

    DUMMY	   := APPELS_SYSTEME.POSITIONNER( FILE.ID, ( INTEGER( TO ) - 1 ) * SIZE_BYTES );
    ERR_CODE := APPELS_SYSTEME.ECRIRE( FILE.ID, SIZE_BYTES, ITEM'ADDRESS );

  end	WRITE;
	-----


			-----
  procedure		WRITE		( FILE :in FILE_TYPE;
					  ITEM :in ELEMENT_TYPE )
  is			-----

    ERR_CODE	: INTEGER;
    SIZE_BYTES	: INTEGER := ELEMENT_TYPE'SIZE / SYSTEM.STORAGE_UNIT;

  begin
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  FILE.MODE = IN_FILE  then raise MODE_ERROR; end if;
				-- Ecrit a la position courante
    ERR_CODE := APPELS_SYSTEME.ECRIRE( FILE.ID, SIZE_BYTES, ITEM'ADDRESS );

  end	WRITE;
	-----


			---------
  procedure		SET_INDEX ( FILE :in FILE_TYPE; TO :in POSITIVE_COUNT )
  is			---------

    ERR_CODE	: INTEGER;
    SIZE_BYTES	: INTEGER := ELEMENT_TYPE'SIZE / SYSTEM.STORAGE_UNIT;

  begin
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  INTEGER( TO ) <= 0  then raise USE_ERROR; end if;
				-- Repositionne physiquement le fichier ; INDEX() lira la
				-- nouvelle position via lseek SEEK_CUR.
    ERR_CODE := APPELS_SYSTEME.POSITIONNER( FILE.ID, ( INTEGER( TO ) - 1 ) * SIZE_BYTES );

  end	SET_INDEX;
	---------


			-----
  function		INDEX		( FILE :in FILE_TYPE )		return POSITIVE_COUNT
  is			-----

    BYTES		: INTEGER;
    SIZE_BYTES	: INTEGER := ELEMENT_TYPE'SIZE / SYSTEM.STORAGE_UNIT;

  begin
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    BYTES := APPELS_SYSTEME.POSITION( FILE.ID );
				-- INDEX en base 1 : position 0 octet -> index 1
    return POSITIVE_COUNT( ( BYTES / SIZE_BYTES ) + 1 );

  end	INDEX;
	-----


			----
  function		SIZE		( FILE :in FILE_TYPE )		return COUNT
  is			----

    BYTES		: INTEGER;
    SIZE_BYTES	: INTEGER := ELEMENT_TYPE'SIZE / SYSTEM.STORAGE_UNIT;

  begin
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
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
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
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


## `sequential_io.adb`

### Module entier (remplace le fichier)

Corps générique réécrit : plus de code machine, les appels système passent par `APPELS_SYSTEME`. Le reste du corps est inchangé (voir le patch pour le détail ligne à ligne).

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
    ERR_OR_ID := APPELS_SYSTEME.CREER( NAME );
    if  ERR_OR_ID >= 0  then
      FILE.ID := ERR_OR_ID;
      FILE.NAME( 1 .. NAME'LENGTH ) := NAME;
      FILE.NAME_LEN := NAME'LENGTH;
      FILE.IS_OPENED := TRUE;
      FILE.MODE := MODE;
      FILE.AT_END_OF_FILE := FALSE;
    end if;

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

    ERR_OR_ID := APPELS_SYSTEME.OUVRIR( NAME );
    if  ERR_OR_ID >= 0  then
      FILE.ID := ERR_OR_ID;
      FILE.NAME( 1 .. NAME'LENGTH ) := NAME;
      FILE.NAME_LEN := NAME'LENGTH;
      FILE.IS_OPENED := TRUE;
      FILE.MODE := MODE;
      FILE.AT_END_OF_FILE := FALSE;
    else
      raise NAME_ERROR;										-- LRM 14.2.1(7) : ouverture impossible
    end if;

  end	OPEN;
	----


			-----
  procedure		CLOSE		( FILE :in out FILE_TYPE )
  is			-----

    ERR_CODE	: INTEGER;

  begin
    ERR_CODE := APPELS_SYSTEME.FERMER( FILE.ID );
    FILE.ID := -1;
    FILE.IS_OPENED := FALSE;

  end	CLOSE;
	-----


			------
  procedure		DELETE		( FILE :in out FILE_TYPE )
  is			------

    ERR_CODE	: INTEGER;

  begin
    CLOSE( FILE );
    ERR_CODE := APPELS_SYSTEME.DETRUIRE( FILE.NAME( 1 .. FILE.NAME_LEN ) );
    FILE.IS_OPENED := FALSE;

  end	DELETE;
	------


			-----
  procedure		RESET		( FILE :in out FILE_TYPE; MODE :in FILE_MODE )
  is			-----

    ERR_CODE	: INTEGER;

  begin
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    ERR_CODE := APPELS_SYSTEME.POSITIONNER( FILE.ID, 0 );
    FILE.MODE := MODE;
    FILE.AT_END_OF_FILE := FALSE;

  end	RESET;
	-----


			-----
  procedure		RESET		( FILE :in out FILE_TYPE )
  is			-----
  begin
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    RESET( FILE, FILE.MODE );

  end	RESET;
	-----


			----
  function		MODE		( FILE :in FILE_TYPE )		return FILE_MODE
  is			----
  begin
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    return FILE.MODE;

  end	MODE;
	----


			----
  function		NAME		( FILE :in FILE_TYPE )		return STRING
  is			----
  begin
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    return FILE.NAME( 1 .. FILE.NAME_LEN );

  end	NAME;
	----


			----
  function		FORM		( FILE :in FILE_TYPE )		return STRING
  is			----
  begin
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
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
    SIZE_BYTES	: INTEGER := ELEMENT_TYPE'SIZE / SYSTEM.STORAGE_UNIT;

  begin
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  FILE.MODE = OUT_FILE	  then raise MODE_ERROR;   end if;
    if  FILE.AT_END_OF_FILE	  then raise END_ERROR;    end if;
				-- Lit a la position courante (avancement sequentiel)
    BYTES_READ := APPELS_SYSTEME.LIRE( FILE.ID, SIZE_BYTES, ITEM'ADDRESS );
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
    SIZE_BYTES	: INTEGER := ELEMENT_TYPE'SIZE / SYSTEM.STORAGE_UNIT;

  begin
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  FILE.MODE = IN_FILE	  then raise MODE_ERROR;   end if;
				-- Ecrit a la position courante (avancement sequentiel)
    ERR_CODE := APPELS_SYSTEME.ECRIRE( FILE.ID, SIZE_BYTES, ITEM'ADDRESS );

  end	WRITE;
	-----


			-----------
  function		END_OF_FILE	( FILE :in FILE_TYPE )		return BOOLEAN
  is			-----------

    POS_BYTES	: INTEGER;
    SIZ_BYTES	: INTEGER;

  begin
    if  FILE.IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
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


## `text_io.adb`

### FLOAT_IO.PUT (fichier) : valeur de travail en LONG_FLOAT

**Ancre**

```ada
					  EXP  :in FIELD		:= DEFAULT_EXP
					)
    is			---

      AFT_EFF		: FIELD		:= AFT + BOOLEAN'POS( AFT = 0 );		-- LRM 14.3.8 : un chiffre au moins apres le point

```

**Bloc à remplacer**

```ada
      VAL		: NUM		:= ITEM;
      IS_NEGATIVE	: BOOLEAN		:= ITEM < 0.0;
      E		: INTEGER		:= 0;
      DIGIT	: INTEGER;
      FORE_LEN	: NATURAL;

    begin
      DEBUT_ELEMENT( FILE );										-- LRM 14.3.5 : LAYOUT_ERROR, NEW_LINE
      -- Traiter le signe
      if  IS_NEGATIVE  then
        VAL := -ITEM;
```

**Bloc à insérer à la place**

```ada
      VAL		: LONG_FLOAT	:= LONG_FLOAT( ITEM );					-- lot 69 : calculs hors du sous-type NUM
      IS_NEGATIVE	: BOOLEAN		:= ITEM < 0.0;
      E		: INTEGER		:= 0;
      DIGIT	: INTEGER;
      FORE_LEN	: NATURAL;

    begin
      DEBUT_ELEMENT( FILE );										-- LRM 14.3.5 : LAYOUT_ERROR, NEW_LINE
      -- Traiter le signe
      if  IS_NEGATIVE  then
        VAL := -VAL;
```

### FLOAT_IO.PUT (fichier) : arrondi

**Ancre**

```ada
      end if;

      -- Arrondir la mantisse au nombre de chiffres demandes.
      -- L'extraction ulterieure des chiffres est volontairement tronquee : floor(VAL), VAL >= 0.0,
      -- car la conversion Ada INTEGER(VAL) arrondit au plus proche (LRM 4.6(7)).
      declare
```

**Bloc à remplacer**

```ada
        ROUNDING	: NUM	:= 0.5;
```

**Bloc à insérer à la place**

```ada
        ROUNDING	: LONG_FLOAT	:= 0.5;
```

### FLOAT_IO.PUT (fichier) : chiffres

**Ancre**

```ada
      if  IS_NEGATIVE  then
        PUT( FILE, '-' );
      end if;

      -- Chiffre avant le point decimal
      DIGIT := INTEGER( VAL );
```

**Bloc à remplacer**

```ada
      if  NUM( DIGIT ) > VAL  then DIGIT := DIGIT - 1; end if;			-- floor
      if  DIGIT > 9  then DIGIT := 9; end if;				-- securite arrondi
      if  DIGIT < 0  then DIGIT := 0; end if;
      PUT( FILE, CHARACTER'VAL( CHARACTER'POS( '0' ) + DIGIT ) );
      VAL := ( VAL - NUM( DIGIT ) ) * 10.0;

      -- Point decimal
      PUT( FILE, '.' );

      -- Chiffres apres le point
      for  I in 1 .. AFT_EFF  loop
        DIGIT := INTEGER( VAL );
        if  NUM( DIGIT ) > VAL  then DIGIT := DIGIT - 1; end if;		-- floor
        if  DIGIT > 9  then DIGIT := 9; end if;
        if  DIGIT < 0  then DIGIT := 0; end if;
        PUT( FILE, CHARACTER'VAL( CHARACTER'POS( '0' ) + DIGIT ) );
        VAL := ( VAL - NUM( DIGIT ) ) * 10.0;
```

**Bloc à insérer à la place**

```ada
      if  LONG_FLOAT( DIGIT ) > VAL  then DIGIT := DIGIT - 1; end if;			-- floor
      if  DIGIT > 9  then DIGIT := 9; end if;				-- securite arrondi
      if  DIGIT < 0  then DIGIT := 0; end if;
      PUT( FILE, CHARACTER'VAL( CHARACTER'POS( '0' ) + DIGIT ) );
      VAL := ( VAL - LONG_FLOAT( DIGIT ) ) * 10.0;

      -- Point decimal
      PUT( FILE, '.' );

      -- Chiffres apres le point
      for  I in 1 .. AFT_EFF  loop
        DIGIT := INTEGER( VAL );
        if  LONG_FLOAT( DIGIT ) > VAL  then DIGIT := DIGIT - 1; end if;		-- floor
        if  DIGIT > 9  then DIGIT := 9; end if;
        if  DIGIT < 0  then DIGIT := 0; end if;
        PUT( FILE, CHARACTER'VAL( CHARACTER'POS( '0' ) + DIGIT ) );
        VAL := ( VAL - LONG_FLOAT( DIGIT ) ) * 10.0;
```

### FLOAT_IO.CONVERTIR : précision du double

**Ancre**

```ada
      --
      --   MIN_NORMAL_E   = -1022
      --   MAX_NORMAL_E   =  1023
      --   MIN_SUB_E      = -1074
      ------------------------------------------------------------------

```

**Bloc à remplacer**

```ada
      P             : constant INTEGER := NUM'MACHINE_MANTISSA;
      MIN_NORMAL_E  : constant INTEGER := NUM'MACHINE_EMIN - 1;
      MAX_NORMAL_E  : constant INTEGER := NUM'MACHINE_EMAX - 1;
      MIN_SUB_E     : constant INTEGER := NUM'MACHINE_EMIN - P;
```

**Bloc à insérer à la place**

```ada
      -- Lot 69 : arrondi au double, representation de tout type flottant (comme les
      -- litteraux) ; NUM'MACHINE_MANTISSA, exact dans une instance copiee, vaut 24
      -- pour un type de 6 chiffres au plus : l'image relue differerait du litteral.
      P             : constant INTEGER := LONG_FLOAT'MACHINE_MANTISSA;
      MIN_NORMAL_E  : constant INTEGER := LONG_FLOAT'MACHINE_EMIN - 1;
      MAX_NORMAL_E  : constant INTEGER := LONG_FLOAT'MACHINE_EMAX - 1;
      MIN_SUB_E     : constant INTEGER := LONG_FLOAT'MACHINE_EMIN - P;
```

### FLOAT_IO.CONVERTIR : valeur de travail

**Ancre**

```ada
      K               : INTEGER;

      Q               : LONG_INTEGER;

      TWO_P           : LONG_INTEGER;

```

**Bloc à remplacer**

```ada
      V               : NUM;
```

**Bloc à insérer à la place**

```ada
      V               : LONG_FLOAT;						-- lot 69 : hors du sous-type NUM
```

### FLOAT_IO.CONVERTIR.MAKE_FLOAT

**Ancre**

```ada
      -- en arithmetique binaire IEEE tant que les subnormaux sont
      -- conserves.
      ------------------------------------------------------------------

      function MAKE_FLOAT
        ( Q     : LONG_INTEGER;
```

**Bloc à remplacer**

```ada
          SHIFT : INTEGER ) return NUM
      is
        V : NUM;
      begin
        if Q = 0 then
          return 0.0;
        end if;

        V := NUM( Q );
```

**Bloc à insérer à la place**

```ada
          SHIFT : INTEGER ) return LONG_FLOAT
      is
        V : LONG_FLOAT;
      begin
        if Q = 0 then
          return 0.0;
        end if;

        V := LONG_FLOAT( Q );
```

### FLOAT_IO.CONVERTIR : résultat converti en NUM

**Ancre**

```ada

      ----------------------------------------------------------------
      -- Signe final
      ----------------------------------------------------------------

      if NEG then
```

**Bloc à remplacer**

```ada
        ITEM := -V;
      else
        ITEM := V;
```

**Bloc à insérer à la place**

```ada
        ITEM := NUM( -V );
      else
        ITEM := NUM( V );
```

### FLOAT_IO.GET (chaîne) : DATA_ERROR hors du sous-type

**Ancre**

```ada
      DEBUT, FIN		: INTEGER;
      V			: NUM;
      L			: POSITIVE;

    begin
      ANALYSER( FROM, LEX_REEL, DEBUT, FIN );							-- END_ERROR, DATA_ERROR (syntaxe)
```

**Bloc à remplacer**

```ada
      CONVERTIR( FROM( DEBUT .. FIN ), V, L );							-- DATA_ERROR (base, chiffre)
        if  L /= FIN  then raise DATA_ERROR; end if;
      -- LRM 14.3.8 : DATA_ERROR si V est hors du sous-type NUM. NUM'FIRST et
      -- NUM'LAST d'un formel reel ne sont pas compiles dans le corps generique
      -- (ils rendent 0) : controle differe a la session des generiques.
```

**Bloc à insérer à la place**

```ada
      begin
        CONVERTIR( FROM( DEBUT .. FIN ), V, L );							-- DATA_ERROR (base, chiffre)
      exception
        when CONSTRAINT_ERROR =>  raise DATA_ERROR;							-- LRM 14.3.8 : hors du sous-type NUM
      end;											-- (lot 69 : instance copiee, la conversion
        if  L /= FIN  then raise DATA_ERROR; end if;						-- finale de CONVERTIR controle NUM)
```


## `idl-lib_phase.adb`

### CHARGER_CORPS_GENERIQUES (commentaire)

**Ancre**

```ada

				------------------------
  procedure			CHARGER_CORPS_GENERIQUES	( COMP_UNIT :TREE )
				------------------------
  is
--|	LOT 68 (TEMPS 2 DES GENERIQUES) : UNE UNITE GENERIQUE DE BIBLIOTHEQUE, HORS RUNTIME, EST INSTANCIEE PAR COPIE
```

**Bloc à insérer après l'ancre**

```ada
--|	(LOT 69 : SEQUENTIAL_IO ET DIRECT_IO AUSSI, ET LES GENERIQUES DE TEXT_IO : LE .BDY D'UN PAQUETAGE QUI EN DECLARE)
```

### GENERIQUE_MENTIONNE (nouveau, avant CHARGER_CORPS)

**Ancre**

```ada
        end if;
      end loop;
      return FALSE;
    end	EST_DANS;
	------------

```

**Bloc à remplacer**

```ada
			-------------
    procedure		CHARGER_CORPS	( GENERIC_DECL :TREE )
    is
      NOM		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D( AS_SOURCE_NAME, GENERIC_DECL ) ) );
      FILESYM	: TREE;
      CORPS		: TREE		:= TREE_VOID;
    begin
      if  NOM = "SEQUENTIAL_IO"  or else  NOM = "DIRECT_IO"						--| RUNTIME : MODELE PARTAGE (LOT 69)
        or else  NOM = "UNCHECKED_CONVERSION"  or else  NOM = "UNCHECKED_DEALLOCATION"
      then
```

**Bloc à insérer à la place**

```ada
			-------------------
    function		GENERIQUE_MENTIONNE	( HEADER :TREE ) return BOOLEAN
    is
--|	LOT 69 : LA SPECIFICATION D'UN PAQUETAGE DE BIBLIOTHEQUE DECLARE UN GENERIQUE (TEXT_IO.INTEGER_IO...) DONT LE
--|	NOM FIGURE DANS LA COMPILATION (FIND_SYM : SYMBOLE DEJA RENCONTRE).  SINON ON NE CHARGE PAS LE CORPS DU
--|	PAQUETAGE (TEXT_IO.BDY : PLUS DE 500 KO, WITHE PAR PRESQUE TOUT)
      RESTE		: SEQ_TYPE;
      ITEM		: TREE;
    begin
      if  HEADER.TY /= DN_PACKAGE_SPEC  then
        return FALSE;
      end if;
      for  PARTIE in 1 .. 2  loop
        if  PARTIE = 1  then
	RESTE := LIST( D( AS_DECL_S1, HEADER ) );
        else
	RESTE := LIST( D( AS_DECL_S2, HEADER ) );
        end if;
        while  not IS_EMPTY( RESTE )  loop
	POP( RESTE, ITEM );
	if  ITEM.TY = DN_GENERIC_DECL
	  and then  FIND_SYM( PRINT_NAME( D( LX_SYMREP, D( AS_SOURCE_NAME, ITEM ) ) ) ) /= TREE_VOID
	then
	  return TRUE;
	end if;
        end loop;
      end loop;
      return FALSE;
    end	GENERIQUE_MENTIONNE;
	-------------------

			-------------
    procedure		CHARGER_CORPS	( GENERIC_DECL :TREE )						--| OU PAQUETAGE (LOT 69)
    is
      NOM		:constant STRING	:= PRINT_NAME( D( LX_SYMREP, D( AS_SOURCE_NAME, GENERIC_DECL ) ) );
      FILESYM	: TREE;
      CORPS		: TREE		:= TREE_VOID;
    begin
      if  NOM = "UNCHECKED_CONVERSION"  or else  NOM = "UNCHECKED_DEALLOCATION"  then			--| TRAITES A PART PAR L'EXPANSEUR
```

### CHARGER_CORPS_GENERIQUES (paquetage qui déclare des génériques)

**Ancre**

```ada
  begin
    while  not IS_EMPTY( FERMETURE )  loop
      POP( FERMETURE, ELEMENT );
      UNIT := D( TW_COMP_UNIT, ELEMENT );
      if  D( AS_ALL_DECL, UNIT ).TY = DN_GENERIC_DECL  and then  EST_DANS( UNIT, LOADED_UNIT_LIST )  then
        CHARGER_CORPS( D( AS_ALL_DECL, UNIT ) );
```

**Bloc à insérer après l'ancre**

```ada
      elsif  D( AS_ALL_DECL, UNIT ).TY = DN_PACKAGE_DECL  and then  EST_DANS( UNIT, LOADED_UNIT_LIST )
        and then  GENERIQUE_MENTIONNE( D( AS_HEADER, D( AS_ALL_DECL, UNIT ) ) )
      then
        CHARGER_CORPS( D( AS_ALL_DECL, UNIT ) );							--| LOT 69 : TEXT_IO.INTEGER_IO...
```


## `expander-expressions-attributs.adb`

### CODE_FOLDED_ATTRIBUTE

**Ancre**

```ada
	      return;
	    end if;
	    -- DELTA/SMALL de formel en instanciation : pas encore vus en
	    -- contexte reel -- l'ANOMALIE ci-dessous les revelera.
	  end if;
	end;
```

**Bloc à insérer après l'ancre**

```ada
        else
	-- Lot 69 : instance copiee (TEXT_IO.FIXED_IO, DEFAULT_FORE := NUM'FORE) :
	-- le prefixe designe l'actuel, que sem n'a pas replie dans la copie.
	declare
	  DEFN	: TREE	:= DEFN_OU_VIDE( PREFIX_NAME );
	  SPEC	: TREE	:= TREE_VOID;
	begin
	  if  DEFN.TY = DN_TYPE_ID  or else  DEFN.TY = DN_SUBTYPE_ID  then
	    SPEC := D( SM_TYPE_SPEC, DEFN );
	  end if;
	  if  SPEC.TY = DN_FIXED  then
	    if  CHN_ATTR( 1 ) = 'A'  then							-- AFT
	      PUT_LINE( tab & "LI" & tab & IMAGE( FIXED_AFT( SPEC ) ) );
	      return;
	    elsif  CHN_ATTR( 1 ) = 'F'  and then  CHN_ATTR( 2 ) = 'O'  then			-- FORE
	      PUT_LINE( tab & "LI" & tab & IMAGE( FIXED_FORE( SPEC ) ) );
	      return;
	    end if;
	  end if;
	end;
```

### CODE_IMAGE

**Ancre**

```ada
        -- empile IMAGES = use__info+16 du type de base, le doublet
        -- contractuel pose par END_BLOC_DEF (pieges n 29 et 87) --
        -- directement un doublet STRING, zero copie.
	declare
	  TYPE_NAME	: TREE		:= D( XD_SOURCE_NAME, TS );
	  TYPE_NAME_STR	:constant STRING	:= TYPE_INFO_STR( TS );			-- _T__base pour une derivee contrainte
```

**Bloc à remplacer**

```ada
	begin
```

**Bloc à insérer à la place**

```ada
	  NIVEAU		: TREE		:= D( CD_LEVEL, TS );
	begin
	  if  CODI.IN_GENERIC_BODY									--| lot 69 : formel (<>) dans un corps
	    and then  not ( NIVEAU.PT = HI  and then  NIVEAU.NOTY = DN_NUM_VAL )				--| generique partage, sans table d'images
	  then												--| (ENUMERATION_IO du lot 70, compile par
	    PUT_LINE( "; CODE_IMAGE : formel discret d'un corps generique partage -- image de position" );	--| le T2 du lot 69 : TLALOC ne s'en sert
	    PUT_LINE( tab & "CALL" & tab & "STANDARD. ,INTEGER_IMAGE_L4" );					--| pas)
	    return;
	  end if;
```


## `expander-expressions.adb`

### CODE_OBJECT_ADDRESS

**Ancre**

```ada
    case  NAME.TY  is
    when DN_USED_OBJECT_ID =>
				----------------------
				USED_OBJECT_ID_ADDRESS:
      declare
        DEFN	: TREE		:= D( SM_DEFN, NAME );
```

**Bloc à remplacer**

```ada
        OBJ_TYPE	: TREE		:= D( SM_EXP_TYPE, NAME );
        DEFN_STR	: constant STRING	:= PRINT_NAME( D( LX_SYMREP, DEFN ) );
```

**Bloc à insérer à la place**

```ada
        OBJ_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_EXP_TYPE, NAME ) );			--| lot 69 : vue pleine (prive scalaire :
        DEFN_STR	: constant STRING	:= PRINT_NAME( D( LX_SYMREP, DEFN ) );			--| ITEM'ADDRESS de SEQUENTIAL_IO, ce2201f)
```


## `expander-structures.adb`

### DEFINIR_UNITE_SANS_CODE

**Ancre**

```ada
  procedure		DEFINIR_UNITE_SANS_CODE	( GENERIC_ID :TREE )
  is			-----------------------
		--| Lot 68 : le corps d'une unite generique de bibliotheque n'est plus code (ses
		--| instances copient le .BDY) ; son .FINC definit tout de meme le nom de l'unite,
		--| que la garde "if ~ definite <unite>" des inclusions attend (le corps qui withe
		--| sa propre specification, ca1106a, s'inclurait sinon lui-meme).
```

**Bloc à remplacer**

```ada
    NOM		: constant STRING	:= PRINT_NAME( D( LX_SYMREP, GENERIC_ID ) );
  begin
    PUT_LINE( NOM & " = '" & NOM & "'" );
```

**Bloc à insérer à la place**

```ada
		--| Lot 69 : seulement pour une unite de bibliotheque, pas pour un generique d'un paquetage.
    NOM		: constant STRING	:= PRINT_NAME( D( LX_SYMREP, GENERIC_ID ) );
  begin
    if  PRINT_NAME( D( LX_SYMREP, D( XD_REGION, GENERIC_ID ) ) ) = "STANDARD"  then
      PUT_LINE( NOM & " = '" & NOM & "'" );
    end if;
```

### CODE_PACKAGE_BODY

**Ancre**

```ada
	NEW_LINE;
        end if;

--  Si la spec du package a déjà été émise par CODE_PACKAGE_DECL
--  dans la même unité / le même bloc, ne pas la réémettre dans le body.
--  Le body ne doit coder ici que ses déclarations propres.
```

**Bloc à remplacer**

```ada
        if  not DB( CD_COMPILED, D( SM_FIRST, PACK_ID ) )
	or else D( XD_REGION, PACK_ID ) = TREE_VOID							-- STANDARD
	or else  PRINT_NAME( D( LX_SYMREP, D( XD_REGION, PACK_ID ) ) ) = "STANDARD"				-- Package librairie
```

**Bloc à insérer à la place**

```ada
        if  D( SM_UNIT_DESC, D( SM_FIRST, PACK_ID ) ).TY /= DN_INSTANTIATION				--| lot 69 : le corps copie du .BDY d'un
	and then  ( not DB( CD_COMPILED, D( SM_FIRST, PACK_ID ) )						--| generique de bibliotheque garde la region
	or else D( XD_REGION, PACK_ID ) = TREE_VOID							-- STANDARD
	or else  PRINT_NAME( D( LX_SYMREP, D( XD_REGION, PACK_ID ) ) ) = "STANDARD" )			-- Package librairie
```


## `expander-utils.adb`

### EST_GENERIQUE_DE_BIBLIOTHEQUE

**Ancre**

```ada
  is			-----------------------------
		--| Lot 68 (temps 2 des generiques) : une unite generique de bibliotheque, hors
		--| runtime (SEQUENTIAL_IO, DIRECT_IO, UNCHECKED_*), est instanciee par copie de son
		--| corps : dans la compilation qui l'analyse, ou chargee de son .BDY par LIB_PHASE
		--| (frontal, GEN_SUBS.NOTER_CORPS_CHARGES).  Son corps partage n'a pas a etre code.
		--| Un generique declare dans un paquetage de bibliotheque garde son corps partage.
```

**Bloc à remplacer**

```ada
    REGION	: constant TREE	:= D( XD_REGION, GENERIC_ID );
    NOM		: constant STRING	:= PRINT_NAME( D( LX_SYMREP, GENERIC_ID ) );
  begin
    return  REGION.TY = DN_PACKAGE_ID
      and then  PRINT_NAME( D( LX_SYMREP, REGION ) ) = "STANDARD"
      and then  NOM /= "SEQUENTIAL_IO"		and then  NOM /= "DIRECT_IO"
```

**Bloc à insérer à la place**

```ada
		--| Lot 69 : aussi un generique declare dans un paquetage de bibliotheque (TEXT_IO.INTEGER_IO),
		--| et SEQUENTIAL_IO, DIRECT_IO ; restent au modele partage TEXT_IO.ENUMERATION_IO (code
		--| machine sur le GFP, lot 70) et UNCHECKED_*.
    REGION	: constant TREE	:= D( XD_REGION, GENERIC_ID );
    NOM		: constant STRING	:= PRINT_NAME( D( LX_SYMREP, GENERIC_ID ) );

    function	EST_STANDARD	( R :TREE ) return BOOLEAN is
    begin
      return  R.TY = DN_PACKAGE_ID  and then  PRINT_NAME( D( LX_SYMREP, R ) ) = "STANDARD";
    end	EST_STANDARD;

  begin
    return  ( EST_STANDARD( REGION )
	or else  ( REGION.TY = DN_PACKAGE_ID  and then  EST_STANDARD( D( XD_REGION, REGION ) ) ) )
      and then  NOM /= "ENUMERATION_IO"								--| lot 69 : modele partage (GFP)
```


## `idl-sem_phase-gen_subs.adb`

### GENERIQUE_DE_BIBLIOTHEQUE

**Ancre**

```ada


			-------------------------
	function		GENERIQUE_DE_BIBLIOTHEQUE	( GENERIC_ID :TREE ) return BOOLEAN
  is
--|	LOT 68 : UNITE GENERIQUE DE BIBLIOTHEQUE, HORS RUNTIME (SEQUENTIAL_IO, DIRECT_IO, UNCHECKED_*) : SES INSTANCES
```

**Bloc à remplacer**

```ada
--|	SONT DES COPIES, MEME SANS CORPS (PAQUETAGE GENERIQUE QUI N'EN DEMANDE PAS).  MEME CRITERE QUE
--|	EXPANDER.UTILS.EST_GENERIQUE_DE_BIBLIOTHEQUE
    REGION	: constant TREE	:= D( XD_REGION, GENERIC_ID );
    NOM		: constant STRING	:= PRINT_NAME( D( LX_SYMREP, GENERIC_ID ) );
  begin
    return  REGION.TY = DN_PACKAGE_ID
      and then  PRINT_NAME( D( LX_SYMREP, REGION ) ) = "STANDARD"
      and then  NOM /= "SEQUENTIAL_IO"		and then  NOM /= "DIRECT_IO"
```

**Bloc à insérer à la place**

```ada
--|	SONT DES COPIES, MEME SANS CORPS (PAQUETAGE GENERIQUE QUI N'EN DEMANDE PAS).  LOT 69 : AUSSI UN GENERIQUE
--|	DECLARE DANS UN PAQUETAGE DE BIBLIOTHEQUE (TEXT_IO.INTEGER_IO), ET SEQUENTIAL_IO, DIRECT_IO ; RESTENT AU
--|	MODELE PARTAGE TEXT_IO.ENUMERATION_IO (CODE MACHINE SUR LE GFP, LOT 70) ET UNCHECKED_*.  MEME CRITERE QUE
--|	EXPANDER.UTILS.EST_GENERIQUE_DE_BIBLIOTHEQUE
    REGION	: constant TREE	:= D( XD_REGION, GENERIC_ID );
    NOM		: constant STRING	:= PRINT_NAME( D( LX_SYMREP, GENERIC_ID ) );

    function	EST_STANDARD	( R :TREE ) return BOOLEAN is
    begin
      return  R.TY = DN_PACKAGE_ID  and then  PRINT_NAME( D( LX_SYMREP, R ) ) = "STANDARD";
    end	EST_STANDARD;

  begin
    return  ( EST_STANDARD( REGION )
	or else  ( REGION.TY = DN_PACKAGE_ID  and then  EST_STANDARD( D( XD_REGION, REGION ) ) ) )
      and then  NOM /= "ENUMERATION_IO"								--| LOT 69 : modele partage (GFP)
```

### REMETTRE_A_ZERO_LE_CODAGE (intervalle de clés)

**Ancre**

```ada
  end	CORPS_CONNU;
	-----------



			-------------------------
```

**Bloc à remplacer**

```ada
	procedure		REMETTRE_A_ZERO_LE_CODAGE	( UNITE :TREE )
  is
--|	LES NOEUDS D'UN .BDY PORTENT LES ATTRIBUTS QUE L'EXPANSEUR LEUR A DONNES EN COMPILANT LE CORPS PARTAGE (DEJA
--|	COMPILE, ETIQUETTE, NIVEAU, MARQUES DE CD_ALIGNMENT).  LES COPIES DOIVENT PARTIR DE L'ETAT LAISSE PAR LE
--|	FRONTAL, COMME CELLES D'UN CORPS ANALYSE DANS LA COMPILATION : ON LE REND AUX NOEUDS DU CORPS CHARGE, QUE
--|	RIEN D'AUTRE NE LIT DANS CETTE COMPILATION (L'ANCETRE D'UNE SOUS-UNITE N'EST PAS DANS LA LISTE, LIB_PHASE).
--|	CD_IMPL_SIZE ET CD_IMPL_SMALL, CALCULES PAR LE FRONTAL, SONT GARDES
    use IDL_TBL;
    PNTR		: TREE	:= UNITE;
    WORD_ZERO	: TREE;
  begin
    for I in 1 .. DI( XD_NBR_PAGES, UNITE ) loop
      PNTR.LN := LINE_IDX'FIRST;
      loop
        WORD_ZERO := DABS( 0, PNTR );
        exit when WORD_ZERO = TREE_VIRGIN;									--| FIN DE LA PARTIE REMPLIE DE LA PAGE
        PNTR.TY := WORD_ZERO.NOTY;
        if PNTR.TY /= DN_TXTREP and then PNTR.TY /= DN_NUM_VAL then
```

**Bloc à insérer à la place**

```ada
	procedure		REMETTRE_A_ZERO_LE_CODAGE	( UNITE :TREE; CLE_DEB, CLE_FIN :INTEGER )
  is
--|	LES NOEUDS D'UN .BDY PORTENT LES ATTRIBUTS QUE L'EXPANSEUR LEUR A DONNES EN COMPILANT LE CORPS PARTAGE (DEJA
--|	COMPILE, ETIQUETTE, NIVEAU, MARQUES DE CD_ALIGNMENT).  LES COPIES DOIVENT PARTIR DE L'ETAT LAISSE PAR LE
--|	FRONTAL, COMME CELLES D'UN CORPS ANALYSE DANS LA COMPILATION : ON LE REND AUX NOEUDS DU CORPS CHARGE (CLES
--|	CLE_DEB .. CLE_FIN), QUE RIEN D'AUTRE NE LIT DANS CETTE COMPILATION (L'ANCETRE D'UNE SOUS-UNITE N'EST PAS
--|	DANS LA LISTE, LIB_PHASE).  LOT 69 : SEULEMENT LE SOUS-ARBRE DU CORPS D'UN GENERIQUE DECLARE DANS UN
--|	PAQUETAGE : LE RESTE DU CORPS DU PAQUETAGE (SOUS-PROGRAMMES APPELES PAR LA COPIE) GARDE SES ETIQUETTES.
--|	CD_IMPL_SIZE ET CD_IMPL_SMALL, CALCULES PAR LE FRONTAL, SONT GARDES
    use IDL_TBL;
    PNTR		: TREE	:= UNITE;
    WORD_ZERO	: TREE;
  begin
    for I in 1 .. DI( XD_NBR_PAGES, UNITE ) loop
      PNTR.LN := LINE_IDX'FIRST;
      loop
        WORD_ZERO := DABS( 0, PNTR );
        exit when WORD_ZERO = TREE_VIRGIN;									--| FIN DE LA PARTIE REMPLIE DE LA PAGE
        PNTR.TY := WORD_ZERO.NOTY;
        if PNTR.TY /= DN_TXTREP and then PNTR.TY /= DN_NUM_VAL
	and then CLE( PNTR ) >= CLE_DEB and then CLE( PNTR ) <= CLE_FIN
        then
```

### FIN_DU_SOUS_ARBRE, NOTER_UN_CORPS (nouveaux) et NOTER_CORPS_CHARGES

**Ancre**

```ada

  end	REMETTRE_A_ZERO_LE_CODAGE;
	-------------------------



```

**Bloc à remplacer**

```ada
			--===============--
	procedure		NOTER_CORPS_CHARGES
  is
--|	LOT 68 (TEMPS 2) : LES CORPS DES GENERIQUES DE BIBLIOTHEQUE CHARGES PAR LIB_PHASE (IDL.CORPS_GENERIQUES_CHARGES)
--|	SONT COPIES A L'INSTANCIATION COMME CEUX DES GENERIQUES LOCAUX.  L'UNITE .BDY CHARGEE EST UN BLOC DE PAGES
--|	CONTIGUES ; WRITE_LIB Y A RECOPIE LES NOEUDS ATTEINTS DEPUIS LE CORPS ET FABRIQUES PAR SA COMPILATION : TOUS
--|	SONT PROPRES AU CORPS.  LA FICHE LES DESIGNE PAR L'INTERVALLE DES PAGES (CLE DE LA LIGNE 0 DE LA PREMIERE
--|	PAGE A CELLE DE LA DERNIERE LIGNE DE LA DERNIERE), SANS INTERVALLE SEMANTIQUE
    RESTE		: SEQ_TYPE	:= CORPS_GENERIQUES_CHARGES;
    UNITE		: TREE;
    CORPS		: TREE;
    GENERIQUE	: TREE;
    FICHE		: ACCES_FICHE;
  begin
    while not IS_EMPTY( RESTE ) loop
      POP( RESTE, UNITE );
      CORPS := D( AS_ALL_DECL, UNITE );
      if CORPS.TY = DN_SUBPROGRAM_BODY or else CORPS.TY = DN_PACKAGE_BODY then
        GENERIQUE := D( SM_FIRST, D( AS_SOURCE_NAME, CORPS ) );
        if GENERIQUE.TY = DN_GENERIC_ID and then not CORPS_CONNU( GENERIQUE ) then
	REMETTRE_A_ZERO_LE_CODAGE( UNITE );
	D( SM_BODY, GENERIQUE, CORPS );
	FICHE := new FICHE_CORPS;
	FICHE.GENERIQUE := GENERIQUE;
	FICHE.AST_DEB   := INTEGER( UNITE.PG ) * 129;
	FICHE.AST_FIN   := ( INTEGER( UNITE.PG ) + DI( XD_NBR_PAGES, UNITE ) ) * 129 - 1;
	FICHE.SEM_DEB   := MARQUE_ALLOCATION;								--| INTERVALLE SEMANTIQUE VIDE ; LE CONTROLE DES
	FICHE.SEM_FIN   := MARQUE_ALLOCATION - 1;							--| COPIES TIENT POUR EXTERIEUR CE QUI PRECEDE
	FICHE.SUIVANTE  := FICHES;
	FICHES := FICHE;
        end if;
```

**Bloc à insérer à la place**

```ada
			-----------------
	function		FIN_DU_SOUS_ARBRE		( UNITE, CORPS :TREE ) return INTEGER
  is
--|	LOT 69 : CORPS D'UN GENERIQUE DECLARE DANS UN PAQUETAGE DE BIBLIOTHEQUE, DANS LE .BDY DU PAQUETAGE.  WRITE_LIB
--|	ECRIT L'UNITE PAR RECOPIE EN PROFONDEUR, CHAQUE NOEUD ALLOUE A SA PREMIERE VISITE, AVANT SES FILS : LES NOEUDS
--|	VISITES POUR LA PREMIERE FOIS SOUS LE CORPS FORMENT L'INTERVALLE DE CLES CLE( CORPS ) .. FIN.  CE QUE LE CORPS
--|	DESIGNE ET QUI LUI EST EXTERIEUR (DECLARATIONS DU PAQUETAGE QUI LE PRECEDENT) A ETE VISITE AVANT LUI, DONC A
--|	UNE CLE INFERIEURE ; CE QUI LE SUIT N'EST PAS ATTEINT DEPUIS LUI.  ON RETROUVE FIN EN PARCOURANT DEPUIS LE
--|	CORPS LES NOEUDS DES PAGES DE L'UNITE DE CLE AU MOINS CLE( CORPS )
    PREMIERE	:constant INTEGER	:= INTEGER( UNITE.PG );
    NB_PAGES	:constant INTEGER	:= DI( XD_NBR_PAGES, UNITE );
    DEB		:constant INTEGER	:= CLE( CORPS );
    type VUS_TYPE	is array( 0 .. NB_PAGES * 129 - 1 ) of BOOLEAN;
    VUS		: VUS_TYPE;
    FIN		: INTEGER	:= DEB;

    procedure	PARCOURIR	( T :TREE )
    is
      K		: INTEGER;
      W		: TREE;
    begin
      if T.PT = S or else T.PT = HI or else T.PG = 0 then						--| POSITION SOURCE, VALEUR, NIL
        return;
      end if;
      if INTEGER( T.PG ) < PREMIERE or else INTEGER( T.PG ) >= PREMIERE + NB_PAGES then			--| HORS DE L'UNITE
        return;
      end if;
      K := CLE( T );
      if K < DEB or else VUS( K - PREMIERE * 129 ) then							--| VISITE AVANT LE CORPS, OU DEJA VU
        return;
      end if;
      VUS( K - PREMIERE * 129 ) := TRUE;
      if K > FIN then
        FIN := K;
      end if;
      if T.TY = DN_TXTREP or else T.TY = DN_NUM_VAL then
        return;
      end if;
      W := DABS( 0, T );
      for I in 1 .. W.NSIZ loop
        PARCOURIR( DABS( I, T ) );
      end loop;
    end	PARCOURIR;

  begin
    for I in VUS'RANGE loop
      VUS( I ) := FALSE;
    end loop;
    PARCOURIR( CORPS );
    return FIN;

  end	FIN_DU_SOUS_ARBRE;
	-----------------



			-------------
	procedure		NOTER_UN_CORPS		( UNITE, CORPS :TREE; CLE_DEB, CLE_FIN :INTEGER )
  is
--|	SM_BODY DU GENERIQUE ET FICHE DE PROPRIETE D'UN CORPS CHARGE : LES NOEUDS DE CLES CLE_DEB .. CLE_FIN, SANS
--|	INTERVALLE SEMANTIQUE
    GENERIQUE	:constant TREE	:= D( SM_FIRST, D( AS_SOURCE_NAME, CORPS ) );
    FICHE		: ACCES_FICHE;
  begin
    if GENERIQUE.TY = DN_GENERIC_ID and then not CORPS_CONNU( GENERIQUE )
      and then GENERIQUE_DE_BIBLIOTHEQUE( GENERIQUE )							--| PAS TEXT_IO.ENUMERATION_IO (MODELE PARTAGE)
    then
      REMETTRE_A_ZERO_LE_CODAGE( UNITE, CLE_DEB, CLE_FIN );
      D( SM_BODY, GENERIQUE, CORPS );
      FICHE := new FICHE_CORPS;
      FICHE.GENERIQUE := GENERIQUE;
      FICHE.AST_DEB   := CLE_DEB;
      FICHE.AST_FIN   := CLE_FIN;
      FICHE.SEM_DEB   := MARQUE_ALLOCATION;								--| INTERVALLE SEMANTIQUE VIDE ; LE CONTROLE DES
      FICHE.SEM_FIN   := MARQUE_ALLOCATION - 1;							--| COPIES TIENT POUR EXTERIEUR CE QUI PRECEDE
      FICHE.SUIVANTE  := FICHES;
      FICHES := FICHE;
    end if;

  end	NOTER_UN_CORPS;
	-------------



			--===============--
	procedure		NOTER_CORPS_CHARGES
  is
--|	LOT 68 (TEMPS 2) : LES CORPS DES GENERIQUES DE BIBLIOTHEQUE CHARGES PAR LIB_PHASE (IDL.CORPS_GENERIQUES_CHARGES)
--|	SONT COPIES A L'INSTANCIATION COMME CEUX DES GENERIQUES LOCAUX.  L'UNITE .BDY CHARGEE EST UN BLOC DE PAGES
--|	CONTIGUES ; WRITE_LIB Y A RECOPIE LES NOEUDS ATTEINTS DEPUIS LE CORPS ET FABRIQUES PAR SA COMPILATION.  CORPS
--|	D'UNE UNITE GENERIQUE : TOUS SES NOEUDS SONT PROPRES AU CORPS, LA FICHE DESIGNE L'INTERVALLE DES PAGES.
--|	LOT 69 : CORPS D'UN PAQUETAGE DE BIBLIOTHEQUE QUI DECLARE DES GENERIQUES (TEXT_IO) : UNE FICHE PAR CORPS
--|	GENERIQUE DE SA PARTIE DECLARATIVE, SUR L'INTERVALLE DE SON SOUS-ARBRE (FIN_DU_SOUS_ARBRE)
    RESTE		: SEQ_TYPE	:= CORPS_GENERIQUES_CHARGES;
    UNITE		: TREE;
    CORPS		: TREE;
    ITEMS		: SEQ_TYPE;
    ITEM		: TREE;
  begin
    while not IS_EMPTY( RESTE ) loop
      POP( RESTE, UNITE );
      CORPS := D( AS_ALL_DECL, UNITE );
      if ( CORPS.TY = DN_SUBPROGRAM_BODY or else CORPS.TY = DN_PACKAGE_BODY )
        and then D( SM_FIRST, D( AS_SOURCE_NAME, CORPS ) ).TY = DN_GENERIC_ID
      then
        NOTER_UN_CORPS( UNITE, CORPS, INTEGER( UNITE.PG ) * 129,
		    ( INTEGER( UNITE.PG ) + DI( XD_NBR_PAGES, UNITE ) ) * 129 - 1 );
      elsif CORPS.TY = DN_PACKAGE_BODY and then D( AS_BODY, CORPS ).TY = DN_BLOCK_BODY then
        ITEMS := LIST( D( AS_ITEM_S, D( AS_BODY, CORPS ) ) );
        while not IS_EMPTY( ITEMS ) loop
	POP( ITEMS, ITEM );
	if ( ITEM.TY = DN_SUBPROGRAM_BODY or else ITEM.TY = DN_PACKAGE_BODY )
	  and then D( SM_FIRST, D( AS_SOURCE_NAME, ITEM ) ).TY = DN_GENERIC_ID
	then
	  NOTER_UN_CORPS( UNITE, ITEM, CLE( ITEM ), FIN_DU_SOUS_ARBRE( UNITE, ITEM ) );
	end if;
        end loop;
```


## `fichgen1.ada`

### Fichier entier (nouveau témoin)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
WITH REPORT; USE REPORT;
WITH SEQUENTIAL_IO, DIRECT_IO;
PROCEDURE FICHGEN1 IS
     -- LOT 69 : SEQUENTIAL_IO ET DIRECT_IO PAR COPIE.  INSTANCES A DEUX
     -- PROFONDEURS (LE CODE MACHINE DES ANCIENS CORPS FIGEAIT LE NIVEAU
     -- STATIQUE) ; ELEMENT PRIVE A VUE PLEINE SCALAIRE (ITEM'ADDRESS).
     PACKAGE PKG IS
          TYPE PRIV IS PRIVATE;
          FUNCTION FAIRE (X : INTEGER) RETURN PRIV;
          FUNCTION VAL (P : PRIV) RETURN INTEGER;
     PRIVATE
          TYPE PRIV IS NEW INTEGER;
     END PKG;
     PACKAGE SEQ IS NEW SEQUENTIAL_IO (INTEGER);
     F : SEQ.FILE_TYPE;
     V : INTEGER := 0;

     PACKAGE BODY PKG IS
          FUNCTION FAIRE (X : INTEGER) RETURN PRIV IS
          BEGIN
               RETURN PRIV (X);
          END FAIRE;
          FUNCTION VAL (P : PRIV) RETURN INTEGER IS
          BEGIN
               RETURN INTEGER (P);
          END VAL;
     END PKG;

     PROCEDURE INTERNE IS
          PACKAGE DIR IS NEW DIRECT_IO (PKG.PRIV);
          D : DIR.FILE_TYPE;
          P : PKG.PRIV := PKG.FAIRE (0);
     BEGIN
          DIR.CREATE (D, DIR.INOUT_FILE, "fichgen1_d.tmp");
          DIR.WRITE (D, PKG.FAIRE (IDENT_INT (11)), 1);
          DIR.WRITE (D, PKG.FAIRE (IDENT_INT (33)), 3);
          DIR.WRITE (D, PKG.FAIRE (IDENT_INT (22)), 2);
          IF INTEGER (DIR.SIZE (D)) /= 3 THEN FAILED ("DIRECT_IO : SIZE"); END IF;
          DIR.READ (D, P, 2);
          IF PKG.VAL (P) /= 22 THEN FAILED ("DIRECT_IO : READ 2"); END IF;
          DIR.SET_INDEX (D, 3);
          DIR.READ (D, P);
          IF PKG.VAL (P) /= 33 THEN FAILED ("DIRECT_IO : READ 3"); END IF;
          IF NOT DIR.END_OF_FILE (D) THEN FAILED ("DIRECT_IO : END_OF_FILE"); END IF;
          DIR.DELETE (D);
     END INTERNE;

BEGIN
     TEST ("FICHGEN1", "SEQUENTIAL_IO ET DIRECT_IO PAR COPIE");
     SEQ.CREATE (F, SEQ.OUT_FILE, "fichgen1_s.tmp");
     FOR I IN 1 .. 3 LOOP
          SEQ.WRITE (F, IDENT_INT (I * 10));
     END LOOP;
     SEQ.CLOSE (F);
     SEQ.OPEN (F, SEQ.IN_FILE, "fichgen1_s.tmp");
     FOR I IN 1 .. 3 LOOP
          SEQ.READ (F, V);
          IF V /= I * 10 THEN FAILED ("SEQUENTIAL_IO : READ" & INTEGER'IMAGE (I)); END IF;
     END LOOP;
     IF NOT SEQ.END_OF_FILE (F) THEN FAILED ("SEQUENTIAL_IO : END_OF_FILE"); END IF;
     SEQ.DELETE (F);
     INTERNE;
     RESULT;
END FICHGEN1;
```


## `genpaq1.ada`

### Fichier entier (nouveau témoin)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
WITH REPORT; USE REPORT;
WITH GENPAQ1_P;
PROCEDURE GENPAQ1 IS
     TYPE PETIT IS RANGE 0 .. 100;
     PACKAGE C1 IS NEW GENPAQ1_P.COMPTEUR (PETIT, 5);
     PACKAGE C2 IS NEW GENPAQ1_P.COMPTEUR (INTEGER, 7);
BEGIN
     TEST ("GENPAQ1", "GENERIQUE D'UN PAQUETAGE DE BIBLIOTHEQUE COMPILE A PART");
     C1.AVANCER; C1.AVANCER; C2.AVANCER;
     IF C1.VALEUR /= 10 OR C2.VALEUR /= 7 THEN FAILED ("VALEURS"); END IF;
     IF GENPAQ1_P.COMPTE /= 3 THEN FAILED ("ETAT DU CORPS DU PAQUETAGE"); END IF;
     RESULT;
END GENPAQ1;
```


## `genpaq1_0.ada`

### Fichier entier (nouveau témoin, unité préalable)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
PACKAGE GENPAQ1_P IS
     -- LOT 69 : GENERIQUE DECLARE DANS UN PAQUETAGE DE BIBLIOTHEQUE, COMPILE
     -- A PART : L'INSTANCE COPIE SON CORPS, PRIS DANS LE .BDY DU PAQUETAGE ;
     -- LE CORPS COPIE APPELLE UN SOUS-PROGRAMME PROPRE AU CORPS DU PAQUETAGE
     -- ET LIT UNE DE SES VARIABLES (PARTAGEES PAR TOUTES LES INSTANCES).
     COMPTE : INTEGER := 0;
     GENERIC
          TYPE T IS RANGE <>;
          PAS : T;
     PACKAGE COMPTEUR IS
          PROCEDURE AVANCER;
          FUNCTION VALEUR RETURN T;
     END COMPTEUR;
END GENPAQ1_P;

PACKAGE BODY GENPAQ1_P IS
     APPELS : INTEGER := 0;
     PROCEDURE NOTER IS
     BEGIN
          APPELS := APPELS + 1;
          COMPTE := APPELS;
     END NOTER;
     PACKAGE BODY COMPTEUR IS
          V : T := 0;
          PROCEDURE AVANCER IS
          BEGIN
               V := V + PAS;
               NOTER;
          END AVANCER;
          FUNCTION VALEUR RETURN T IS
          BEGIN
               RETURN V;
          END VALEUR;
     END COMPTEUR;
END GENPAQ1_P;
```


## `tiogen1.ada`

### Fichier entier (nouveau témoin)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
WITH REPORT; USE REPORT;
WITH TEXT_IO; USE TEXT_IO;
PROCEDURE TIOGEN1 IS
     -- LOT 69 : GENERIQUES DE TEXT_IO PAR COPIE.  SOUS-TYPES CONTRAINTS
     -- (LES CALCULS INTERNES DE FLOAT_IO SORTAIENT DU SOUS-TYPE NUM) ;
     -- FLOTTANT DE 3 CHIFFRES RELU EXACTEMENT ; DEFAUTS FORE ET AFT D'UN
     -- FIXE ; INSTANCES DANS UN SOUS-PROGRAMME INTERNE.
     TYPE FL IS NEW FLOAT RANGE -3.0 .. 3.0;
     TYPE F3 IS DIGITS 3;
     TYPE FX IS DELTA 0.125 RANGE -10.0 .. 10.0;
     S : STRING (1 .. 20);

     PROCEDURE INTERNE IS
          PACKAGE FIO IS NEW FLOAT_IO (FL);
          PACKAGE F3IO IS NEW FLOAT_IO (F3);
          PACKAGE XIO IS NEW FIXED_IO (FX);
          PACKAGE IIO IS NEW INTEGER_IO (NATURAL);
          X : FL := 0.0;
          Y : F3 := 0.0;
          V : F3 := -1.225;
          L : POSITIVE;
          N : NATURAL := 0;
     BEGIN
          FIO.GET ("-3.0", X, L);
          IF X /= -3.0 THEN FAILED ("FLOAT_IO : GET -3.0"); END IF;
          FIO.PUT (S, X, 2, 0);
          IF S (S'LAST - 4 .. S'LAST) /= "-3.00" THEN FAILED ("FLOAT_IO : PUT " & S); END IF;
          BEGIN
               FIO.GET ("5.0", X, L);
               FAILED ("FLOAT_IO : DATA_ERROR ATTENDU");
          EXCEPTION
               WHEN DATA_ERROR => NULL;
          END;
          F3IO.GET ("-1_2.2_5E-1", Y, L);
          IF Y /= V THEN FAILED ("FLOAT_IO : DIGITS 3 RELU"); END IF;
          IF XIO.DEFAULT_FORE /= 3 OR XIO.DEFAULT_AFT /= 1 THEN FAILED ("FIXED_IO : FORE, AFT"); END IF;
          XIO.PUT (S, 2.25);
          IF S (S'LAST - 2 .. S'LAST) /= "2.2" AND S (S'LAST - 2 .. S'LAST) /= "2.3" THEN
               FAILED ("FIXED_IO : PUT " & S);
          END IF;
          IIO.GET (" 17", N, L);
          IF N /= 17 THEN FAILED ("INTEGER_IO : GET"); END IF;
          BEGIN
               IIO.GET ("-1", N, L);
               FAILED ("INTEGER_IO : DATA_ERROR ATTENDU");
          EXCEPTION
               WHEN DATA_ERROR => NULL;
          END;
     END INTERNE;

BEGIN
     TEST ("TIOGEN1", "GENERIQUES DE TEXT_IO PAR COPIE");
     INTERNE;
     RESULT;
END TIOGEN1;
```

