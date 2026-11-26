# Lot 29 — concaténation hors ligne (taille de TLALOC) ; patrons de sous-types énumérés

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).

Quatre fichiers : `bin/_standrd.adb`, `bin/text_io.adb` (**régénérer `bin/ADA__LIB`** : STANDARD et TEXT_IO
changent), `src/expander/expander-declarations-types_decls.adb`, `src/expander/expander-expressions.adb`. Le patch
`lot29.patch` s'applique sur l'état du lot 28 (`patch -p1`). Note : `conception_taille_concatenation.md`.

**1. Concaténation hors ligne (taille de TLALOC).** Pour tout `&` dont les composants font un octet,
`CONCATENATION_OPERATOR` évalue les opérandes dans l'ordre source puis appelle `STANDARD.CONCAT_STRING (L, R)`,
nouvelle fonction placée en fin de `_standrd.adb` (les étiquettes des primitives précédentes ne bougent pas ; la
sienne est `CONCAT_STRING_L69`, écrite en dur comme les autres, avec le même avertissement). Elle est écrite sans
`&` et rend le même résultat que le développement en ligne (bornes `1 .. L'LENGTH + R'LENGTH`). Les autres types
gardent le développement en ligne. Les cellules de cadre déclarées sont les mêmes qu'avant.
Effet : T2 passe de **16,1 Mo à 8,3 Mo** ; **fasmg assemble de nouveau TLALOC** (19 passes, 124 s, 8,36 Mo).

**2. Défaut révélé : sous-type énuméré comme actuel générique.** Le changement de disposition de la pile a fait
planter ce3905c, puis échouer ce3906d. Ces tests ne passaient que par chance :
- le patron d'un **sous-type** énuméré (`SUBTYPE P_COLOR IS COLOR RANGE …`) avait `FST`, `LST` sur un octet et pas de
  doublet d'images. Or le code générique lit `FST`, `LST` en mots de 4 octets à +4 / +8 (`STANDARD._ENUM_USE_INFO`),
  et `ENUMERATION_IO` les images à +16 / +24, sur l'info de l'actuel. Il lisait donc des octets voisins et de la
  mémoire au-delà du patron. Correction : le patron de sous-type prend la disposition de `_ENUM_USE_INFO` et du bloc
  d'un type énuméré (`FST`, `LST` en D, doublet des images du type de base copié à +16 / +24, `PARENT__u` à +32) ;
  les lectures symboliques restent justes (poids faible en tête) ;
- `ENUMERATION_IO.GET` (fichier et chaîne) lève maintenant `DATA_ERROR` pour une image hors du sous-type `ENUM`
  (LRM 14.3.9), au lieu de `CONSTRAINT_ERROR` ;
- `ENUMERATION_IO.PUT` (fichier et chaîne) contrôle `ITEM` contre `ENUM` (`CONSTRAINT_ERROR`, LRM 6.4.1). Le contrôle
  devrait être fait à l'appel de l'instance : l'appel d'un sous-programme d'instance ne contrôle pas aujourd'hui un
  paramètre `in` de sous-type formel. Ce contrôle dans le corps en tient lieu, en attendant la session des génériques.

Résultats : T1m 763 → 763 (0 perdu ; ce3905c et ce3906d passent désormais pour de bonnes raisons). T2 766 → 766 (0 perdu).
Témoins tous verts, nouveau témoin `concat1.ada` (concaténations, `ENUMERATION_IO` d'un sous-type). Point fixe T2 = T3.

Défaut préexistant trouvé en écrivant le témoin (non corrigé, noté dans la passation) : un objet tableau contraint
**initialisé** par un littéral prend les bornes du littéral (`S5 : STRING (3 .. 7) := "ABCDE"` donne `S5 (3) = 'C'`,
`S5 (4 .. 5) = "DE"`) ; T1m (lot 28) fait de même.

## `_standrd.adb`

### Fin du corps : nouvelle fonction CONCAT_STRING (après INTEGER_POW)

**Ancre**

```ada
    return  R;

  end	INTEGER_POW;
	-----------


```

**Bloc à insérer après l'ancre**

```ada
			-------------
  function		CONCAT_STRING	( L, R :STRING )	return STRING
  is			-------------
  -- Concatenation HORS LIGNE (taille de TLALOC, 26 novembre 2026).  Le code
  -- genere appelle cette fonction pour tout "&" dont les composants font un
  -- octet (CONCATENATION_OPERATOR) : convention fonction-tableau, descripteur
  -- resultat, puis R, puis L.  Meme resultat que le developpement en ligne :
  -- bornes 1 .. L'LENGTH + R'LENGTH, octets de L puis de R.  Ecrite SANS "&"
  -- (elle s'appellerait elle-meme).  Placee en FIN de corps : les etiquettes
  -- des primitives precedentes (WIDTH_L3 ... INTEGER_POW_L63) ne bougent pas.
    RES		: STRING( 1 .. L'LENGTH + R'LENGTH );
  begin
    RES( 1 .. L'LENGTH ) := L;
    RES( L'LENGTH + 1 .. RES'LAST ) := R;
    return  RES;
  end	CONCAT_STRING;
	-------------


```


## `text_io.adb`

### ENUMERATION_IO.PUT (fichier) : contrôle de ITEM contre le sous-type ENUM

**Ancre**

```ada
        ASM_OP_2'( OPCODE => Sa,  LVL => 2, OFS => -8 );							-- stocker dans result_ofs

      end GET_ENUM_IMAGES;
	---------------

    begin
```

**Bloc à insérer après l'ancre**

```ada
      if  ENUM'POS( ITEM ) < ENUM'POS( ENUM'FIRST )  or else  ENUM'POS( ITEM ) > ENUM'POS( ENUM'LAST )  then
        raise CONSTRAINT_ERROR;								-- LRM 6.4.1 : ITEM hors du sous-type ENUM (lot 29 ;
      end if;										-- controle que l'appel d'une instance omet)
```

### ENUMERATION_IO.GET (fichier) : valeur hors du sous-type ENUM → DATA_ERROR

**Ancre**

```ada
	      OK := FALSE;
	    end if;
	  end if;
	end loop;

	if  OK  then
```

**Bloc à insérer après l'ancre**

```ada
	  if  REP < ENUM'POS( ENUM'FIRST )  or else  REP > ENUM'POS( ENUM'LAST )  then
	    raise DATA_ERROR;									-- LRM 14.3.9(8) : hors du sous-type ENUM (lot 29)
	  end if;
```

### ENUMERATION_IO.GET (chaîne) : valeur hors du sous-type ENUM → DATA_ERROR

**Ancre**

```ada
	end if;

	P := P + 2 + LEN;
        end loop;

        if  MATCH_FOUND  then
```

**Bloc à insérer après l'ancre**

```ada
	if  MATCH_REP < ENUM'POS( ENUM'FIRST )  or else  MATCH_REP > ENUM'POS( ENUM'LAST )  then
	  raise DATA_ERROR;									-- LRM 14.3.9(12) : hors du sous-type ENUM (lot 29)
	end if;
```

### ENUMERATION_IO.PUT (chaîne) : contrôle de ITEM contre le sous-type ENUM

**Ancre**

```ada
        ASM_OP_2'( OPCODE => Sa,   LVL => 2, OFS => -8 );		-- stocker dans result_ofs

      end GET_ENUM_IMAGES;
	---------------

    begin
```

**Bloc à insérer après l'ancre**

```ada
      if  ENUM'POS( ITEM ) < ENUM'POS( ENUM'FIRST )  or else  ENUM'POS( ITEM ) > ENUM'POS( ENUM'LAST )  then
        raise CONSTRAINT_ERROR;								-- LRM 6.4.1 : ITEM hors du sous-type ENUM (lot 29)
      end if;
```


## `expander-declarations-types_decls.adb`

### CODE_ENUMERATION_DECL : patron _T d'une énumération dérivée contrainte (disposition de _ENUM_USE_INFO)

**Ancre**

```ada
        PUT_LINE( TYPE_STR & " = '" & TYPE_STR & "'" );					-- _T : patron de sous-type
        PUT_LINE( "namespace " & TYPE_STR );						-- (meme forme qu'ENUMERATION_SUBTYPE)
        PUT_LINE( "VAR use__info, Q" );
        PUT_LINE( "VAR SIZ__, D" );
        PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );
```

**Bloc à remplacer**

```ada
        PUT_LINE( "VAR FST, " & SIZE_CHAR );
        PUT_LINE( "VAR LST, " & SIZE_CHAR );
        PUT_LINE( tab & "LI" & tab & IMAGE( DI( CD_IMPL_SIZE, BASE ) ) );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );
        EXPRESSIONS.CODE_EXP( D( AS_EXP1, RNG ) );
        PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", FST" );
        EXPRESSIONS.CODE_EXP( D( AS_EXP2, RNG ) );
        PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", LST" );
        PUT_LINE( "VAR PARENT__u, Q" );
        PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & BASE_STR & ".use__info" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", PARENT__u" );
```

**Bloc à insérer à la place**

```ada
        PUT_LINE( "VAR FST, D" );								--| lot 29 : disposition
        PUT_LINE( "VAR LST, D" );								--| d'ENUMERATION_SUBTYPE
        PUT_LINE( tab & "LI" & tab & IMAGE( DI( CD_IMPL_SIZE, BASE ) ) );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );
        EXPRESSIONS.CODE_EXP( D( AS_EXP1, RNG ) );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", FST" );
        EXPRESSIONS.CODE_EXP( D( AS_EXP2, RNG ) );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", LST" );
        PUT_LINE( "VAR IMAGES__d, Q" );
        PUT_LINE( "VAR IMAGES__i, Q" );
        PUT_LINE( "VAR PARENT__u, Q" );
        PUT_LINE( tab & "LA" & tab & LVL_STR & ", " & BASE_STR & ".use__info" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", PARENT__u" );
        PUT_LINE( tab & "LA" & tab & LVL_STR & ", PARENT__u" );
        PUT_LINE( tab & "LA  ,  16" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", IMAGES__d" );
        PUT_LINE( tab & "LA" & tab & LVL_STR & ", PARENT__u" );
        PUT_LINE( tab & "LA  ,  24" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", IMAGES__i" );
```

### CODE_SUBTYPE_DECL / ENUMERATION_SUBTYPE : même disposition (FST, LST en D, images @16/@24, PARENT__u @32)

**Ancre**

```ada

        PUT_LINE( "VAR use__info, Q" );
        PUT_LINE( "VAR SIZ__, D" );									-- VAR taille de patron
        PUT_LINE( tab & "LVA" & tab & LVL_STR & ", SIZ__" );						-- Adresse debut patron
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", use__info" );

```

**Bloc à remplacer**

```ada
        PUT_LINE( "VAR FST, " & SIZE_CHAR );
        PUT_LINE( "VAR LST, " & SIZE_CHAR );
        PUT_LINE( tab & "LI" & tab & IMAGE( DI( CD_IMPL_SIZE, TYPE_SPEC ) ) );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- Taille patron

        EXPRESSIONS.CODE_EXP( EXP_FST );
        PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", FST" );

        EXPRESSIONS.CODE_EXP( EXP_LST );
        PUT_LINE( tab & 'S' & SIZE_CHAR & tab & LVL_STR & ", LST" );

        PUT_LINE( "VAR PARENT__u, Q" );
        PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, BASE_TYPE ) ) & tab & ", " );
        REGIONS_PATH( D( XD_SOURCE_NAME, BASE_TYPE ) );
        PUT_LINE(  BASETYPE_STR & ".use__info"	);
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", PARENT__u" );
```

**Bloc à insérer à la place**

```ada
			--| Lot 29 : disposition de STANDARD._ENUM_USE_INFO et du bloc d'un type
			--| enumere (END_BLOC_DEF) -- SIZ@0, FST@4, LST@8 (D), doublet des
			--| IMAGES du type de base @16 / @24, puis PARENT__u @32.  Le code
			--| generique lit FST / LST en D a +4 / +8 (GENERIC_FIRST_LAST) et
			--| ENUMERATION_IO les images a +16 sur l'info de l'ACTUEL : avec un
			--| SOUS-TYPE actuel il lisait des octets voisins (FST, LST d'un octet)
			--| et de la memoire au-dela du patron.  Les lectures symboliques
			--| (L<taille> _S.FST) restent justes : poids faible en tete.
        PUT_LINE( "VAR FST, D" );
        PUT_LINE( "VAR LST, D" );
        PUT_LINE( tab & "LI" & tab & IMAGE( DI( CD_IMPL_SIZE, TYPE_SPEC ) ) );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", SIZ__" );							-- Taille patron

        EXPRESSIONS.CODE_EXP( EXP_FST );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", FST" );

        EXPRESSIONS.CODE_EXP( EXP_LST );
        PUT_LINE( tab & "SD" & tab & LVL_STR & ", LST" );

        PUT_LINE( "VAR IMAGES__d, Q" );								-- @16 : doublet des images
        PUT_LINE( "VAR IMAGES__i, Q" );								-- @24   du type de base
        PUT_LINE( "VAR PARENT__u, Q" );								-- @32
        PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, BASE_TYPE ) ) & tab & ", " );
        REGIONS_PATH( D( XD_SOURCE_NAME, BASE_TYPE ) );
        PUT_LINE(  BASETYPE_STR & ".use__info"	);
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", PARENT__u" );
        PUT_LINE( tab & "LA" & tab & LVL_STR & ", PARENT__u" );
        PUT_LINE( tab & "LA  ,  16" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", IMAGES__d" );
        PUT_LINE( tab & "LA" & tab & LVL_STR & ", PARENT__u" );
        PUT_LINE( tab & "LA  ,  24" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", IMAGES__i" );
```


## `expander-expressions.adb`

### CONCATENATION_OPERATOR : appel de STANDARD.CONCAT_STRING pour les composants d'un octet

**Ancre**

```ada
	  ANON_R		:constant STRING	:= ANONYMOUS_NAME_AT( FUNCTION_CALL ) & "_" & CONCAT_UID & "_R";

	  TYPE_STR	:constant STRING	:= TYPE_INFO_STR( RES_TYPE );

	begin
	  if  CODI.DEBUG  then PUT_LINE( "; CODE & concat " & TYPE_STR ); end if;
```

**Bloc à insérer après l'ancre**

```ada

	  if  COMP_BITS = CODI.STORAGE_UNIT  then
			--| Composants d'un octet (STRING surtout) : appel HORS LIGNE de
			--| STANDARD.CONCAT_STRING (_standrd.adb), meme resultat que le
			--| developpement en ligne ci-dessous.  Environ 74 lignes de LLIR
			--| par "&" en moins : 9 365 concatenations dans TLALOC (26 novembre).
			--| Operandes evalues dans l'ordre source (gauche puis droit),
			--| empiles selon la convention fonction-tableau : descripteur
			--| resultat, puis R, puis L.
			--| Memes cellules de cadre que le developpement en ligne (meme
			--| disposition du cadre : ce3905c revele sinon un defaut latent des
			--| generiques, sensible aux deplacements dans le cadre -- voir la
			--| passation) ; _data recoit ici l'@doublet de l'operande.
	    PUT_LINE( "VAR" & tab & ANON_G & "_data, Q" );					-- @doublet gauche
	    PUT_LINE( "VAR" & tab & ANON_G & "_info, Q" );
	    PUT_LINE( "VAR" & tab & ANON_D & "_data, Q" );					-- @doublet droit
	    PUT_LINE( "VAR" & tab & ANON_D & "_info, Q" );
	    PUT_LINE( "VAR" & tab & ANON_G & "_len,  Q" );
	    PUT_LINE( "VAR" & tab & ANON_D & "_len,  Q" );
	    PUT_LINE( "VAR" & tab & ANON_R & "_disp, Q" );
	    PUT_LINE( "VAR" & tab & ANON_R & "__u,   Q" );
	    PUT_LINE( "namespace " & ANON_R & "_info" );
	    PUT_LINE( "  VAR SIZ__, D" );
	    PUT_LINE( "  VAR _COMP_SIZ, D" );
	    PUT_LINE( "  VAR _FST_1, D" );
	    PUT_LINE( "  VAR _LST_1, D" );
	    PUT_LINE( "end namespace" );
	    CODE_ARRAY_OPERAND( PRM_1, ANON_G, RES_TYPE );
	    PUT_LINE( tab & "SA  " & LVL & ", " & ANON_G & "_data" );
	    CODE_ARRAY_OPERAND( PRM_2, ANON_D, RES_TYPE );
	    PUT_LINE( tab & "SA  " & LVL & ", " & ANON_D & "_data" );
	    PUT_LINE( tab & "LVA " & LVL & ", " & ANON_R & "_info.SIZ__" );
	    PUT_LINE( tab & "SA  " & LVL & ", " & ANON_R & "__u" );
	    PUT_LINE( tab & "LVA " & LVL & ", " & ANON_R & "_disp" );			-- descripteur resultat
	    PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_data" );			-- R
	    PUT_LINE( tab & "LA  " & LVL & ", " & ANON_G & "_data" );			-- L
	    PUT_LINE( tab & "CALL" & tab & "STANDARD. ,CONCAT_STRING_L69" );		-- ATTENTION a ceci : changer synchro avec STANDARD
	  else
```

### CONCATENATION_OPERATOR : fin du développement en ligne (autres composants)

**Ancre**

```ada
	  PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_len"  );  -- LEN
	  PUT_LINE( tab & "LA  " & LVL & ", " & ANON_D & "_data" );  -- @SRC
	  PUT_LINE( tab & "BLKMOV" );

	  -- ---- Laisser @doublet_r sur la pile ----
	  PUT_LINE( tab & "LVA " & LVL & ", " & ANON_R & "_disp" );
```

**Bloc à insérer après l'ancre**

```ada
	  end if;
```

