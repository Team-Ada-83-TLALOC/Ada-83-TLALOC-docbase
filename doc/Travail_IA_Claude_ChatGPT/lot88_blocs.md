# Lot 88 : bornes des littéraux chaîne et de « & », contraintes d'accès anonymes, tranches, recouvrements

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `bin/_standrd.adb` (exécutif)

### CONCAT_STRING : bornes L'FIRST .. , R si L est nul

**Ancre**

```ada
  function		CONCAT_STRING	( L, R :STRING )	return STRING
  is			-------------
  -- Concatenation HORS LIGNE (taille de TLALOC, 26 novembre 2026).  Le code
  -- genere appelle cette fonction pour tout "&" dont les composants font un
  -- octet (CONCATENATION_OPERATOR) : convention fonction-tableau, descripteur
  -- resultat, puis R, puis L.  Meme resultat que le developpement en ligne :
```

**Bloc à remplacer**

```ada
  -- bornes 1 .. L'LENGTH + R'LENGTH, octets de L puis de R.  Ecrite SANS "&"
  -- (elle s'appellerait elle-meme).  Etiquette fixee par la declaration en
  -- tete de corps (CONCAT_STRING_L8, lot 30).
    RES		: STRING( 1 .. L'LENGTH + R'LENGTH );
  begin
    RES( 1 .. L'LENGTH ) := L;
    RES( L'LENGTH + 1 .. RES'LAST ) := R;
    return  RES;
```

**Bloc à insérer à la place**

```ada
  -- octets de L puis de R.  Ecrite SANS "&" (elle s'appellerait elle-meme).
  -- Etiquette fixee par la declaration en tete de corps (CONCAT_STRING_L8,
  -- lot 30).  Lot 88 (LRM 4.5.3) : L nul -> R ; sinon bornes L'FIRST ..
  -- (c42007e, c45342a).  Une borne L'FIRST < 1 (indice d'un autre type) garde
  -- 1 .. N : un STRING ne la porte pas.
  begin
    if  L'LENGTH = 0  then
      return  R;
    end if;
    if  L'FIRST < 1  then
      declare
        RES	: STRING( 1 .. L'LENGTH + R'LENGTH );
      begin
        RES( 1 .. L'LENGTH ) := L;
        RES( L'LENGTH + 1 .. RES'LAST ) := R;
        return  RES;
      end;
    end if;
    declare
      RES	: STRING( L'FIRST .. L'LAST + R'LENGTH );
    begin
      RES( L'FIRST .. L'LAST ) := L;
      RES( L'LAST + 1 .. RES'LAST ) := R;
      return  RES;
    end;
```


## `expander-declarations-types_decls.adb`

### CODE_TYPE_DECL : désigné d'accès contraint (ACCESS ACC (E))

**Ancre**

```ada
	if  DES.TY = DN_CONSTRAINED_RECORD								--| lot 34 (LRM 3.7.2) : designe record
	  and then  CODI.EST_RECORD_DYNAMIQUE( DES )						--| dynamique contraint -- compatibilite
	then											--| controlee a l'elaboration du type
	  DECLARATIONS.CODE_OBJET_DYNAMIQUE( DES, LIST( D( SM_NORMALIZED_DSCRMT_S, DES ) ),
					     SUR_LE_TAS => FALSE );
	  PUT_LINE( tab & "DROP" );
```

**Bloc à insérer après l'ancre**

```ada
	elsif  DES.TY = DN_CONSTRAINED_ACCESS  then						--| lot 88 : ACCESS ACC (E), designe acces
	  DECLARATIONS.CONTROLER_COMPATIBILITE( DES, ANONYME_SEUL => TRUE );			--| contraint (c37211e)
```

### CODE_RECORD_DECL : composant ACC (E) à contrainte fixe

**Ancre**

```ada
		and then  not CODI.EST_COMPOSANT_RECORD_DYNAMIQUE( ID )			--| a contrainte fixe (LRM 3.7.2)
		and then  CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ).TY = DN_CONSTRAINED_RECORD
		and then  FIXE( CODI.FULL_TYPE_VIEW( D( SM_OBJ_TYPE, ID ) ) )
	      then
		DECLARATIONS.CONTROLER_COMPATIBILITE( D( SM_OBJ_TYPE, ID ), COMP_ID => ID, OWNER => TYPE_SPEC,
						      ANONYME_SEUL => TRUE );
```

**Bloc à insérer après l'ancre**

```ada
	      elsif  ID.TY = DN_COMPONENT_ID						--| lot 88 : composant ACC (E), acces
		and then  D( SM_OBJ_TYPE, ID ).TY = DN_CONSTRAINED_ACCESS			--| contraint anonyme a contrainte fixe
		and then  CODI.FULL_TYPE_VIEW( D( SM_DESIG_TYPE, D( SM_OBJ_TYPE, ID ) ) ).TY = DN_CONSTRAINED_RECORD
		and then  FIXE( CODI.FULL_TYPE_VIEW( D( SM_DESIG_TYPE, D( SM_OBJ_TYPE, ID ) ) ) )	--| (LRM 3.7.2, c37211e)
	      then
		DECLARATIONS.CONTROLER_COMPATIBILITE( D( SM_OBJ_TYPE, ID ), ANONYME_SEUL => TRUE );
```


## `expander-declarations.adb`

### CODE_VC_NAME : constante d'un littéral, doublet aux bornes S'FIRST ..

**Ancre**

```ada
	  then											--| du composant non re-emissibles)
	    COVAR_ALLOCATE;
	    EXPRESSIONS.CODE_COPIE_TABLEAU( INIT_EXP, TYPE_SPEC, VC_STR & "_disp", VC_STR & "__u" );

	  elsif  INIT_EXP.TY = DN_STRING_LITERAL							-- objet NON contraint : bornes du litteral
	  then
```

**Bloc à remplacer**

```ada
	    EXPRESSIONS.CODE_STRING_LITERAL( INIT_EXP, VC_STR );
```

**Bloc à insérer à la place**

```ada
	    EXPRESSIONS.CODE_DOUBLET_LITTERAL( INIT_EXP, VC_STR,						--| lot 88 (LRM 4.2) : info aux bornes
			TYPE_CTX => CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, TYPE_SPEC ) ),		--| S'FIRST .. ; seul info_ptr est lu
			CONTROLE_NUL => TRUE );
	    PUT_LINE( tab & "LA , 8" );									--| du doublet (data_ptr : le STR)
	    PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__u" );
```

### CODE_VC_NAME : info_ptr déjà rangé

**Ancre**

```ada
	      PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	    end if;
	    PUT( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "_disp" );
	    if  CODI.DEBUG  then PUT( tab50 & "; array data ptr at _disp" ); end if;
	    NEW_LINE;

```

**Bloc à remplacer**

```ada
	    PUT_LINE( tab & "LCA" & tab & VC_STR & ".info_ptr" );						-- LOAD CONSTANT ADDRESS FOR INFO
	    PUT_LINE( tab & "LA" );
	    PUT( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__u" );
	    if  CODI.DEBUG  then PUT( tab50 & "; array info ptr at __u" ); end if;
	    NEW_LINE;

```

**Bloc à insérer à la place**

```ada
(rien)
```

### CODE_VC_NAME : objet X : ACC (E), type brut

**Ancre**

```ada

      if  CODI.GENERATE_BINARY_MAP  then
        PUT_LINE( " hexa_show 'var elab " & PRINT_NAME( D( LX_SYMREP, VC_NAME ) ) & " ', $" );
      end if;

      ELABORER_SOUS_TYPE_ANONYME;
```

**Bloc à remplacer**

```ada
      if  TYPE_SPEC.TY = DN_CONSTRAINED_ACCESS							--| lot 87 (LRM 3.7.2, 3.8) : X : P (E),
        and then  OBJECT_DECL /= TREE_VOID								--| contrainte ECRITE du designe record
        and then  D( AS_TYPE_DEF, OBJECT_DECL ).TY = DN_SUBTYPE_INDICATION				--| -- valeurs controlees (c37211b)
        and then  D( AS_CONSTRAINT, D( AS_TYPE_DEF, OBJECT_DECL ) ) /= TREE_VOID
      then
        CONTROLER_COMPATIBILITE( TYPE_SPEC, ANONYME_SEUL => TRUE );
      end if;
```

**Bloc à insérer à la place**

```ada
      if  D( SM_OBJ_TYPE, VC_NAME ).TY = DN_CONSTRAINED_ACCESS					--| lot 87 (LRM 3.7.2, 3.8) : X : P (E),
        and then  OBJECT_DECL /= TREE_VOID								--| contrainte ECRITE du designe record
        and then  D( AS_TYPE_DEF, OBJECT_DECL ).TY = DN_SUBTYPE_INDICATION				--| -- valeurs controlees (c37211b)
        and then  D( AS_CONSTRAINT, D( AS_TYPE_DEF, OBJECT_DECL ) ) /= TREE_VOID
      then
        CONTROLER_COMPATIBILITE( D( SM_OBJ_TYPE, VC_NAME ), ANONYME_SEUL => TRUE );		--| lot 88 : type BRUT (FULL_TYPE_VIEW
      end if;											--| suit l'acces contraint vers sa base)
```

### CONTROLER_INDICES_TABLEAU : corps

**Ancre**

```ada
				LVL_STR & ", " & TMP & "_F", LVL_STR & ", " & TMP & "_L" );
    end;
  end	CONTROLER_DISCRET_IMMEDIAT;
	--------------------------


```

**Bloc à insérer après l'ancre**

```ada
			------------------------
  procedure		CONTROLER_INDICES_TABLEAU	( CA :TREE )
  is			------------------------
	-- Lot 88 (LRM 3.6.1, 4.8) : contrainte d'indice d'un designe tableau ecrite
	-- dans une indication d'acces (ACC (L .. R), NEW ACC (L .. R)) : chaque
	-- intervalle non nul dans le sous-type d'indice de la base (c48008d).
	-- Statique : decide ici ; sinon bornes evaluees dans deux temporaires.
    IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_SUBTYPE_S, CA ) );
    BASE_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, CA ) ) ) );
    IDX		: TREE;
    BI		: TREE;
    RNG		: TREE;
    BRNG	: TREE;
    V_L, V_R, B_L, B_R	: INTEGER;
    OK_L, OK_R, OK_BL, OK_BR	: BOOLEAN;
  begin
    while  not IS_EMPTY( IDX_S )  and then  not IS_EMPTY( BASE_S )  loop
      POP( IDX_S, IDX );
      POP( BASE_S, BI );
      RNG := D( SM_RANGE, FULL_TYPE_VIEW( IDX ) );
      BI  := FULL_TYPE_VIEW( D( SM_TYPE_SPEC, BI ) );
      BRNG := D( SM_RANGE, BI );
      if  RNG /= TREE_VOID  and then  RNG.TY = DN_RANGE
        and then  DI( CD_IMPL_SIZE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, BI ) ) ) <= 32
      then
        TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP1, RNG ), V_L, OK_L );
        TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP2, RNG ), V_R, OK_R );
        OK_BL := FALSE;
        OK_BR := FALSE;
        if  BRNG /= TREE_VOID  and then  BRNG.TY = DN_RANGE  then
	TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP1, BRNG ), B_L, OK_BL );
	TYPES_DECLS.STATIC_BOUND_VALUE( D( AS_EXP2, BRNG ), B_R, OK_BR );
        end if;
        if  OK_L  and then  OK_R  and then  OK_BL  and then  OK_BR  then
	if  V_L <= V_R  and then  ( V_L < B_L  or else  V_R > B_R )  then
	  PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
	end if;
        else
	declare
	  LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
	  TMP	:constant STRING	:= "CIT" & LABEL_STR( NEW_LABEL );
	begin
	  PUT_LINE( "VAR" & tab & TMP & "_F, Q" );
	  PUT_LINE( "VAR" & tab & TMP & "_L, Q" );
	  EXPRESSIONS.CODE_EXP( D( AS_EXP1, RNG ) );
	  PUT_LINE( tab & "SQ" & tab & LVL & ", " & TMP & "_F" );
	  EXPRESSIONS.CODE_EXP( D( AS_EXP2, RNG ) );
	  PUT_LINE( tab & "SQ" & tab & LVL & ", " & TMP & "_L" );
	  TYPES_DECLS.CODE_COMPATIBILITE_BORNES( BI, BI, "LQ", LVL & ", " & TMP & "_F", LVL & ", " & TMP & "_L" );
	end;
        end if;
      end if;
    end loop;
  end	CONTROLER_INDICES_TABLEAU;
	------------------------


```

### CONTROLER_COMPATIBILITE : accès contraint lu sur le type brut, désigné tableau

**Ancre**

```ada
        end loop;
      end loop;
    end	VALEURS_SEULES;
	--------------

  begin
```

**Bloc à remplacer**

```ada
    if  C_TYPE.TY = DN_CONSTRAINED_ACCESS  and then  ACCES = TREE_VOID  then			--| lot 87 : ACC (E) anonyme (composant
      NOM := D( XD_SOURCE_NAME, C_TYPE );								--| de tableau, c37211e) : sa contrainte
      if  ANONYME_SEUL  and then  NOM /= TREE_VOID						--| de designe
        and then  ( NOM.TY = DN_SUBTYPE_ID  or else  NOM.TY = DN_TYPE_ID )
        and then  D( SM_TYPE_SPEC, NOM ) = C_TYPE
      then
        return;
      end if;
      CONTROLER_COMPATIBILITE( D( SM_DESIG_TYPE, C_TYPE ), ACCES => C_TYPE, COMP_ID => COMP_ID,
```

**Bloc à insérer à la place**

```ada
    if  T.TY = DN_CONSTRAINED_ACCESS  and then  ACCES = TREE_VOID  then				--| lot 87 : ACC (E) anonyme (composant
      NOM := D( XD_SOURCE_NAME, T );								--| de tableau, c37211e) : sa contrainte
      if  ANONYME_SEUL  and then  NOM /= TREE_VOID						--| de designe ; lot 88 : T BRUT
        and then  ( NOM.TY = DN_SUBTYPE_ID  or else  NOM.TY = DN_TYPE_ID )			--| (FULL_TYPE_VIEW suit l'acces
        and then  D( SM_TYPE_SPEC, NOM ) = T								--| contraint vers sa base)
      then
        return;
      end if;
      if  FULL_TYPE_VIEW( D( SM_DESIG_TYPE, T ) ).TY = DN_CONSTRAINED_ARRAY  then		--| lot 88 : ACC (L .. R)
        CONTROLER_INDICES_TABLEAU( FULL_TYPE_VIEW( D( SM_DESIG_TYPE, T ) ) );
        return;
      end if;
      CONTROLER_COMPATIBILITE( D( SM_DESIG_TYPE, T ), ACCES => T, COMP_ID => COMP_ID,
```


## `expander-expressions-agregats.adb`

### Composant chaîne d'agrégat : CODE_DOUBLET_LITTERAL

**Ancre**

```ada
	      PUT_LINE( tab & "LI" & tab & "3" );
	      PUT_LINE( tab & "SAR" );								-- LEN (octets)
	      if  COMP_EXP.TY = DN_STRING_LITERAL  then							-- nom UNIQUE : A, B : T := agregat
	        declare										-- code deux fois le meme arbre
		NOM	:constant STRING	:= "STRDYN_" & NEW_LABEL;
	        begin
```

**Bloc à remplacer**

```ada
		CODE_STRING_LITERAL( COMP_EXP, NOM );
		PUT_LINE( tab & "LCA" & tab & NOM & ".data_ptr" );
```

**Bloc à insérer à la place**

```ada
		CODE_DOUBLET_LITTERAL( COMP_EXP, NOM );	--| lot 88
```

### Valeur chaîne d'un composant : CODE_DOUBLET_LITTERAL

**Ancre**

```ada
      PUT_LINE( tab & "LI" & tab & "3" );
      PUT_LINE( tab & "SAR" );									-- LEN (octets)
      if  VALEUR.TY = DN_STRING_LITERAL  then
        declare
	NOM	:constant STRING	:= "STRDYN_" & NEW_LABEL;
        begin
```

**Bloc à remplacer**

```ada
	CODE_STRING_LITERAL( VALEUR, NOM );
	PUT_LINE( tab & "LCA" & tab & NOM & ".data_ptr" );
```

**Bloc à insérer à la place**

```ada
	CODE_DOUBLET_LITTERAL( VALEUR, NOM );	--| lot 88
```


## `expander-expressions-allocateurs.adb`

### CODE_SUBTYPE_ALLOCATOR : NEW ACC (E)

**Ancre**

```ada
    if  EST_ACCES_TABLEAU_NC( D( SM_EXP_TYPE, SUBTYPE_ALLOCATOR ) )  then				--| Q1b : en-tete de bornes
      ALLOUER_EN_TETE_CONTRAINT( DESIG_TYPE, TABLEAU_DESIGNE( D( SM_EXP_TYPE, SUBTYPE_ALLOCATOR ) ) );
      return;
    end if;

    CONTROLE_DESIGNE( DESIG_TYPE, "", D( SM_EXP_TYPE, SUBTYPE_ALLOCATOR ) );				--| lot 84 : NEW T, T contraint nomme
```

**Bloc à insérer après l'ancre**

```ada
    if  D( SM_DESIG_TYPE, SUBTYPE_ALLOCATOR ).TY = DN_CONSTRAINED_ACCESS  then			--| lot 88 : NEW ACC (E) -- contrainte du
      DECLARATIONS.CONTROLER_COMPATIBILITE( D( SM_DESIG_TYPE, SUBTYPE_ALLOCATOR ),			--| designe acces (LRM 4.8, c37211e)
					  ANONYME_SEUL => TRUE );
    end if;
```


## `expander-expressions-appels.adb`

### CONCATENATION_OPERATOR : GAUCHE_EN_UN

**Ancre**

```ada
	  ANON_G		:constant STRING	:= ANONYMOUS_NAME_AT( PRM_1 ) & "_" & CONCAT_UID & "_G";
	  ANON_D		:constant STRING	:= ANONYMOUS_NAME_AT( PRM_2 ) & "_" & CONCAT_UID & "_D";
	  ANON_R		:constant STRING	:= ANONYMOUS_NAME_AT( FUNCTION_CALL ) & "_" & CONCAT_UID & "_R";

	  TYPE_STR	:constant STRING	:= TYPE_INFO_STR( RES_TYPE );

```

**Bloc à insérer après l'ancre**

```ada
	  function  GAUCHE_EN_UN  return BOOLEAN  is						--| lot 88 : borne inferieure du resultat
	    IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, RES_TYPE ) ) ) );	--| sans correction : indice d'origine
	    IDX	: TREE;										--| statiquement 1, operande gauche
	    RNG	: TREE;										--| litteral chaine non vide ou
	    V	: TREE;										--| composant isole (S'FIRST)
	  begin
	    if  IS_EMPTY( IDX_S )  then  return  FALSE;  end if;
	    POP( IDX_S, IDX );
	    RNG := D( SM_RANGE, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX ) ) );
	    if  RNG = TREE_VOID  or else  RNG.TY /= DN_RANGE  then  return  FALSE;  end if;
	    V := D( SM_VALUE, D( AS_EXP1, RNG ) );
	    if  V = TREE_VOID  or else  V.PT /= HI  or else  V.NOTY /= DN_NUM_VAL
	      or else  DI( SM_VALUE, D( AS_EXP1, RNG ) ) /= 1
	    then
	      return  FALSE;
	    end if;
	    if  PRM_1.TY = DN_STRING_LITERAL  then
	      return  PRINT_NAME( D( LX_SYMREP, PRM_1 ) )'LENGTH > 2;
	    end if;
	    return  PRM_1.TY = DN_USED_CHAR
	      or else  ( D( SM_EXP_TYPE, PRM_1 ) /= TREE_VOID
		       and then  FULL_TYPE_VIEW( D( SM_EXP_TYPE, PRM_1 ) ).TY not in CLASS_UNCONSTRAINED_COMPOSITE
		       and then  FULL_TYPE_VIEW( D( SM_EXP_TYPE, PRM_1 ) ).TY /= DN_CONSTRAINED_ARRAY );
	  end  GAUCHE_EN_UN;

```

### CONCATENATION_OPERATOR : bornes du résultat en ligne

**Ancre**

```ada
	  PUT_LINE( tab & "BLKMOV" );

	  -- ---- Laisser @doublet_r sur la pile ----
	  PUT_LINE( tab & "LVA " & LVL & ", " & ANON_R & "_disp" );
	  end if;

```

**Bloc à insérer après l'ancre**

```ada
	  if  COMP_BITS /= CODI.STORAGE_UNIT  and then  not GAUCHE_EN_UN  then		--| lot 88 (LRM 4.5.3) : bornes du resultat
	    declare											--| L'FIRST .. ; R si L est nul.  Le
												--| developpement en ligne pose 1 .. N :
												--| corrige ici (le hors-ligne, octets,
												--| les pose lui-meme : CONCAT_STRING)
	      NUL	:constant STRING	:= NEW_LABEL;
	      FIN	:constant STRING	:= NEW_LABEL;
	    begin
	      CHAMP_TYPE( ANON_G, ".LST_1" );
	      CHAMP_TYPE( ANON_G, ".FST_1" );
	      PUT_LINE( tab & "CLT" );
	      PUT_LINE( tab & "BT  " & NUL );
	      CHAMP_TYPE( ANON_G, ".FST_1" );
	      PUT_LINE( tab & "BRA " & FIN );
	      PUT_LINE( NUL & ':' );
	      CHAMP_TYPE( ANON_D, ".FST_1" );
	      PUT_LINE( FIN & ':' );
	      PUT_LINE( tab & "DUP" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON_R & "_info._FST_1" );
	      PUT_LINE( tab & "LD  " & LVL & ", " & ANON_R & "_info._LST_1" );
	      PUT_LINE( tab & "ADD" );
	      PUT_LINE( tab & "DEC" );
	      PUT_LINE( tab & "SD  " & LVL & ", " & ANON_R & "_info._LST_1" );
	    end;
	  end if;

```


## `expander-expressions-composites.adb`

### CODE_COPIE_TABLEAU : paramètre RECOUVREMENT

**Ancre**

```ada
	    PUT_LINE( tab & "BLKMOV" );
	  end	CODE_AFFECTATION_EN_TETE;
		------------------------


			-------------------
```

**Bloc à remplacer**

```ada
	  procedure	CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING )
```

**Bloc à insérer à la place**

```ada
	  procedure	CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING;  RECOUVREMENT :BOOLEAN := FALSE )
```

### CODE_COPIE_TABLEAU : copie par un temporaire si la cible est au-dessus

**Ancre**

```ada
		PUT_LINE( tab & "CNE" );
		PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	      end loop;
	      PUT_LINE( SAUT & ":" );
	    end if;

```

**Bloc à insérer après l'ancre**

```ada
	    if  RECOUVREMENT  then									--| lot 88 (LRM 5.2.1) : source et cible
	      declare											--| peuvent se recouvrir (tranches d'un
		TMP	:constant STRING	:= "__CTT" & N;						--| meme objet) : @DST > @SRC -- copie par
		AVANT	:constant STRING	:= "__CTF" & N;						--| un temporaire de la co-pile (BLKMOV
												--| copie en montant, c52102a)
	      begin
		PUT_LINE( "VAR " & TMP & ", Q" );
		PUT_LINE( tab & "LA" & tab & LVL & ", " & DST_D );
		PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC_D );
		PUT_LINE( tab & "CGT" );
		PUT_LINE( tab & "BF" & tab & AVANT );
		PUT_LINE( tab & "LA" & tab & LVL & ", " & DST_I );
		PUT_LINE( tab & "LD" & tab & ", 0" );
		PUT_LINE( tab & "LI" & tab & "3" );
		PUT_LINE( tab & "SAR" );
		PUT_LINE( tab & "CO_VAR" );
		PUT_LINE( tab & "SA" & tab & LVL & ", " & TMP );
		PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );					-- @T
		PUT_LINE( tab & "LA" & tab & LVL & ", " & DST_I );
		PUT_LINE( tab & "LD" & tab & ", 0" );
		PUT_LINE( tab & "LI" & tab & "3" );
		PUT_LINE( tab & "SAR" );
		PUT_LINE( tab & "LA" & tab & LVL & ", " & SRC_D );
		PUT_LINE( tab & "BLKMOV" );								-- T := SRC
		PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );
		PUT_LINE( tab & "SA" & tab & LVL & ", " & SRC_D );					-- la source devient T
		PUT_LINE( AVANT & ':' );
	      end;
	    end if;
```

### CODE_ARRAY_OPERAND : littéral dans son contexte

**Ancre**

```ada
	        PUT_LINE( tab & "LA  " & LVL & ", __INF" & LABEL_STR( INF ) );
	        PUT_LINE( tab & "SA  " & LVL & ", " & ANON & "__u" );
	        PUT_LINE( tab & "LVA " & LVL & ", " & ANON & "_disp" );
	      end;

	    elsif  E.TY = DN_STRING_LITERAL  then
```

**Bloc à remplacer**

```ada
	      CODE_STRING_LITERAL( E, ANON );
	      PUT_LINE( tab & "LCA" & tab & ANON & ".data_ptr" );
```

**Bloc à insérer à la place**

```ada
	      CODE_DOUBLET_LITTERAL( E, ANON, TYPE_CTX => CONTEXT_TYPE );					--| lot 88 : bornes S'FIRST .. (LRM 4.2)
```


## `expander-expressions.adb`

### COMPOSITES : spécification de CODE_COPIE_TABLEAU

**Ancre**

```ada
					  CONTRAINTE_APPLICABLE :BOOLEAN := FALSE );
    procedure CODE_COMPOSITE_OPERATOR	( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE );
    procedure CODE_RECORD_EQUALITY	( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE;
					  A_CELL, B_CELL :STRING := "" );
    procedure CODE_DOUBLET_DYNAMIQUE	( SELECTED : TREE; ANON : STRING );
    procedure CODE_COPIE_RECORD_DYNAMIQUE	( SRC_EXP : TREE; REC_TYPE : TREE );
```

**Bloc à remplacer**

```ada
    procedure CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING );
```

**Bloc à insérer à la place**

```ada
    procedure CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING;  RECOUVREMENT :BOOLEAN := FALSE );
```

### CODE_COPIE_TABLEAU : RECOUVREMENT transmis

**Ancre**

```ada
  is			---------------------------
  begin
    COMPOSITES.CODE_COPIE_RECORD_DYNAMIQUE( SRC_EXP, REC_TYPE );
  end	CODE_COPIE_RECORD_DYNAMIQUE;

			------------------
```

**Bloc à remplacer**

```ada
  procedure		CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING )
  is			------------------
  begin
    COMPOSITES.CODE_COPIE_TABLEAU( SRC_EXP, ARR, DST_D, DST_I );
```

**Bloc à insérer à la place**

```ada
  procedure		CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING;  RECOUVREMENT :BOOLEAN := FALSE )
  is			------------------
  begin
    COMPOSITES.CODE_COPIE_TABLEAU( SRC_EXP, ARR, DST_D, DST_I, RECOUVREMENT );
```

### CODE_AGG_EXP : littéral par CODE_DOUBLET_LITTERAL

**Ancre**

```ada
			--| regle n 112 en poussant son @doublet STATIQUE (LCA .data_ptr) ;
			--| l'extraction (La) est chez CODE_COMPOSITE_DATA_ADDRESS, amendee
			--| dans le meme commit.
        declare
          ANON	:constant STRING	:= ANONYMOUS_NAME_AT( AGG_EXP );
        begin
```

**Bloc à remplacer**

```ada
          CODE_STRING_LITERAL( AGG_EXP, ANON );
          PUT_LINE( tab & "LCA" & tab & ANON & ".data_ptr" );					-- @doublet statique du litteral
```

**Bloc à insérer à la place**

```ada
          CODE_DOUBLET_LITTERAL( AGG_EXP, ANON );					-- @doublet statique du litteral (lot 88)
```

### CODE_SLICE : tranche d'un objet dans les bornes du préfixe

**Ancre**

```ada
	CODI.REGIONS_PATH( TYPE_NAME );
	PUT( TYPE_NAME_STR & FIELD );

        end	PUT_PREFIX_TYPE_FIELD;
		---------------------

```

**Bloc à remplacer**

```ada
      begin
        if  PREFIX_ARRAY_TYPE.TY = DN_CONSTRAINED_ARRAY  then
	PREFIX_ARRAY_TYPE := D( SM_BASE_TYPE, PREFIX_ARRAY_TYPE );
        end if;

```

**Bloc à insérer à la place**

```ada
		-----------
        procedure	BORNE_PREFIXE	( FIELD : STRING )					--| lot 88 : FIRST / LAST du prefixe, lu
        is	-----------								--| dans son info (comme ci-dessous)
        begin
	if  DEFN.TY in CLASS_PARAM_NAME  then
	  PUT_LINE( tab & "LVA" & tab & IMAGE( DEFN_LVL ) & ", -" & DEFN_STR & "_ofs" );
	  PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
	  PUT( tab & "LD" & tab & ", " );
	  PUT_PREFIX_TYPE_FIELD( FIELD );
	  NEW_LINE;
	else
	  PUT( tab & "LID " & IMAGE( DEFN_LVL ) & ", " );
	  REGIONS_PATH( DEFN );
	  PUT( DEFN_STR & "__u" & ", " );
	  PUT_PREFIX_TYPE_FIELD( FIELD );
	  NEW_LINE;
	end if;
        end	BORNE_PREFIXE;
		-----------

      begin
        if  PREFIX_ARRAY_TYPE.TY = DN_CONSTRAINED_ARRAY  then
	PREFIX_ARRAY_TYPE := D( SM_BASE_TYPE, PREFIX_ARRAY_TYPE );
        end if;

        if  CODI.CHECKS_ENABLED  then								--| lot 88 (LRM 4.1.2) : tranche NON vide
	declare										--| dans les bornes du prefixe (c41204a)
	  VIDE	:constant STRING	:= LABEL_STR( NEW_LABEL );
	begin
	  CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => TRUE );
	  CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );
	  PUT_LINE( tab & "CLT" );
	  PUT_LINE( tab & "BT" & tab & VIDE );
	  CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => FALSE );
	  BORNE_PREFIXE( ".FST_1" );
	  PUT_LINE( tab & "CLT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	  CODE_DISCRETE_RANGE_BOUND( DISCRETE_RANGE, IS_LAST => TRUE );
	  BORNE_PREFIXE( ".LST_1" );
	  PUT_LINE( tab & "CGT" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	  PUT_LINE( VIDE & ':' );
	end;
        end if;

```

### CODE_STRING_LITERAL (composants contrôlés) et CODE_DOUBLET_LITTERAL

**Ancre**

```ada
    end	CODE_COMPOSITE_DATA_ADDRESS;
	---------------------------



				-------------------
```

**Bloc à remplacer**

```ada
  procedure			CODE_STRING_LITERAL		( STRING_LITERAL :TREE; STR_NAME :STRING )
  is				-------------------

    CST_CHN	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, STRING_LITERAL ) );
    STR_CONST	:STRING		renames	CST_CHN( CST_CHN'FIRST+1 .. CST_CHN'LAST-1 );

  begin
    PUT( "STR " & STR_NAME & ", """ & STR_CONST & '"' );
    if CODI.DEBUG then PUT( tab50 & "; constante string=""" & STR_CONST & """" );	end if;
    NEW_LINE;

  end	CODE_STRING_LITERAL;
	-------------------


```

**Bloc à insérer à la place**

```ada
  procedure			CODE_STRING_LITERAL		( STRING_LITERAL :TREE; STR_NAME :STRING;
						  TYPE_CTX :TREE := TREE_VOID )
  is				-------------------

    CST_CHN	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, STRING_LITERAL ) );
    STR_CONST	:STRING		renames	CST_CHN( CST_CHN'FIRST+1 .. CST_CHN'LAST-1 );

		------------------
    procedure	CONTROLE_COMPOSANTS
    is		------------------
	-- Lot 88 (LRM 4.2) : chaque caractere du litteral doit appartenir au
	-- sous-type composant (c42006a).  Contexte connu, intervalle statique :
	-- decide ici ; position d'un caractere : code ASCII pour CHARACTER,
	-- rang du litteral caractere sinon.
      T		: TREE	:= FULL_TYPE_VIEW( TYPE_CTX );
      COMP	: TREE;
      RNG	: TREE;
      V_LO, V_HI	: INTEGER;
      LO_OK	: BOOLEAN	:= FALSE;
      HI_OK	: BOOLEAN	:= FALSE;
      LITS	: SEQ_TYPE;
      L		: TREE;
      P		: INTEGER;
      I		: INTEGER;

		-----
      procedure	BORNE	( E :TREE;  OK :out BOOLEAN;  V :out INTEGER )
      is		-----
        VAL	: TREE;
      begin
        OK := FALSE;
        V  := 0;
        if  E.TY = DN_ENUMERATION_ID  or else  E.TY = DN_CHARACTER_ID  then
	OK := TRUE;
	V  := DI( SM_POS, E );
	return;
        end if;
        VAL := D( SM_VALUE, E );
        if  VAL /= TREE_VOID  and then  VAL.PT = HI  and then  VAL.NOTY = DN_NUM_VAL  then
	OK := TRUE;
	V  := DI( SM_VALUE, E );
        end if;
      end	BORNE;
	-----

    begin
      if  T = TREE_VOID  or else  ( T.TY /= DN_ARRAY  and then  T.TY /= DN_CONSTRAINED_ARRAY )  then
        return;
      end if;
      COMP := FULL_TYPE_VIEW( D( SM_COMP_TYPE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, T ) ) ) );
      if  COMP = TREE_VOID  or else  COMP.TY /= DN_ENUMERATION
        or else  COMP = FULL_TYPE_VIEW( D( SM_BASE_TYPE, COMP ) )					-- sous-type plein : rien a voir
      then
        return;
      end if;
      RNG := D( SM_RANGE, COMP );
      if  RNG = TREE_VOID  or else  RNG.TY /= DN_RANGE  then
        return;
      end if;
      BORNE( D( AS_EXP1, RNG ), LO_OK, V_LO );
      BORNE( D( AS_EXP2, RNG ), HI_OK, V_HI );
      if  not ( LO_OK  and then  HI_OK )  then
        return;
      end if;
      I := STR_CONST'FIRST;
      while  I <= STR_CONST'LAST  loop
        P := -1;
        LITS := LIST( D( SM_LITERAL_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, COMP ) ) ) );
        if  IS_EMPTY( LITS )  then									-- CHARACTER : code
	P := CHARACTER'POS( STR_CONST( I ) );
        else
	while  not IS_EMPTY( LITS )  loop
	  POP( LITS, L );
	  if  L.TY = DN_CHARACTER_ID
	    and then  PRINT_NAME( D( LX_SYMREP, L ) ) = "'" & STR_CONST( I ) & "'"
	  then
	    P := DI( SM_POS, L );
	    exit;
	  end if;
	end loop;
        end if;
        if  P >= 0  and then  ( P < V_LO  or else  P > V_HI )  then
	PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
	return;
        end if;
        if  STR_CONST( I ) = '"'  then
	I := I + 2;
        else
	I := I + 1;
        end if;
      end loop;
    end	CONTROLE_COMPOSANTS;
	------------------

  begin
    if  TYPE_CTX /= TREE_VOID  and then  CODI.CHECKS_ENABLED  then
      CONTROLE_COMPOSANTS;
    end if;
    PUT( "STR " & STR_NAME & ", """ & STR_CONST & '"' );
    if CODI.DEBUG then PUT( tab50 & "; constante string=""" & STR_CONST & """" );	end if;
    NEW_LINE;

  end	CODE_STRING_LITERAL;
	-------------------


				---------------------
  procedure			CODE_DOUBLET_LITTERAL	( STRING_LITERAL :TREE; STR_NAME :STRING;
						  TYPE_CTX :TREE := TREE_VOID;
						  CONTROLE_NUL :BOOLEAN := FALSE )
  is				---------------------
	-- Lot 88 (LRM 4.2) : un litteral chaine d'un type tableau NON contraint a pour
	-- borne inferieure S'FIRST, S sous-type d'indice ; la borne superieure doit
	-- appartenir a S (sinon CONSTRAINT_ERROR).  La macro STR pose des bornes
	-- 1 .. N figees : si S'FIRST n'est pas statiquement 1, un doublet et une
	-- info neufs sont construits dans la VARzone (c42007a..f).  Sinon, comme
	-- avant : @doublet statique du litteral (LCA nom.data_ptr).  Un contexte
	-- CONTRAINT garde le chemin d'origine (glissement fait par l'appelant).
    CST_CHN	:constant STRING	:= PRINT_NAME( D( LX_SYMREP, STRING_LITERAL ) );
    LEN		: INTEGER;
    T		: TREE		:= TYPE_CTX;
    IDX		: TREE		:= TREE_VOID;
    F_OK, L_OK	: BOOLEAN		:= FALSE;
    F_V, L_V	: INTEGER		:= 0;

		------------
    function	DOUBLES_GUILLEMETS	return INTEGER				--| "" dans le texte : un seul caractere
    is		------------
      N	: INTEGER	:= 0;
      I	: INTEGER	:= CST_CHN'FIRST + 1;
    begin
      while  I < CST_CHN'LAST  loop
        if  CST_CHN( I ) = '"'  then
	N := N + 1;
	I := I + 2;
        else
	I := I + 1;
        end if;
      end loop;
      return  N;
    end	DOUBLES_GUILLEMETS;
	------------

		------------
    procedure	VAL_STATIQUE	( E :TREE;  OK :out BOOLEAN;  V :out INTEGER )
    is		------------
      VAL	: TREE;
    begin
      OK := FALSE;
      V  := 0;
      if  E = TREE_VOID  then
        return;
      elsif  E.TY = DN_ENUMERATION_ID  or else  E.TY = DN_CHARACTER_ID  then
        OK := TRUE;
        V  := DI( SM_POS, E );
        return;
      end if;
      VAL := D( SM_VALUE, E );
      if  VAL /= TREE_VOID  and then  VAL.PT = HI  and then  VAL.NOTY = DN_NUM_VAL  then
        OK := TRUE;
        V  := DI( SM_VALUE, E );
      end if;
    end	VAL_STATIQUE;
	------------

  begin
    LEN := CST_CHN'LENGTH - 2 - DOUBLES_GUILLEMETS;
    if  T = TREE_VOID  then
      T := D( SM_EXP_TYPE, STRING_LITERAL );
    end if;
    if  T /= TREE_VOID  then
      T := FULL_TYPE_VIEW( T );
    end if;
    if  T /= TREE_VOID  and then  T.TY = DN_ARRAY  then
      declare
        IDX_S	: SEQ_TYPE	:= LIST( D( SM_INDEX_S, T ) );
        RNG	: TREE;
      begin
        if  not IS_EMPTY( IDX_S )  then
	POP( IDX_S, IDX );
	RNG := D( SM_RANGE, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX ) ) );
	if  RNG /= TREE_VOID  and then  RNG.TY = DN_RANGE  then
	  VAL_STATIQUE( D( AS_EXP1, RNG ), F_OK, F_V );
	  VAL_STATIQUE( D( AS_EXP2, RNG ), L_OK, L_V );
	end if;
        end if;
      end;
    end if;

    CODE_STRING_LITERAL( STRING_LITERAL, STR_NAME, T );

    if  IDX = TREE_VOID
      or else  ( F_OK  and then  F_V = 1  and then  ( not L_OK  or else  L_V >= LEN ) )
      or else  ( LEN = 0  and then  not CONTROLE_NUL )						-- nul hors objet : 1 .. 0 (S'FIRST - 1
    then											-- deborderait, c52103g)
      PUT_LINE( tab & "LCA" & tab & STR_NAME & ".data_ptr" );					-- @doublet statique du litteral
      return;
    end if;

    declare
      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
      INFO	:constant STRING	:= STR_NAME & "_li";
    begin
      PUT_LINE( "VAR" & tab & STR_NAME & "_ld, Q" );						-- doublet : data_ptr
      PUT_LINE( "VAR" & tab & STR_NAME & "_lu, Q" );						--           info_ptr
      PUT_LINE( "namespace " & INFO );
      PUT_LINE( "  VAR SIZ__, D" );
      PUT_LINE( "  VAR _COMP_SIZ, D" );
      PUT_LINE( "  VAR _FST_1, D" );
      PUT_LINE( "  VAR _LST_1, D" );
      PUT_LINE( "end namespace" );

      PUT_LINE( tab & "LI" & tab & IMAGE( 8 * LEN ) );
      PUT_LINE( tab & "SD" & tab & LVL & ", " & INFO & ".SIZ__" );
      PUT_LINE( tab & "LI" & tab & "8" );
      PUT_LINE( tab & "SD" & tab & LVL & ", " & INFO & "._COMP_SIZ" );
      if  F_OK  then
        PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( F_V ) );
      else
        DECLARATIONS.CODE_BORNE_SOUS_TYPE( IDX, IS_LAST => FALSE );
      end if;
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "SD" & tab & LVL & ", " & INFO & "._FST_1" );
      PUT_LINE( tab & "LI" & tab & INTEGER'IMAGE( LEN - 1 ) );
      PUT_LINE( tab & "ADD" );
      PUT_LINE( tab & "SD" & tab & LVL & ", " & INFO & "._LST_1" );

      if  LEN > 0  and then  CODI.CHECKS_ENABLED  then						-- borne superieure dans S
        if  F_OK  and then  L_OK  then
	if  F_V + LEN - 1 > L_V  then
	  PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
	end if;
        else
	PUT_LINE( tab & "LD" & tab & LVL & ", " & INFO & "._LST_1" );
	DECLARATIONS.CODE_BORNE_SOUS_TYPE( IDX, IS_LAST => TRUE );
	PUT_LINE( tab & "CGT" );
	PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
        end if;
      elsif  CODI.CHECKS_ENABLED  and then  CONTROLE_NUL  then					-- litteral nul : S'FIRST doit avoir un
        declare											-- predecesseur dans la base (c42005a) ;
												-- objet seulement (pas une affectation
												-- a une tranche nulle, c52103g)
	BASE_IDX	: TREE	:= FULL_TYPE_VIEW( D( SM_BASE_TYPE, FULL_TYPE_VIEW( D( SM_TYPE_SPEC, IDX ) ) ) );
	B_OK	: BOOLEAN	:= FALSE;
	B_V	: INTEGER	:= 0;
        begin
	if  D( SM_RANGE, BASE_IDX ) /= TREE_VOID  and then  D( SM_RANGE, BASE_IDX ).TY = DN_RANGE  then
	  VAL_STATIQUE( D( AS_EXP1, D( SM_RANGE, BASE_IDX ) ), B_OK, B_V );
	end if;
	if  F_OK  and then  B_OK  then
	  if  F_V <= B_V  then
	    PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );
	  end if;
	else
	  PUT_LINE( tab & "LD" & tab & LVL & ", " & INFO & "._FST_1" );
	  DECLARATIONS.CODE_BORNE_SOUS_TYPE( BASE_IDX, IS_LAST => FALSE );
	  PUT_LINE( tab & "CEQ" );
	  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	end if;
        end;
      end if;

      PUT_LINE( tab & "LCA" & tab & STR_NAME & ".data" );
      PUT_LINE( tab & "SA" & tab & LVL & ", " & STR_NAME & "_ld" );
      PUT_LINE( tab & "LVA" & tab & LVL & ", " & INFO & ".SIZ__" );
      PUT_LINE( tab & "SA" & tab & LVL & ", " & STR_NAME & "_lu" );
      PUT_LINE( tab & "LVA" & tab & LVL & ", " & STR_NAME & "_ld" );				-- @doublet neuf
    end;
  end	CODE_DOUBLET_LITTERAL;
	---------------------


```


## `expander-instructions.adb`

### Paramètre littéral : contexte du formel

**Ancre**

```ada
	end;

        elsif  ACT_PRM.TY = DN_STRING_LITERAL  then
	declare
	  NOM_ANONYME	:constant STRING	:= "STR_" & NEW_LABEL;
	begin
```

**Bloc à remplacer**

```ada
	  EXPRESSIONS.CODE_STRING_LITERAL( ACT_PRM, NOM_ANONYME );
	  PUT_LINE( tab & "LCA" & tab & NOM_ANONYME & ".data_ptr" );					-- LOAD CONSTANT ADDRESS
```

**Bloc à insérer à la place**

```ada
	  EXPRESSIONS.CODE_DOUBLET_LITTERAL( ACT_PRM, NOM_ANONYME,					--| lot 88 : formel NON contraint -- bornes
				 TYPE_CTX => D( SM_OBJ_TYPE, FRM_PRM_ID ) );			--| S'FIRST .. (LRM 4.2, c42007a)
```

### CODE_RETURN : littéral au sous-type résultat

**Ancre**

```ada
		-- La macro STR pose une constante dont le champ data_ptr ouvre un
		-- doublet complet : LCA nom.data_ptr = @doublet (idiome de
		-- CODE_ARRAY_OPERAND).  La mecanique de copie ci-dessous s'applique.
	      declare
	        STR_NAME	:constant STRING	:= "RET_STR_" & NEW_LABEL;
	      begin
```

**Bloc à remplacer**

```ada
	        EXPRESSIONS.CODE_STRING_LITERAL( EXP, STR_NAME );
	        PUT_LINE( tab & "LCA" & tab & STR_NAME & ".data_ptr" );
```

**Bloc à insérer à la place**

```ada
	        EXPRESSIONS.CODE_DOUBLET_LITTERAL( EXP, STR_NAME, TYPE_CTX => RETURN_SUBTYPE );	--| lot 88 : bornes du type resultat
```

### CODE_ASSIGN : littéral vers objet, contexte de la cible

**Ancre**

```ada
	    PUT( tab & "LD" & tab & IMAGE( DI( CD_LEVEL, DST_TYPE ) ) & ", " );
	    CODI.REGIONS_PATH( D( XD_SOURCE_NAME, DST_TYPE ) );
	    PUT_LINE( CODI.TYPE_INFO_STR( DST_TYPE ) & ".SIZ__" );					-- SIZ (bits)
	    PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	    PUT_LINE( tab & "DIV" );									-- LEN en octets
	    if  SRC_EXP.TY = DN_STRING_LITERAL  then
```

**Bloc à remplacer**

```ada
	      EXPRESSIONS.CODE_STRING_LITERAL( SRC_EXP, IDL.ANONYMOUS_NAME_AT( SRC_EXP ) );
```

**Bloc à insérer à la place**

```ada
	      EXPRESSIONS.CODE_STRING_LITERAL( SRC_EXP, IDL.ANONYMOUS_NAME_AT( SRC_EXP ), DST_TYPE );	--| lot 88
```

### CODE_ASSIGN : littéral vers composant, contexte de la cible

**Ancre**

```ada
			--| donc 'LENGTH - 2.  Source : STR + LCA data_ptr + La (idiome
			--| de la branche destination-objet).
	    declare
	      LIT_LEN	:constant INTEGER	:= PRINT_NAME( D( LX_SYMREP, SRC_EXP ) )'LENGTH - 2;
	    begin
	      PUT_LINE( tab & "LI" & tab & IMAGE( LIT_LEN ) );					-- LEN = longueur du litteral (octets)
```

**Bloc à remplacer**

```ada
	      EXPRESSIONS.CODE_STRING_LITERAL( SRC_EXP, IDL.ANONYMOUS_NAME_AT( SRC_EXP ) );
```

**Bloc à insérer à la place**

```ada
	      EXPRESSIONS.CODE_STRING_LITERAL( SRC_EXP, IDL.ANONYMOUS_NAME_AT( SRC_EXP ), INDEXED_TYPE );	--| lot 88
```

### CODE_ASSIGN : agrégat qui lit sa cible tableau, temporaire

**Ancre**

```ada
	    EXPRESSIONS.CODE_RANGE_CHECK( D( SM_OBJ_TYPE, DEFN ) );					-- sous-type d'acces contraint (3.8)
	  end if;
	  CODI.STORE( DEFN );

	elsif  NAME_TYPE.TY = DN_ARRAY  or  NAME_TYPE.TY = DN_CONSTRAINED_ARRAY  then				-- OBJET ASSIGNE TABLEAU

```

**Bloc à remplacer**

```ada
	  if  SRC_EXP.TY = DN_AGGREGATE  then
```

**Bloc à insérer à la place**

```ada
	  if  SRC_EXP.TY = DN_AGGREGATE  and then  REFERENCE_OBJET( SRC_EXP, DEFN )  then		--| lot 88 (LRM 5.2) : l'agregat lit la
	    declare											--| destination -- construit dans un
	      TMP	:constant STRING	:= "__TAT" & NEW_LABEL;						--| temporaire de la co-pile, puis copie
	      LVL	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );					--| (c52102a/b/c/d)

	      procedure  LONGUEUR  is								-- octets de la destination
	      begin
	        if  DEFN.TY in CLASS_PARAM_NAME  then
		PUT_LINE( tab & "LVA" & tab & IMAGE( DI( CD_LEVEL, DEFN ) )
			  & ", -" & PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "_ofs" );
		PUT_LINE( tab & "LIA" & tab & ", ," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );
		PUT_LINE( tab & "LD" & tab & ", 0" );
	        else
		PUT( tab & "LID" & tab & IMAGE( DI( CD_LEVEL, DEFN ) ) & ", " );
		CODI.REGIONS_PATH( DEFN );
		PUT_LINE( PRINT_NAME( D( LX_SYMREP, DEFN ) ) & "__u, 0" );
	        end if;
	        PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	        PUT_LINE( tab & "DIV" );
	      end  LONGUEUR;

	    begin
	      PUT_LINE( "VAR " & TMP & ", Q" );
	      LONGUEUR;
	      PUT_LINE( tab & "CO_VAR" );
	      PUT_LINE( tab & "SA" & tab & LVL & ", " & TMP );
	      PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );
	      EXPRESSIONS.CODE_AGGREGATE( SRC_EXP, NAME_TYPE );
	      if  DEFN.TY in CLASS_PARAM_NAME  then
	        CODI.LOAD_MEM( DEFN );
	        PUT_LINE( tab & "LA" );
	      else
	        CODE_OBJECT( DEFN );
	      end if;
	      LONGUEUR;
	      PUT_LINE( tab & "LA" & tab & LVL & ", " & TMP );
	      PUT_LINE( tab & "BLKMOV" );
	    end;

	  elsif  SRC_EXP.TY = DN_AGGREGATE  then
```

### CODE_ASSIGN : littéral vers tableau, contexte de la cible

**Ancre**

```ada
	    end if;

	    PUT_LINE( tab & "LI" & tab & IMAGE( CODI.STORAGE_UNIT ) );
	    PUT_LINE( tab & "DIV" );									-- LEN en octets

	    if  SRC_EXP.TY = DN_STRING_LITERAL  then
```

**Bloc à remplacer**

```ada
	      EXPRESSIONS.CODE_STRING_LITERAL( SRC_EXP, IDL.ANONYMOUS_NAME_AT( SRC_EXP ) );
```

**Bloc à insérer à la place**

```ada
	      EXPRESSIONS.CODE_STRING_LITERAL( SRC_EXP, IDL.ANONYMOUS_NAME_AT( SRC_EXP ), NAME_TYPE );	--| lot 88
```

### CODE_ASSIGN : tranches d'un même objet, RECOUVREMENT

**Ancre**

```ada
	  EXPRESSIONS.CODE_SLICE( DST_NAME, IS_DESTINATION => FALSE );			-- @doublet de la tranche
	  PUT_LINE( tab & "DUP" );
	  PUT_LINE( tab & "LA" & tab & "-1, 0" );
	  PUT_LINE( tab & "SA" & tab & LVL & ", " & DD );
	  PUT_LINE( tab & "LA" & tab & "-1, 8" );
	  PUT_LINE( tab & "SA" & tab & LVL & ", " & DIC );
```

**Bloc à remplacer**

```ada
	  EXPRESSIONS.CODE_COPIE_TABLEAU( SRC_EXP, D( SM_EXP_TYPE, DST_NAME ), DD, DIC );
```

**Bloc à insérer à la place**

```ada
	  EXPRESSIONS.CODE_COPIE_TABLEAU( SRC_EXP, D( SM_EXP_TYPE, DST_NAME ), DD, DIC,
			RECOUVREMENT => D( AS_NAME, DST_NAME ).TY = DN_USED_OBJECT_ID			--| lot 88 : tranches d'un meme objet
					and then  REFERENCE_OBJET( SRC_EXP,
						D( SM_DEFN, D( AS_NAME, DST_NAME ) ) ) );
```


## `expander.adb`

### EXPRESSIONS : spécifications de CODE_STRING_LITERAL et CODE_DOUBLET_LITTERAL

**Ancre**

```ada
	package			EXPRESSIONS
				-----------
  is

    procedure CODE_EXP			( EXP		:TREE );
    procedure CODE_INDEXED			( INDEXED		:TREE );
```

**Bloc à remplacer**

```ada
    procedure CODE_STRING_LITERAL		( STRING_LITERAL	:TREE; STR_NAME :STRING );
```

**Bloc à insérer à la place**

```ada
    procedure CODE_STRING_LITERAL		( STRING_LITERAL	:TREE; STR_NAME :STRING;
					  TYPE_CTX :TREE := TREE_VOID );			--| lot 88 : composants controles (LRM 4.2)
    procedure CODE_DOUBLET_LITTERAL	( STRING_LITERAL	:TREE; STR_NAME :STRING;		--| lot 88 : STR, puis @doublet empile, aux
					  TYPE_CTX :TREE := TREE_VOID;				--| bornes du sous-type d'indice (LRM 4.2) ;
					  CONTROLE_NUL :BOOLEAN := FALSE );			--| litteral nul : S'FIRST /= BASE'FIRST
```

### EXPRESSIONS : spécification de CODE_COPIE_TABLEAU

**Ancre**

```ada
    procedure CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE );					--| pile : @descripteur ; valeur -> donnees du composant
    procedure ELABORER_DISCRIMINANTS		( C :TREE );						--| 3.7.2 : evaluation unique + compatibilite, a l'elaboration
    procedure CODE_VALEUR_DISCRIMINANT		( C, ACCES, DISCR_ID, EXP :TREE );				--| valeur elaboree (ou expression statique)
    procedure CODE_RECORD_CONSTRAINT_CHECK	( TYPE_SPEC :TREE;  DONNEES :BOOLEAN := FALSE );		--| lot 86 : @doublet (ou @donnees) en sommet, y reste ;
															--| discriminants = ceux de la contrainte
    procedure CODE_AFFECTATION_EN_TETE		( DST_ALL, SRC_EXP :TREE );					--| Q1b : X.all := V, X acces a tableau non contraint
```

**Bloc à remplacer**

```ada
    procedure CODE_COPIE_TABLEAU		( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING );			--| LRM 5.2.1 : controle des longueurs, glissement, copie
```

**Bloc à insérer à la place**

```ada
    procedure CODE_COPIE_TABLEAU		( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING;  RECOUVREMENT :BOOLEAN := FALSE );			--| LRM 5.2.1 : controle des longueurs, glissement, copie
```

