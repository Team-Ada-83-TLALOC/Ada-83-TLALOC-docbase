# Lot 17 — scalaires et accès `out` / `in out` passés par copie ; égalité des records à trous

*24 novembre 2026. Relatif à l'état après le lot 16 (`lot16.patch` appliqué sur `03525651`). Note : `conception_copie_parametres.md`, validée le 24 novembre (génériques exclus).*

## Contenu

**1. Copie côté appelant (LRM 6.2, 6.4.1)** — `expander-instructions.adb`, `CODE_PROCEDURE_CALL`.

Pour un formel `out` ou `in out` de type scalaire ou d'accès (`COPIE_PAR_VALEUR`), dont l'actuel est un nom (objet, formel `out` / `in out` de l'englobant, composant indexé ou sélecté, `X.ALL`) :
- avant l'appel : l'adresse de l'actuel est rangée dans `__CA<n>` ; sa valeur est copiée dans `__CP<n>`, après contrôle contre le sous-type du formel pour `in out` ; on passe `@__CP<n>`. Pour `out`, la valeur est copiée sans contrôle : l'appelé peut relire son `out` (tolérance C3) ;
- après le `CALL` : `__CP<n>` est contrôlée contre le sous-type de l'**actuel**, puis rangée à l'adresse gardée. Si l'appelé lève une exception, ce code n'est pas exécuté et l'actuel reste intact ;
- l'appelé ne change pas : il reçoit toujours une adresse.

Exclus (passage par adresse inchangé) : corps génériques et formels de type générique (lot ultérieur, décision du 24 novembre), actuels convertis (`T (V)`, sauf le cas d'accès déjà ramené à `V`), objets renommés, sélections dynamiques (option B).

`VUE_CONTROLE` perce la vue privée mais garde un sous-type d'accès contraint (`FULL_TYPE_VIEW` le ramènerait à sa base et perdrait la contrainte : c'était la cause de régressions sur c64103e/f et c64104f à m pendant le prototype). L'ancien contrôle d'accès contraint, avant et après l'appel, ne s'applique plus qu'aux actuels non copiés.

**2. Égalité des records à trous d'alignement** — `expander-expressions.adb`, `CODE_RECORD_EQUALITY`.

Défaut latent révélé par le point 1 (c41301a). Un record sans variantes était comparé par un `BLKCMP` total, en supposant les champs contigus. Or `STATOFS` aligne records, flottants et accès sur 8 octets : `TYPE T5 IS RECORD I : INTEGER; J : T1; END RECORD` laisse 4 octets de remplissage, **non initialisés** dans un objet de cadre. Le résultat dépendait du contenu résiduel de la pile ; les nouvelles cellules du point 1 l'ont changé.
- `TROUS_DE_REMPLISSAGE` reproduit la règle d'alignement (miroir de `STATIC_TYPE_ALIGN_BYTES` et `STATIC_RECORD_SIZE_BITS`). Elle répond `TRUE` seulement si elle voit un trou **et** que chaque champ est comparable (scalaire, accès, record sans variantes, tableau contraint de taille statique). Dans le doute, elle répond `FALSE` et l'on garde le `BLKCMP` d'avant.
- La nouvelle branche compare champ par champ (ET cumulés), récursivement pour un champ record lui-même à trous ; les autres champs composites restent comparés par `BLKCMP` de leur taille.
- Hors champ : un tableau de records à trous, ou un record à variantes contenant un champ à trous, reste comparé octet par octet.

C'est une zone nouvelle, non annoncée par la note : à valider avec le lot. Sans elle, le point 1 perd c41301a.

## Mesures

| Compilateur | Lot 16 | Lot 17 | Perdus | TROU |
|---|---|---|---|---|
| T1m | 668 | **672** | 0 | 150 → 150 |
| T2 | 668 | **672** | 0 | 150 → 150 |

- Gagnés : c62003a, c62003b, c64104a, ce3905c.
- c64104c et c64105a, cités par la note, ne relèvent pas de ce lot : c64104c porte sur les bornes d'un **tableau** à l'appel, c64105a reste à analyser.
- Point fixe T2 = T3 (`cmp` identique, chaîne TARGET_CODE). Taille de T2 : 14 351 656 → 14 542 848 octets (+1,3 %). À sources égales (celles du lot 16), le compilateur du lot 17 ne produit que +26 040 octets (+0,18 %) : cellules de copie et égalités champ par champ ; le reste vient du code ajouté à l'expanseur lui-même (mesure du 24 novembre, corrigée après livraison).
- Témoins : tous passent avec T1m et T2 (sauf `agg2`, `agg3`). Nouveaux : `copie1` (copie, contrôles d'entrée et de retour, composants, propagation d'un `out`, privé, accès), `copie2` (composant de composant en actuel `out` / `in out`, forme de c41301a), `eqtrou1` (égalité de records à trous après une procédure qui salit la pile ; il échoue sans le point 2).

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-expressions.adb`

### CODE_RECORD_EQUALITY (fonction TROUS_DE_REMPLISSAGE, après OPERAND_DATA_ADDRESS)

**Ancre**

```ada
--      if  E.TY = DN_USED_OBJECT_ID  or else  E.TY = DN_FUNCTION_CALL  then
--        PUT_LINE( tab & "LA  ,  0" );							-- @doublet -> data_ptr
--      end if;
    end	OPERAND_DATA_ADDRESS;
	--------------------

```

**Bloc à insérer après l'ancre**

```ada
		-----------------------
    function	TROUS_DE_REMPLISSAGE	( REC : TREE )	return BOOLEAN
    is		-----------------------
	-- Record SANS variantes dont le layout STATOFS laisse des TROUS d'alignement
	-- (I : INTEGER puis J : record, aligne a 8) : le remplissage n'est pas initialise,
	-- un BLKCMP total le comparerait (c41301a).  Miroir de STATIC_TYPE_ALIGN_BYTES et
	-- STATIC_RECORD_SIZE_BITS (types_decls).  Reponse PRUDENTE : TRUE seulement si un
	-- trou est vu ET que chaque champ est comparable par EMIT_FIELD_CMP ; dans le doute,
	-- FALSE (BLKCMP total, comportement anterieur).
      CUMUL	: NATURAL	:= 0;
      TROU	: BOOLEAN	:= FALSE;
      OK	: BOOLEAN	:= TRUE;
      DECL_S	: SEQ_TYPE;
      DECL	: TREE;

		------------
      function	ALIGN_OCTETS	( T : TREE )	return NATURAL
      is		------------
        TS	: TREE	:= FULL_TYPE_VIEW( T );
        B	: TREE;
      begin
        if  TS.TY = DN_INTEGER  or else  TS.TY = DN_ENUMERATION  or else  TS.TY = DN_FIXED  then
	case  OPER_SIZ_CHAR( TS )  is
	  when 'B'		=>  return 1;
	  when 'W'		=>  return 2;
	  when 'D'		=>  return 4;
	  when others	=>  return 8;
	end case;
        elsif  TS.TY = DN_CONSTRAINED_ARRAY  or else  TS.TY = DN_ARRAY  then
	B := D( SM_BASE_TYPE, TS );
	if  B = TREE_VOID  or else  B = TREE_NIL  then
	  B := TS;
	end if;
	if  B.TY = DN_ARRAY  and then  DB( SM_IS_PACKED, B )  then
	  return 1;
	end if;
	return  ALIGN_OCTETS( D( SM_COMP_TYPE, B ) );
        end if;
        return 8;										-- flottant, acces, record
      end	ALIGN_OCTETS;
	------------

		-----
      procedure	CHAMP	( COMP_ID : TREE )
      is		-----
        TS	: TREE	:= FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );
        A	: NATURAL;
        S	: NATURAL	:= 0;
      begin
        if  TS.TY = DN_CONSTRAINED_RECORD  then
	TS := FULL_TYPE_VIEW( D( SM_BASE_TYPE, TS ) );
        end if;
        if  EST_ACCES( TS )  then
	S := CODI.ADDR_SIZE;
        elsif  TS.TY in CLASS_SCALAR  then							-- taille du conteneur (la base)
	case  OPER_SIZ_CHAR( TS )  is
	  when 'B'		=>  S := 1;
	  when 'W'		=>  S := 2;
	  when 'D'		=>  S := 4;
	  when others	=>  S := 8;
	end case;
        elsif  ( TS.TY = DN_RECORD
		    and then  ( D( AS_VARIANT_PART, D( SM_COMP_LIST, TS ) ) = TREE_VOID
			      or else  D( AS_VARIANT_PART, D( SM_COMP_LIST, TS ) ) = TREE_NIL ) )
	  or else  TS.TY = DN_CONSTRAINED_ARRAY
        then
	if  D( CD_IMPL_SIZE, TS ) /= TREE_VOID  and then  DI( CD_IMPL_SIZE, TS ) > 0  then
	  S := ( DI( CD_IMPL_SIZE, TS ) + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT;
	end if;
        end if;
        if  S = 0  then									-- champ non comparable ou taille
	OK := FALSE;									-- inconnue : garder le BLKCMP
	return;
        end if;
        A := ALIGN_OCTETS( TS );
        if  CUMUL mod A /= 0  then
	TROU := TRUE;
	CUMUL := ( ( CUMUL + A - 1 ) / A ) * A;
        end if;
        CUMUL := CUMUL + S;
      end	CHAMP;
	-----

    begin
      DECL_S := LIST( D( SM_DISCRIMINANT_S, REC ) );
      while  OK  and then  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        declare
	ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DECL ) );
	ID	: TREE;
        begin
	while  OK  and then  not IS_EMPTY( ID_S )  loop
	  POP( ID_S, ID );
	  CHAMP( ID );
	end loop;
        end;
      end loop;
      DECL_S := LIST( D( AS_DECL_S, D( SM_COMP_LIST, REC ) ) );
      while  OK  and then  not IS_EMPTY( DECL_S )  loop
        POP( DECL_S, DECL );
        if  DECL.TY /= DN_NULL_COMP_DECL  then
	declare
	  ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DECL ) );
	  ID	: TREE;
	begin
	  while  OK  and then  not IS_EMPTY( ID_S )  loop
	    POP( ID_S, ID );
	    CHAMP( ID );
	  end loop;
	end;
        end if;
      end loop;
      return  OK  and then  TROU;

    end	TROUS_DE_REMPLISSAGE;
	-----------------------

```

### CODE_RECORD_EQUALITY (nouvelle branche : record sans variantes à trous, comparaison champ par champ)

**Ancre**

```ada
	      CMP_CHAMP( ID );
	    end loop;
	  end if;
	end loop;
        end;

```

**Bloc à remplacer**

```ada
      elsif  VP_ROOT = TREE_VOID  or else  VP_ROOT = TREE_NIL  then

		-- Record SANS variantes : BLKCMP total (champs arrondis au
		-- STORAGE_UNIT et contigus : comparaison memoire sure).
        OPERAND_DATA_ADDRESS( PRM_1 );							-- @A

```

**Bloc à insérer à la place**

```ada
      elsif  ( VP_ROOT = TREE_VOID  or else  VP_ROOT = TREE_NIL )
	and then  TROUS_DE_REMPLISSAGE( BASE )
      then
		-- Record SANS variantes a TROUS d'alignement : le remplissage n'est pas
		-- initialise, BLKCMP total serait faux (c41301a).  Champ par champ,
		-- ET cumules ; un champ record a trous est compare recursivement, les
		-- autres champs composites par BLKCMP de leur taille.
        declare
	EQ_UID	:constant STRING	:= NEW_LABEL;
	A_VAR	:constant STRING	:= "EQA_" & EQ_UID;
	B_VAR	:constant STRING	:= "EQB_" & EQ_UID;

			--------
	procedure	COMPARER	( REC : TREE;  AV, BV : STRING )
	is		--------
	  REC_NAME	: TREE		:= D( XD_SOURCE_NAME, REC );
	  REC_STR	:constant STRING	:= TYPE_INFO_STR( REC );
	  DECL_S	: SEQ_TYPE;
	  DECL		: TREE;

			-----
	  procedure	CHAMP	( COMP_ID : TREE )
	  is		-----
	    F_STR	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, COMP_ID ) );
	    F_TYPE	: TREE		:= FULL_TYPE_VIEW( D( SM_OBJ_TYPE, COMP_ID ) );

			----------
	    procedure	ADR_CHAMP	( V : STRING )					-- @V.F
	    is		----------
	    begin
	      PUT_LINE( tab & "LA  " & LVL & ", " & V );
	      PUT( tab & "LVA" & tab & ", " );  CODI.REGIONS_PATH( REC_NAME );  PUT_LINE( REC_STR & "." & F_STR );
	    end	ADR_CHAMP;
			----------
	  begin
	    if  F_TYPE.TY = DN_CONSTRAINED_RECORD  then
	      F_TYPE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, F_TYPE ) );
	    end if;

	    if  F_TYPE.TY in CLASS_SCALAR  or else  EST_ACCES( F_TYPE )  then
	      PUT( tab & OPER_LOADI_STR( F_TYPE ) & tab & LVL & ", " & AV & ", " );
	      CODI.REGIONS_PATH( REC_NAME );  PUT_LINE( REC_STR & "." & F_STR );
	      PUT( tab & OPER_LOADI_STR( F_TYPE ) & tab & LVL & ", " & BV & ", " );
	      CODI.REGIONS_PATH( REC_NAME );  PUT_LINE( REC_STR & "." & F_STR );
	      PUT_LINE( tab & "CEQ" );

	    elsif  F_TYPE.TY = DN_RECORD  and then  TROUS_DE_REMPLISSAGE( F_TYPE )  then
	      declare									--| record imbrique a trous : recursion
	        AV2	:constant STRING	:= AV & "_" & NEW_LABEL;
	        BV2	:constant STRING	:= BV & "_" & NEW_LABEL;
	      begin
	        PUT_LINE( "VAR" & tab & AV2 & ", Q" );
	        PUT_LINE( "VAR" & tab & BV2 & ", Q" );
	        ADR_CHAMP( AV );  PUT_LINE( tab & "SA  " & LVL & ", " & AV2 );
	        ADR_CHAMP( BV );  PUT_LINE( tab & "SA  " & LVL & ", " & BV2 );
	        PUT_LINE( tab & "LI" & tab & "1" );
	        COMPARER( F_TYPE, AV2, BV2 );
	      end;

	    elsif  F_TYPE.TY = DN_RECORD  then							--| record sans trou : BLKCMP de sa taille
	      ADR_CHAMP( AV );
	      PUT( tab & "LI" & tab );  CODI.REGIONS_PATH( D( XD_SOURCE_NAME, F_TYPE ) );  PUT_LINE( TYPE_INFO_STR( F_TYPE ) & ".size" );
	      ADR_CHAMP( BV );
	      PUT_LINE( tab & "BLKCMP" );

	    else										--| tableau contraint de taille statique
	      ADR_CHAMP( AV );								--| (garanti par TROUS_DE_REMPLISSAGE)
	      PUT_LINE( tab & "LI" & tab & IMAGE( ( DI( CD_IMPL_SIZE, F_TYPE ) + CODI.STORAGE_UNIT - 1 ) / CODI.STORAGE_UNIT ) );
	      ADR_CHAMP( BV );
	      PUT_LINE( tab & "BLKCMP" );
	    end if;
	    PUT_LINE( tab & "ET" );
	  end	CHAMP;
		-----

	begin
	  DECL_S := LIST( D( SM_DISCRIMINANT_S, REC ) );
	  while  not IS_EMPTY( DECL_S )  loop
	    POP( DECL_S, DECL );
	    declare
	      ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DECL ) );
	      ID	: TREE;
	    begin
	      while  not IS_EMPTY( ID_S )  loop
	        POP( ID_S, ID );  CHAMP( ID );
	      end loop;
	    end;
	  end loop;
	  DECL_S := LIST( D( AS_DECL_S, D( SM_COMP_LIST, REC ) ) );
	  while  not IS_EMPTY( DECL_S )  loop
	    POP( DECL_S, DECL );
	    if  DECL.TY /= DN_NULL_COMP_DECL  then
	      declare
	        ID_S	: SEQ_TYPE	:= LIST( D( AS_SOURCE_NAME_S, DECL ) );
	        ID	: TREE;
	      begin
	        while  not IS_EMPTY( ID_S )  loop
		  POP( ID_S, ID );  CHAMP( ID );
	        end loop;
	      end;
	    end if;
	  end loop;
	end	COMPARER;
		--------

        begin
	PUT_LINE( "VAR" & tab & A_VAR & ", Q" );
	PUT_LINE( "VAR" & tab & B_VAR & ", Q" );
	OPERAND_DATA_ADDRESS( PRM_1 );
	PUT_LINE( tab & "SA  " & LVL & ", " & A_VAR );
	OPERAND_DATA_ADDRESS( PRM_2 );
	PUT_LINE( tab & "SA  " & LVL & ", " & B_VAR );
	PUT_LINE( tab & "LI" & tab & "1" );							-- accumulateur
	COMPARER( BASE, A_VAR, B_VAR );
        end;

      elsif  VP_ROOT = TREE_VOID  or else  VP_ROOT = TREE_NIL  then

		-- Record SANS variantes : BLKCMP total (champs arrondis au
		-- STORAGE_UNIT et contigus : comparaison memoire sure).
        OPERAND_DATA_ADDRESS( PRM_1 );							-- @A

```


## `expander-instructions.adb`

### CODE_PROCEDURE_CALL (déclarations : table des copies)

**Ancre**

```ada
    LBL		: LABEL_TYPE	:= LABEL_TYPE( DI( CD_LABEL, PROC_ID ) );

    SPEC_PRM_GRP_S  : SEQ_TYPE	:= LIST( D( AS_PARAM_S, D( SM_SPEC, PROC_ID) ) );
    FRM_PRM_GRP	: TREE;
    SPEC_PRM_ID_S	: SEQ_TYPE;

```

**Bloc à insérer après l'ancre**

```ada
    MAX_COPIES	:constant	:= 64;									--| LRM 6.2 : scalaires et acces out / in out PAR
    type T_COPIE	is record									--| COPIE, cote appelant (note conception_copie_
		  FRM, ACT	: TREE;								--| parametres) : l'appele recoit l'adresse d'une
		  LBL		: LABEL_TYPE;							--| cellule __CP<n> ; __CA<n> garde l'adresse de
		end record;									--| l'actuel pour la recopie au retour normal
    COPIES	: array( 1 .. MAX_COPIES ) of T_COPIE;
    NB_COPIES	: NATURAL	:= 0;

```

### CODE_PROCEDURE_CALL (fonctions COPIE_PAR_VALEUR, VUE_CONTROLE, SOUS_TYPE_ACTUEL ; variable COPIE d'INVERSE_RECURSE_ON_PARAMETERS)

**Ancre**

```ada
      end loop;
      return FALSE;

    end	IS_IN_CURRENT_GENERIC;
	---------------------

```

**Bloc à remplacer**

```ada
			-----------------------------
    procedure		INVERSE_RECURSE_ON_PARAMETERS
    is			-----------------------------
      ACT_PRM	: TREE;
      FRM_PRM_ID	: TREE;
```

**Bloc à insérer à la place**

```ada
		----------------
    function	COPIE_PAR_VALEUR	( FRM, ACT :TREE ) return BOOLEAN
    is		----------------
	-- Formel out / in out scalaire ou d'acces, actuel NOMME dont l'adresse est empilee
	-- par INVERSE_RECURSE_ON_PARAMETERS.  Hors corps generiques (lot ulterieur) ; hors
	-- conversion en actuel (sauf T (V) d'acces, deja ramene a V) ; hors renommage.
      F_TYPE	: TREE;
      DEFN	: TREE;
    begin
      if  CODI.IN_GENERIC_BODY
        or else  ( FRM.TY /= DN_OUT_ID  and then  FRM.TY /= DN_IN_OUT_ID )
      then
        return FALSE;
      end if;
      F_TYPE := CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, FRM ) );
      if  not ( F_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( F_TYPE ) )
        or else  EXPRESSIONS.IS_GENERIC_FORMAL_TYPE( D( XD_SOURCE_NAME, D( SM_OBJ_TYPE, FRM ) ) )
        or else  CODI.EST_SELECTION_DYNAMIQUE( ACT )
      then
        return FALSE;
      end if;
      if  ACT.TY = DN_USED_OBJECT_ID  then
        DEFN := D( SM_DEFN, ACT );
        if  DEFN.TY = DN_VARIABLE_ID  then
	return  not DB( SM_RENAMES_OBJ, DEFN );
        end if;
        return  DEFN.TY = DN_OUT_ID  or else  DEFN.TY = DN_IN_OUT_ID;
      end if;
      return  ACT.TY = DN_INDEXED  or else  ACT.TY = DN_SELECTED  or else  ACT.TY = DN_ALL;

    end	COPIE_PAR_VALEUR;
	----------------

		--------------
    function	VUE_CONTROLE	( T :TREE ) return TREE
    is		--------------
	-- Vue a CONTROLER : la vue privee est percee, mais un sous-type d'acces contraint
	-- reste tel quel (FULL_TYPE_VIEW le ramenerait a sa base, sans contrainte).
    begin
      if  T.TY = DN_PRIVATE  or else  T.TY = DN_L_PRIVATE  then
        return  CODI.FULL_TYPE_VIEW( T );
      end if;
      return  T;

    end	VUE_CONTROLE;
	--------------

		----------------
    function	SOUS_TYPE_ACTUEL	( ACT :TREE ) return TREE
    is		----------------
	-- Sous-type de l'actuel, contre lequel la valeur rendue est controlee (LRM 6.4.1).
    begin
      if  ACT.TY = DN_USED_OBJECT_ID  then
        return  VUE_CONTROLE( D( SM_OBJ_TYPE, D( SM_DEFN, ACT ) ) );
      end if;
      return  VUE_CONTROLE( D( SM_EXP_TYPE, ACT ) );

    end	SOUS_TYPE_ACTUEL;
	----------------

			-----------------------------
    procedure		INVERSE_RECURSE_ON_PARAMETERS
    is			-----------------------------
      ACT_PRM	: TREE;
      FRM_PRM_ID	: TREE;
      COPIE	: BOOLEAN	:= FALSE;							--| actuel passe par COPIE (cellule __CP<n>)
```

### INVERSE_RECURSE_ON_PARAMETERS (copie d'entrée)

**Ancre**

```ada
	end if;

        else
	EXPRESSIONS.CODE_EXP( ACT_PRM );
        end if;

```

**Bloc à insérer après l'ancre**

```ada
	-- LRM 6.2 / 6.4.1 : out / in out scalaire ou d'acces PAR COPIE.  Pile = @actuel ;
	-- on la range dans __CA<n>, on copie la valeur dans __CP<n> (in out : controlee
	-- contre le sous-type du formel ; out : copiee sans controle, l'appele peut la
	-- relire -- tolerance C3) et on passe @__CP<n>.  Recopie apres le CALL.
        if  COPIE_PAR_VALEUR( FRM_PRM_ID, ACT_PRM )  and then  NB_COPIES < MAX_COPIES  then
	declare
	  LBL		: LABEL_TYPE	:= NEW_LABEL;
	  LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	  CA		:constant STRING	:= "__CA" & LABEL_STR( LBL );
	  CP		:constant STRING	:= "__CP" & LABEL_STR( LBL );
	  F_TYPE	: TREE		:= D( SM_OBJ_TYPE, FRM_PRM_ID );
	begin
	  COPIE := TRUE;
	  NB_COPIES := NB_COPIES + 1;
	  COPIES( NB_COPIES ) := ( FRM_PRM_ID, ACT_PRM, LBL );
	  PUT_LINE( "VAR " & CA & ", Q" );
	  PUT_LINE( "VAR " & CP & ", " & OPER_SIZ_CHAR( F_TYPE ) );
	  PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & CA );					-- @actuel
	  PUT_LINE( tab & OPER_LOADI_STR( F_TYPE ) & tab & LVL_STR & ", " & CA & ", 0" );		-- valeur de l'actuel
	  if  FRM_PRM_ID.TY = DN_IN_OUT_ID  then
	    EXPRESSIONS.CODE_RANGE_CHECK( VUE_CONTROLE( F_TYPE ) );			-- avant l'appel : sous-type du formel
	  end if;
	  PUT_LINE( tab & 'S' & OPER_SIZ_CHAR( F_TYPE ) & tab & LVL_STR & ", " & CP );
	  PUT_LINE( tab & "LVA" & tab & LVL_STR & ", " & CP );					-- @copie, passee a l'appele
	end;
        end if;

```

### INVERSE_RECURSE_ON_PARAMETERS (E-D2 : accès contraint non copié seulement)

**Ancre**

```ada
	      end;
	    end loop;
	  end if;
	end;
        end if;

```

**Bloc à remplacer**

```ada
	-- E-D2 : gamme du SOUS-TYPE DU FORMEL (LRM 6.4.1), mode in seul.
	-- Les modes out/in_out posent une ADRESSE : pas de check ici
	-- (copy-back hors perimetre 1, consigne).
        if  FRM_PRM_ID.TY = DN_IN_ID  then
	EXPRESSIONS.CODE_RANGE_CHECK( D( SM_OBJ_TYPE, FRM_PRM_ID ) );
        elsif  FRM_PRM_ID.TY = DN_IN_OUT_ID
```

**Bloc à insérer à la place**

```ada
	-- E-D2 : gamme du SOUS-TYPE DU FORMEL (LRM 6.4.1), mode in.  Les in out copies
	-- (COPIE) sont controles ci-dessus ; reste ici l'acces contraint non copie.
        if  FRM_PRM_ID.TY = DN_IN_ID  then
	EXPRESSIONS.CODE_RANGE_CHECK( D( SM_OBJ_TYPE, FRM_PRM_ID ) );
        elsif  FRM_PRM_ID.TY = DN_IN_OUT_ID  and then  not COPIE
```

### CODE_PROCEDURE_CALL (après le CALL : recopie contrôlée)

**Ancre**

```ada

    if  NEGATION  then										--| "/=" implicite : NOT du resultat booleen
      PUT_LINE( tab & "LI" & tab & "1" );								--| du "=" (LRM 6.7)
      PUT_LINE( tab & "OUX" );
    end if;

```

**Bloc à insérer après l'ancre**

```ada
			--| LRM 6.2 / 6.4.1 : retour NORMAL seulement (une exception de l'appele
			--| saute ce code : l'actuel reste intact).  Valeur controlee contre le
			--| sous-type de l'ACTUEL, puis rangee a l'adresse gardee dans __CA<n>.
    for  K in 1 .. NB_COPIES  loop
      declare
        LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
        F_TYPE	: TREE		:= D( SM_OBJ_TYPE, COPIES( K ).FRM );
      begin
        PUT_LINE( tab & OPER_LOAD_STR( F_TYPE ) & tab & LVL_STR & ", __CP" & LABEL_STR( COPIES( K ).LBL ) );
        EXPRESSIONS.CODE_RANGE_CHECK( SOUS_TYPE_ACTUEL( COPIES( K ).ACT ) );
        PUT_LINE( tab & "SI" & OPER_SIZ_CHAR( F_TYPE ) & tab & LVL_STR & ", __CA" & LABEL_STR( COPIES( K ).LBL ) & ", 0" );
      end;
    end loop;

```

### CODE_PROCEDURE_CALL (ancien contrôle d'accès au retour : actuels non copiés seulement)

**Ancre**

```ada
	  POP( ID_S, ID );
	  POP( ACT_S, ACT );
	  if  ACT.TY = DN_CONVERSION  then							--| T (V) en actuel : c'est V qui recoit
	    ACT := D( AS_EXP, ACT );								--| la valeur au retour (6.4.1)
	  end if;
	  if  ( ID.TY = DN_OUT_ID  or else  ID.TY = DN_IN_OUT_ID )
```

**Bloc à insérer après l'ancre**

```ada
	    and then  not COPIE_PAR_VALEUR( ID, ACT )						--| deja controle par la recopie
```

