# Lot 63 : copie des corps génériques dans le frontal (lot A)

Copie des corps génériques par le frontal (programme du § 5 de `claude/conception_generiques.md`, réalisation au § 7). **L'expanseur n'est pas touché** et ne lit pas encore la copie : code produit inchangé (même T2 par les deux voies, bibliothèques ACVC identiques).

- `NOD_WALK` : à la fin de l'analyse d'un corps générique (hors souche), `SM_BODY` du `generic_id` reçoit le corps, et `GEN_SUBS.NOTER_CORPS_GENERIQUE` note ses deux intervalles d'allocation (syntaxique : du nom du corps au nœud du corps ; sémantique : de l'entrée à la sortie de `NOD_WALK`).
- `INSTANT.WALK_INSTANTIATION` : après la spécification, `COPIER_CORPS_GENERIQUE` copie le corps avec la table de l'instanciation et le rattache par `XD_BODY (UNIT_ID)` ; si le corps n'est pas encore analysé, l'instanciation attend (copie faite quand le corps est noté).
- `GEN_SUBS.SUBSTITUTE` : en copie de corps, tout nœud **propre au corps** (alloué dans l'un de ses intervalles, hors pages withées) est recopié d'office ; les autres suivent la règle existante.
- `IDL_MAN.MARQUE_ALLOCATION` (nouvelle) ; `WRITE_LIB` efface `SM_BODY` d'un générique ; `REPLACE_SOURCE_NAME` efface aussi `XD_BODY` d'un générique recopié avec une spécification (7 tests ACVC s'arrêtaient sur « NOEUD INVALIDE EN COPIE GENERIQUE ») ; garde-fou de la table porté à 1 000 000.
- Témoin `gencorps1` (dans le patch, `tests_TLALOC/`).

Fins de ligne : les fichiers de `sem_phase` modifiés ici sont en CRLF sauf `idl-sem_phase.adb` (LF) ; le `.patch` les respecte.


Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `idl-write_lib.adb`

### RECOPIE_POUR_COMPACTION

**Ancre**

```ada
	else											--| CAS NORMAL D'UNE ENTETE DE NOEUD

	  case  T.TY  is										--| QUELQUES AJUSTEMENTS SUIVANT TYPE DE NOEUD
	  when CLASS_NON_TASK_NAME | DN_TASK_SPEC =>
	    D( XD_STUB, T, TREE_VOID );
	    D( XD_BODY, T, TREE_VOID );
```

**Bloc à insérer après l'ancre**

```ada
	    if  T.TY = DN_GENERIC_ID  then
	      D( SM_BODY, T, TREE_VOID );								--| CORPS GENERIQUE : LIEN PROPRE A LA COMPILATION
	    end if;
```


## `idl.adb`

### Spécification de IDL_MAN (après LAST_BLOCK)

**Ancre**

```ada
    procedure WARNING		( T :TREE; MSG : STRING );

    function  MAKE			( NN :NODE_NAME; NB_ATTR :ATTR_NBR;
				  AR :AREA_IDX )			return TREE;
    function  MAKE			( NN :NODE_NAME; NB_ATTR: ATTR_NBR )	return TREE;			--| POUR LE LIEU D'INSERTION 1
    function  LAST_BLOCK						return VPG_IDX;			--| DERNIERE PAGE VIRTUELLE
```

**Bloc à insérer après l'ancre**

```ada
    function  MARQUE_ALLOCATION					return INTEGER;			--| POSITION COURANTE DU LIEU D'INSERTION 1 (PAGE * 129 + LIGNE)
```


## `idl-idl_man.adb`

### Corps de IDL_MAN : nouvelle fonction MARQUE_ALLOCATION, après LAST_BLOCK

**Ancre**

```ada
  return HIGH_VPG;

end	LAST_BLOCK;
	----------


```

**Bloc à insérer après l'ancre**

```ada
			--^^^^^^^^^^^^^^^^^--
function			  MARQUE_ALLOCATION	return INTEGER
is			---------------------
--| LES NOEUDS DU LIEU D'INSERTION 1 SONT ALLOUES DANS L'ORDRE CROISSANT DE ( PAGE, LIGNE ) :
--| UN NOEUD T FABRIQUE APRES L'APPEL A UNE CLE INTEGER( T.PG ) * 129 + INTEGER( T.LN ) >= MARQUE
begin
  return INTEGER( AREA( 1 ).VP ) * 129 + INTEGER( AREA( 1 ).FREE_LINE );

end	MARQUE_ALLOCATION;
	-----------------


```


## `idl-sem_phase-gen_subs.adb`

### Tête du corps de GEN_SUBS : fiches des corps, attentes

**Ancre**

```ada
is
  use NEWSNAM;
  use VIS_UTIL;
  use PRE_FCNS;


```

**Bloc à insérer après l'ancre**

```ada
  type FICHE_CORPS;
  type ACCES_FICHE		is access FICHE_CORPS;
  type FICHE_CORPS		is record										--| UN CORPS GENERIQUE ANALYSE DANS CETTE COMPILATION
			  GENERIQUE	: TREE;
			  AST_DEB	: INTEGER;							--| NOEUDS SYNTAXIQUES : DU NOM DU CORPS AU NOEUD DU CORPS
			  AST_FIN	: INTEGER;
			  SEM_DEB	: INTEGER;							--| NOEUDS FABRIQUES PENDANT L'ANALYSE SEMANTIQUE DU CORPS
			  SEM_FIN	: INTEGER;
			  SUIVANTE	: ACCES_FICHE;
			end record;
  FICHES			: ACCES_FICHE	:= null;

  type ATTENTE;
  type ACCES_ATTENTE		is access ATTENTE;
  type ATTENTE		is record										--| INSTANCIATION ANALYSEE AVANT LE CORPS DE SON GENERIQUE
			  UNIT_ID	: TREE;
			  GENERIQUE	: TREE;
			  NODE_HASH	: NODE_HASH_TYPE;							--| TABLE DE L'INSTANCIATION, SPECIFICATION COPIEE
			  H		: H_TYPE;
			  SUIVANTE	: ACCES_ATTENTE;
			end record;
  ATTENTES			: ACCES_ATTENTE	:= null;

  CONTROLE_COPIES		: constant BOOLEAN	:= FALSE;						--| MISE AU POINT : CONTROLE ET COMPTE CHAQUE COPIE




```

### Avant SUBSTITUTE : CLE, COPIABLE, EST_PROPRE

**Ancre**

```ada

  end	SUBSTITUTE_ATTRIBUTES_ON_NODE_COPY;
	----------------------------------



```

**Bloc à insérer après l'ancre**

```ada
			---
	function		CLE			( T :TREE ) return INTEGER
  is
  begin
    return INTEGER( T.PG ) * 129 + INTEGER( T.LN );									--| ORDRE D'ALLOCATION DU LIEU D'INSERTION 1 (CF. MARQUE_ALLOCATION)

  end	CLE;
	---



			--------
	function		COPIABLE			( NODE :TREE ) return BOOLEAN
  is
  begin
    case NODE.TY is
      when  DN_TXTREP		| DN_NUM_VAL		| DN_REAL_VAL		| DN_SYMBOL_REP
	| DN_HASH			| DN_LIB_INFO		| DN_DEF			| DN_SOURCELINE
	| DN_VIRGIN
	=>
	return FALSE;												--| VALEURS, SYMBOLES, TABLES : JAMAIS RECOPIES
      when others =>
	return TRUE;
    end case;

  end	COPIABLE;
	--------



			----------
	function		EST_PROPRE		( NODE_HASH :NODE_HASH_TYPE;
						  NODE	  :TREE )
						return BOOLEAN
  is
--|	UN NOEUD APPARTIENT EN PROPRE AU CORPS GENERIQUE EN COPIE S'IL A ETE FABRIQUE PAR L'ANALYSE SYNTAXIQUE
--|	DU CORPS, OU PENDANT SON ANALYSE SEMANTIQUE (HORS PAGES D'UNITES WITHEES CHARGEES AVANT SEM_PHASE)
    K		: constant INTEGER	:= CLE( NODE );
  begin
    if K >= NODE_HASH.AST_DEB and then K <= NODE_HASH.AST_FIN then
      return TRUE;
    end if;
    if K >= NODE_HASH.SEM_DEB and then K <= NODE_HASH.SEM_FIN then
      return INTEGER( NODE.PG ) = PAGE_SEM_ZERO  or else  INTEGER( NODE.PG ) > PAGE_LIB_FIN;
    end if;
    return FALSE;

  end	EST_PROPRE;
	----------



```

### SUBSTITUTE : copie forcée des nœuds propres au corps

**Ancre**

```ada
    end if;

    SEARCH_NODE_HASH( NODE_HASH, NODE );

    if NODE /= OLD_NODE then return; end if;

```

**Bloc à insérer après l'ancre**

```ada
    if NODE_HASH.COPIE_CORPS  and then  COPIABLE( NODE )  and then  EST_PROPRE( NODE_HASH, NODE ) then	--| NOEUD PROPRE AU CORPS GENERIQUE : COPIE FORCEE
      REPLACE_NODE( NODE, NODE_HASH );									--| COPIE INSCRITE AVANT LES ATTRIBUTS (CYCLES, REFERENCES AVANT)
      SUBSTITUTE_ATTRIBUTES( NODE, NODE_HASH, H );
      return;
    end if;

```

### Après SUBSTITUTE : CONTROLER_COPIE, FAIRE_COPIE, DANS_UN_CORPS_GENERIQUE, NOTER_CORPS_GENERIQUE, COPIER_CORPS_GENERIQUE

**Ancre**

```ada
    end if;

  end	SUBSTITUTE;
	--======--


```

**Bloc à insérer après l'ancre**

```ada

			---------------
	procedure		CONTROLER_COPIE		( COPIE	  :TREE;
						  GENERIC_ID :TREE;
						  SEM_FIN	  :INTEGER;
						  NODE_HASH  :NODE_HASH_TYPE )
  is
--|	MISE AU POINT : AUCUN NOEUD ATTEINT DEPUIS LA COPIE NE DOIT ETRE UN NOEUD PROPRE AU CORPS D'ORIGINE,
--|	NI UNE ENTITE DECLAREE DANS LE GENERIQUE (FORMEL OU SPECIFICATION NON REMPLACE)
    VUS		: NODE_HASH_TYPE;
    NB		: INTEGER	:= 0;
    FUITES	: INTEGER	:= 0;

    procedure PARCOURIR ( T :TREE ) is
      use IDL_TBL;
      X		: TREE	:= T;
    begin
      if (T.PT = HI or T.PT = S) or else (T.PG = 0 or else DABS( 0, T ).NSIZ = 0) or else not COPIABLE( T ) then
        return;
      end if;
      if EST_PROPRE( NODE_HASH, T ) then
        FUITES := FUITES + 1;
        PUT_LINE( "!! COPIE GENERIQUE : NOEUD DU CORPS D'ORIGINE " & NODE_REP( T ) );
        return;
      end if;
      if CLE( T ) <= SEM_FIN then										--| NOEUD EXTERIEUR A LA COPIE
        if T.TY in CLASS_SOURCE_NAME and then D( XD_REGION, T ) = GENERIC_ID then
	FUITES := FUITES + 1;
	PUT_LINE( "!! COPIE GENERIQUE : ENTITE DU GENERIQUE " & NODE_REP( T ) & ' ' & PRINT_NAME( D( LX_SYMREP, T ) ) );
        end if;
        return;
      end if;
      SEARCH_NODE_HASH( VUS, X );
      if X /= T then
        return;
      end if;
      INSERT_NODE_HASH( VUS, TREE_TRUE, T );
      NB := NB + 1;
      for I in 1 .. N_SPEC( T.TY ).NS_SIZE loop
        PARCOURIR( DABS( I, T ) );
      end loop;
    end PARCOURIR;

  begin
    PARCOURIR( COPIE );
    PUT_LINE( "!! COPIE GENERIQUE " & PRINT_NAME( D( LX_SYMREP, GENERIC_ID ) ) & INTEGER'IMAGE( NB ) & " NOEUDS,"
	    & INTEGER'IMAGE( FUITES ) & " FUITES" );

  end	CONTROLER_COPIE;
	---------------



			-----------
	procedure		FAIRE_COPIE		( UNIT_ID	  :TREE;
						  FICHE	  :ACCES_FICHE;
						  NODE_HASH :in out NODE_HASH_TYPE;
						  H	  :H_TYPE )
  is
    CORPS		: TREE	:= D( SM_BODY, FICHE.GENERIQUE );
  begin
    NODE_HASH.COPIE_CORPS := TRUE;										--| LES NOEUDS PROPRES AU CORPS SONT TOUS RECOPIES
    NODE_HASH.AST_DEB	  := FICHE.AST_DEB;
    NODE_HASH.AST_FIN	  := FICHE.AST_FIN;
    NODE_HASH.SEM_DEB	  := FICHE.SEM_DEB;
    NODE_HASH.SEM_FIN	  := FICHE.SEM_FIN;
    SUBSTITUTE( CORPS, NODE_HASH, H );
    NODE_HASH.COPIE_CORPS := FALSE;

    D( XD_BODY, UNIT_ID, CORPS );										--| LE CORPS DE L'INSTANCE

    if CONTROLE_COPIES then
      CONTROLER_COPIE( CORPS, FICHE.GENERIQUE, FICHE.SEM_FIN, NODE_HASH );
    end if;

  end	FAIRE_COPIE;
	-----------



			-----------------------
	function		DANS_UN_CORPS_GENERIQUE	( NODE :TREE ) return BOOLEAN
  is
--|	UNE INSTANCIATION SITUEE DANS UN CORPS GENERIQUE DEJA ANALYSE N'EST QU'UN MODELE : SES COPIES SONT FAITES AVEC
--|	CE CORPS, ET LA COPIE DIFFEREE DE SON PROPRE CORPS N'APPARTIENDRAIT PAS AU CORPS ENGLOBANT
    FICHE		: ACCES_FICHE	:= FICHES;
    HASH		: NODE_HASH_TYPE;
  begin
    while FICHE /= null loop
      HASH.AST_DEB := FICHE.AST_DEB;
      HASH.AST_FIN := FICHE.AST_FIN;
      HASH.SEM_DEB := FICHE.SEM_DEB;
      HASH.SEM_FIN := FICHE.SEM_FIN;
      if EST_PROPRE( HASH, NODE ) then
        return TRUE;
      end if;
      FICHE := FICHE.SUIVANTE;
    end loop;
    return FALSE;

  end	DANS_UN_CORPS_GENERIQUE;
	-----------------------



			--=================--
	procedure		NOTER_CORPS_GENERIQUE	( GENERIC_ID :TREE; CORPS :TREE; SEM_DEB :INTEGER )
  is
    FICHE		: ACCES_FICHE	:= new FICHE_CORPS;
    PREC		: ACCES_ATTENTE	:= null;
    COUR		: ACCES_ATTENTE	:= ATTENTES;
  begin
    FICHE.GENERIQUE := GENERIC_ID;
    FICHE.AST_DEB   := CLE( D( AS_SOURCE_NAME, CORPS ) );							--| PREMIER NOEUD SYNTAXIQUE DU CORPS
    FICHE.AST_FIN   := CLE( CORPS );									--| DERNIER : LE CORPS LUI-MEME
    FICHE.SEM_DEB   := SEM_DEB;
    FICHE.SEM_FIN   := MARQUE_ALLOCATION - 1;
    FICHE.SUIVANTE  := FICHES;
    FICHES := FICHE;

    while COUR /= null loop											--| INSTANCIATIONS QUI ATTENDAIENT CE CORPS
      if COUR.GENERIQUE = GENERIC_ID then
        if not DANS_UN_CORPS_GENERIQUE( COUR.UNIT_ID ) then
	FAIRE_COPIE( COUR.UNIT_ID, FICHE, COUR.NODE_HASH, COUR.H );
        end if;
        if PREC = null then
	ATTENTES := COUR.SUIVANTE;
        else
	PREC.SUIVANTE := COUR.SUIVANTE;
        end if;
      else
        PREC := COUR;
      end if;
      COUR := COUR.SUIVANTE;
    end loop;

  end	NOTER_CORPS_GENERIQUE;
	--=================--



			--==================--
	procedure		COPIER_CORPS_GENERIQUE	( UNIT_ID	  :TREE;
						  GENERIC_ID :TREE;
						  NODE_HASH  :in out NODE_HASH_TYPE;
						  H_IN	  :H_TYPE )
  is
    FICHE		: ACCES_FICHE	:= FICHES;
    ATT		: ACCES_ATTENTE;
  begin
    while FICHE /= null and then FICHE.GENERIQUE /= GENERIC_ID loop
      FICHE := FICHE.SUIVANTE;
    end loop;

    if FICHE /= null then											--| CORPS DEJA ANALYSE : COPIE IMMEDIATE
      FAIRE_COPIE( UNIT_ID, FICHE, NODE_HASH, H_IN );
    else													--| CORPS A VENIR (OU HORS COMPILATION) : ATTENTE
      ATT := new ATTENTE;
      ATT.UNIT_ID   := UNIT_ID;
      ATT.GENERIQUE := GENERIC_ID;
      ATT.NODE_HASH := NODE_HASH;
      ATT.H	    := H_IN;
      ATT.SUIVANTE  := ATTENTES;
      ATTENTES := ATT;
    end if;

  end	COPIER_CORPS_GENERIQUE;
	--==================--


```


## `idl-sem_phase-instant.adb`

### WALK_INSTANTIATION

**Ancre**

```ada
      elsif UNIT_SPEC.TY = DN_TASK_SPEC then
        H.IS_IN_SPEC := True;
      end if;
      SUBSTITUTE (UNIT_SPEC, NODE_HASH, H);
      D (SM_SPEC, UNIT_ID, UNIT_SPEC);

```

**Bloc à insérer après l'ancre**

```ada
		    -- COPIE DU CORPS GENERIQUE (TOUT DE SUITE S'IL EST ANALYSE, SINON QUAND IL LE SERA)
      COPIER_CORPS_GENERIQUE (UNIT_ID, GENERIC_ID, NODE_HASH, H);

```


## `idl-sem_phase-newsnam.adb`

### REPLACE_SOURCE_NAME (branche DN_GENERIC_ID)

**Ancre**

```ada

				        -- ELSE IF THIS IS A GENERIC DECLARATION
	elsif SOURCE_NAME.TY = DN_GENERIC_ID then

				        -- CLEAR THE FORWARD REFERENCE
	  D( SM_BODY, SOURCE_NAME, TREE_VOID );
```

**Bloc à insérer après l'ancre**

```ada
	  D( XD_BODY, SOURCE_NAME, TREE_VOID );						--| (LE CORPS DU MODELE APPARTIENT AU CORPS ENGLOBANT)
```


## `idl-sem_phase-nod_walk.adb`

### WALK, DN_SUBPROGRAM_BODY : marque d'entrée

**Ancre**

```ada
	HEADER	   : TREE := D( AS_HEADER, NODE );

	H	 : H_TYPE := WALK.H;
	S	 : S_TYPE;
	SOURCE_DEF : TREE;
	PRIOR_DEF  : TREE;
```

**Bloc à insérer après l'ancre**

```ada
	MARQUE	 : constant INTEGER := MARQUE_ALLOCATION;			--| DEBUT DES NOEUDS FABRIQUES POUR CE CORPS
```

### WALK, fin de DN_SUBPROGRAM_BODY et marque d'entrée de DN_PACKAGE_BODY

**Ancre**

```ada
	end if;
	WALK_UNIT_DESC (SOURCE_NAME, BODY_NODE, H);
	if FIRST_NAME.TY = DN_GENERIC_ID then
	  MAKE_DEF_VISIBLE (SOURCE_DEF);
	end if;
	LEAVE_BODY (SOURCE_DEF, S);
```

**Bloc à remplacer**

```ada
        end;

      when DN_PACKAGE_BODY =>
        declare
	SOURCE_NAME : TREE := D (AS_SOURCE_NAME, NODE);
	BODY_NODE	  : TREE := D (AS_BODY, NODE);

	FIRST_NAME : TREE;
	H	 : H_TYPE := WALK.H;
	S	 : S_TYPE;
	SOURCE_DEF : TREE;
```

**Bloc à insérer à la place**

```ada
	if FIRST_NAME.TY = DN_GENERIC_ID and then BODY_NODE.TY /= DN_STUB then
	  D (SM_BODY, FIRST_NAME, NODE);						--| CORPS DU GENERIQUE, A COPIER PAR LES INSTANCIATIONS
	  GEN_SUBS.NOTER_CORPS_GENERIQUE (FIRST_NAME, NODE, MARQUE);
	end if;
        end;

      when DN_PACKAGE_BODY =>
        declare
	SOURCE_NAME : TREE := D (AS_SOURCE_NAME, NODE);
	BODY_NODE	  : TREE := D (AS_BODY, NODE);

	FIRST_NAME : TREE;
	H	 : H_TYPE := WALK.H;
	S	 : S_TYPE;
	SOURCE_DEF : TREE;
	MARQUE	 : constant INTEGER := MARQUE_ALLOCATION;			--| DEBUT DES NOEUDS FABRIQUES POUR CE CORPS
```

### WALK, fin de DN_PACKAGE_BODY

**Ancre**

```ada
	      REPROCESS_USE_CLAUSES (D (AS_DECL_S1, SPEC), H);
	      REPROCESS_USE_CLAUSES (D (AS_DECL_S2, SPEC), H);
	    end if;
	  end;
	  WALK_UNIT_DESC (SOURCE_NAME, BODY_NODE, H);
	  LEAVE_BODY (SOURCE_DEF, S);
```

**Bloc à insérer après l'ancre**

```ada
	  if FIRST_NAME.TY = DN_GENERIC_ID then
	    D (SM_BODY, FIRST_NAME, NODE);						--| CORPS DU GENERIQUE, A COPIER PAR LES INSTANCIATIONS
	    GEN_SUBS.NOTER_CORPS_GENERIQUE (FIRST_NAME, NODE, MARQUE);
	  end if;
```


## `idl-sem_phase.adb`

### Spécification de GEN_SUBS

**Ancre**

```ada
  --|------------------------------------------------------------------------------------------------
  package GEN_SUBS is

    NODE_HASH_SIZE		: constant	:= 131;
    type NODE_ARRAY_TYPE	is array( 0 .. INTEGER( NODE_HASH_SIZE - 1 ) ) of TREE;
    type NODE_HASH_TYPE	is record
```

**Bloc à remplacer**

```ada
			  LIMIT	: NATURAL		:= 32000;
			  A	: NODE_ARRAY_TYPE	:= (others => TREE_VOID);
			end record;

    procedure INSERT_NODE_HASH	( NODE_HASH :in out NODE_HASH_TYPE; NEW_NODE :TREE;
				  OLD_NODE :TREE );
    procedure REPLACE_NODE		( NODE :in out TREE; NODE_HASH :in out NODE_HASH_TYPE );
    procedure SUBSTITUTE_ATTRIBUTES	( NODE :in out TREE; NODE_HASH :in out NODE_HASH_TYPE;
				  H_IN :H_TYPE );
    procedure SUBSTITUTE		( NODE :in out TREE; NODE_HASH :in out NODE_HASH_TYPE;
				  H_IN :H_TYPE );
```

**Bloc à insérer à la place**

```ada
			  LIMIT	: NATURAL		:= 1_000_000;
			  A	: NODE_ARRAY_TYPE	:= (others => TREE_VOID);
			  COPIE_CORPS	: BOOLEAN		:= FALSE;				--| COPIE D'UN CORPS GENERIQUE EN COURS
			  AST_DEB	: INTEGER		:= 0;					--| NOEUDS DU CORPS FABRIQUES PAR L'ANALYSE SYNTAXIQUE
			  AST_FIN	: INTEGER		:= 0;
			  SEM_DEB	: INTEGER		:= 0;					--| NOEUDS FABRIQUES PENDANT L'ANALYSE SEMANTIQUE DU CORPS
			  SEM_FIN	: INTEGER		:= 0;
			end record;

    PAGE_LIB_FIN		: INTEGER		:= 0;						--| DERNIERE PAGE AU DEBUT DE SEM_PHASE (PAGES SYNTAXIQUES, PUIS WITHEES)
    PAGE_SEM_ZERO		: INTEGER		:= 0;						--| PREMIERE PAGE DU LIEU D'INSERTION 1 EN SEM_PHASE

    procedure INSERT_NODE_HASH	( NODE_HASH :in out NODE_HASH_TYPE; NEW_NODE :TREE;
				  OLD_NODE :TREE );
    procedure REPLACE_NODE		( NODE :in out TREE; NODE_HASH :in out NODE_HASH_TYPE );
    procedure SUBSTITUTE_ATTRIBUTES	( NODE :in out TREE; NODE_HASH :in out NODE_HASH_TYPE;
				  H_IN :H_TYPE );
    procedure SUBSTITUTE		( NODE :in out TREE; NODE_HASH :in out NODE_HASH_TYPE;
				  H_IN :H_TYPE );
    procedure NOTER_CORPS_GENERIQUE	( GENERIC_ID :TREE; CORPS :TREE; SEM_DEB :INTEGER );
    procedure COPIER_CORPS_GENERIQUE	( UNIT_ID :TREE; GENERIC_ID :TREE;
				  NODE_HASH :in out NODE_HASH_TYPE; H_IN :H_TYPE );
```

### Corps de SEM_PHASE (début de l'analyse)

**Ancre**

```ada

        FIX_PRE;

      else
        SEM_GLOB.INITIALIZE_GLOBAL_DATA;
        INITIALIZE_PRAGMA_ATTRIBUTE_DEFS;
```

**Bloc à insérer après l'ancre**

```ada
        GEN_SUBS.PAGE_LIB_FIN  := INTEGER( LAST_BLOCK );
        GEN_SUBS.PAGE_SEM_ZERO := MARQUE_ALLOCATION / 129;
        if  GEN_SUBS.PAGE_SEM_ZERO = 0  then								--| LIEU D'INSERTION 1 REINITIALISE : PREMIERE PAGE NEUVE
	GEN_SUBS.PAGE_SEM_ZERO := GEN_SUBS.PAGE_LIB_FIN + 1;
        end if;
```

