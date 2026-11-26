# Lot 23 — conversion vers un sous-type tableau contraint (LRM 4.6, règle 2)

Relatif au lot 22 (`lot23.patch` s'applique après `lot22.patch`). Note : `claude/conception_conversion_tableaux.md` (doublet à la conversion, validé le 25 novembre).

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source. Un seul fichier change.

**Objet.** Pour une cible contrainte `T`, `CODE_CONVERSION` rendait l'`@doublet` de l'opérande tel quel (chantier C1). Le résultat gardait donc les **bornes de l'opérande**, ce qui est faux dès qu'elles diffèrent de celles de `T` à longueur égale ; et aucun contrôle n'était fait. `CIBLE_CONTRAINTE` (dans `CONTROLE_CONVERSION_TABLEAU`) applique maintenant le LRM 83, § 4.6 :
1. **composants** : même contrôle qu'au lot 22 ;
2. **appariement** : « *for each component of the operand there is a matching component of the target subtype, and vice versa* ». Les longueurs doivent être égales dimension par dimension, sauf si l'opérande et la cible sont **tous deux** sans composant (appariement vide, LRM 83 § 4.5.2). Longueurs de l'opérande lues dans son info (`@info = [@doublet + 8]`, offsets numériques de `OFS_BORNE`, disposition `USEINFO_OFFSETS`) ; longueurs de la cible lues dans `_T._FST_k` / `_T._LST_k` ;
3. **glissement** : nouveau doublet `{ données de l'opérande, _T.use__info }` dans deux cellules de cadre adjacentes (motif de `WRAP_COMPOSITE_ACTUAL_DOUBLET`). Tout consommateur voit les bornes de `T` : passage de paramètre (`in` comme `in out`, par référence aux données de l'opérande), affectation, retour…

Formes d'opérande : objet et appel de fonction, qui laissent un `@doublet`. Une autre forme garderait l'identité antérieure. Recensement sur **tout** le corpus avec un compilateur instrumenté : 14 unités produisent le nouveau doublet, **aucune** conversion ne retombe sur l'identité.


## `src/expander/expander-expressions.adb`

### `CONTROLE_CONVERSION_TABLEAU` : commentaire d'en-tête

**Ancre**

```ada
	-----------------------------


					---------------------------
  procedure		CONTROLE_CONVERSION_TABLEAU	( SRC_EXP, SRC_TYPE, TARGET_TYPE :TREE )
  is			---------------------------
```

**Bloc à remplacer**

```ada
	--| Conversion vers un type tableau NON contraint (LRM 4.6 ; AI83-00313), lot 22.
```

**Bloc à insérer à la place**

```ada
	--| Conversion vers un type tableau (LRM 4.6 ; AI83-00313) : cible NON contrainte (lot 22),
	--| cible CONTRAINTE (lot 23, plus bas : longueurs et nouveau doublet).
```

### `CONTROLE_CONVERSION_TABLEAU` : nouvelles `OFS_BORNE` et `CIBLE_CONTRAINTE` (après `CONTROLE_COMPOSANTS`), aiguillage en tête du corps

**Ancre**

```ada
      end if;

      TROU( "CODE_CONVERSION vers tableau : contrainte des composants non comparable", CT );
    end	CONTROLE_COMPOSANTS;
	-------------------

```

**Bloc à remplacer**

```ada
  begin
    if  SRC_EXP.TY /= DN_USED_OBJECT_ID  and then  SRC_EXP.TY /= DN_FUNCTION_CALL  then
      TROU( "CODE_CONVERSION vers tableau non contraint : forme d'operande", SRC_EXP );		--| @doublet non garanti
    end if;
    if  SRC_BASE.TY = DN_CONSTRAINED_ARRAY  then
      SRC_BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, SRC_BASE ) );
    end if;

```

**Bloc à insérer à la place**

```ada
			----------
    function		OFS_BORNE	( N, K :INTEGER;  IS_LAST :BOOLEAN )	return INTEGER
    is			----------
	--| Offset de FST_k (LST_k : + 4) dans un bloc info a N dimensions (USEINFO_OFFSETS) :
	--| SIZ, COMP_SIZ, FST_N, LST_N, puis SIZ_k, FST_k, LST_k pour k = N-1 .. 1.
      OFS	: INTEGER;
    begin
      if  K = N  then  OFS := 8;  else  OFS := 20 + 12 * ( N - 1 - K );  end if;
      if  IS_LAST  then  OFS := OFS + 4;  end if;
      return  OFS;
    end	OFS_BORNE;
	----------

			----------------
    procedure		CIBLE_CONTRAINTE
    is			----------------
	--| Lot 23 (LRM 4.6) : cible CONTRAINTE T.  Controles : composants (comme ci-dessus), puis
	--| « for each component of the operand there is a matching component of the target subtype,
	--| and vice versa » : longueurs egales dimension par dimension, sauf si l'operande et la cible
	--| sont tous deux sans composant.  Resultat : NOUVEAU doublet { donnees de l'operande,
	--| info de T } dans deux cellules de cadre -- les bornes du resultat sont celles de T
	--| (glissement), pour tout consommateur (meme motif que WRAP_COMPOSITE_ACTUAL_DOUBLET).
      CVD	:constant STRING	:= "CVD_" & NEW_LABEL;
      SAUT	:constant STRING	:= NEW_LABEL;
      NDIM	: INTEGER		:= 0;
      TGT_NIV	:constant STRING	:= IMAGE( DI( CD_LEVEL, TGT ) );

			-------
      procedure		LG_OPER	( K :INTEGER )					--| longueur de la dimension K de l'operande
      is			-------
      begin
        PUT_LINE( tab & "LA  " & LVL_STR & ", " & CVI );
        PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( OFS_BORNE( NDIM, K, IS_LAST => TRUE ) ) );
        PUT_LINE( tab & "LA  " & LVL_STR & ", " & CVI );
        PUT_LINE( tab & "LD" & tab & "," & INTEGER'IMAGE( OFS_BORNE( NDIM, K, IS_LAST => FALSE ) ) );
        PUT_LINE( tab & "SUB" );  PUT_LINE( tab & "INC" );  PUT_LINE( tab & "CLAMP0" );
      end	LG_OPER;
	-------

			-------
      procedure		LG_CIBLE	( K :INTEGER )					--| longueur de la dimension K de T (_T._FST_k)
      is			-------
		-----
        procedure	BORNE	( NOM :STRING )
        is		-----
        begin
	PUT( tab & "LD  " & TGT_NIV & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, TGT ) );
	PUT_LINE( TYPE_INFO_STR( TGT ) & "." & NOM & IMAGE( K ) );
        end	BORNE;
	-----
      begin
        BORNE( "_LST_" );  BORNE( "_FST_" );
        PUT_LINE( tab & "SUB" );  PUT_LINE( tab & "INC" );  PUT_LINE( tab & "CLAMP0" );
      end	LG_CIBLE;
	-------

    begin
      if  SRC_EXP.TY /= DN_USED_OBJECT_ID  and then  SRC_EXP.TY /= DN_FUNCTION_CALL  then
        return;										--| forme non recensee : identite (comportement
      end if;										--| anterieur, sans controle ni glissement)

      CONTROLE_COMPOSANTS( D( SM_COMP_TYPE, SRC_BASE ), D( SM_COMP_TYPE, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TGT ) ) ) );

      IDX_S := LIST( D( SM_INDEX_S, FULL_TYPE_VIEW( D( SM_BASE_TYPE, TGT ) ) ) );
      while  not IS_EMPTY( IDX_S )  loop
        POP( IDX_S, IDX );
        NDIM := NDIM + 1;
      end loop;

      PUT_LINE( "VAR" & tab & CVI & ", Q" );
      PUT_LINE( tab & "DUP" );
      PUT_LINE( tab & "LA" & tab & "," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );			-- @info = [@doublet + 8]
      PUT_LINE( tab & "SA  " & LVL_STR & ", " & CVI );

      for  K in 1 .. NDIM  loop								-- operande sans composant ?
        LG_OPER( K );
        if  K > 1  then  PUT_LINE( tab & "MUL" );  end if;
      end loop;
      PUT_LINE( tab & "LI" & tab & "0" );  PUT_LINE( tab & "CEQ" );
      for  K in 1 .. NDIM  loop								-- cible sans composant ?
        LG_CIBLE( K );
        if  K > 1  then  PUT_LINE( tab & "MUL" );  end if;
      end loop;
      PUT_LINE( tab & "LI" & tab & "0" );  PUT_LINE( tab & "CEQ" );
      PUT_LINE( tab & "ET" );
      PUT_LINE( tab & "BT" & tab & SAUT );							-- les deux : appariement vide
      for  K in 1 .. NDIM  loop								-- longueurs egales
        LG_OPER( K );  LG_CIBLE( K );
        PUT_LINE( tab & "CNE" );
        PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
      end loop;
      PUT_LINE( SAUT & ":" );

      PUT_LINE( "VAR" & tab & CVD & "_disp, Q" );						-- nouveau doublet, 2 qwords adjacents
      PUT_LINE( "VAR" & tab & CVD & "__u, Q" );
      PUT_LINE( tab & "LA" & tab & ", 0" );							-- @donnees de l'operande
      PUT_LINE( tab & "SA  " & LVL_STR & ", " & CVD & "_disp" );
      PUT( tab & "LA  " & TGT_NIV & ", " );
      REGIONS_PATH( D( XD_SOURCE_NAME, TGT ) );
      PUT_LINE( TYPE_INFO_STR( TGT ) & ".use__info" );						-- info de T
      PUT_LINE( tab & "SA  " & LVL_STR & ", " & CVD & "__u" );
      PUT_LINE( tab & "LVA " & LVL_STR & ", " & CVD & "_disp" );
    end	CIBLE_CONTRAINTE;
	----------------

  begin
    if  SRC_BASE.TY = DN_CONSTRAINED_ARRAY  then
      SRC_BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, SRC_BASE ) );
    end if;

    if  TGT.TY = DN_CONSTRAINED_ARRAY  then
      CIBLE_CONTRAINTE;
      return;
    end if;

    if  SRC_EXP.TY /= DN_USED_OBJECT_ID  and then  SRC_EXP.TY /= DN_FUNCTION_CALL  then
      TROU( "CODE_CONVERSION vers tableau non contraint : forme d'operande", SRC_EXP );		--| @doublet non garanti
    end if;

```

### `CODE_CONVERSION`, branche `DN_CONSTRAINED_ARRAY` (l'identité du chantier C1 est remplacée)

**Ancre**

```ada
			--| conversion entre type DERIVE et parent, LRM 4.6 -- MEME
			--| representation, identite sur l'@doublet deja empile par
			--| CODE_EXP.  CODE_RANGE_CHECK aval : no-op (garde scalaire).
	null;											--| INTENTIONNEL (cf. ci-dessus)

        when DN_CONSTRAINED_ARRAY =>
```

**Bloc à remplacer**

```ada
			--| INTENTIONNEL (chantier C1, recensement 28/07 -- 1 traversee,
			--| idl.adb) : derivation, identite sur l'@doublet.  DETTE au
			--| carnet (ETAT_PILIERS) : glissement de bornes + verification
			--| d'index LRM 4.6(11) NON EMIS -- non exerce par le corpus
			--| (conversion entre sous-types de MEME profil d'index).
	null;											--| INTENTIONNEL (cf. ci-dessus)
```

**Bloc à insérer à la place**

```ada
			--| Lot 23 : cible CONTRAINTE (LRM 4.6) -- controles des composants et des
			--| longueurs, puis nouveau doublet { donnees, info de la cible } (glissement).
			--| Remplace l'identite du chantier C1 (bornes de l'operande gardees : faux
			--| des que les bornes different a longueur egale).
	CONTROLE_CONVERSION_TABLEAU( SRC_EXP, SRC_TYPE, TARGET_TYPE );
```


## Témoin

`convc1.ada` (à ajouter dans `tests_TLALOC/` et à `tous_temoins.sh`). Il couvre :
- glissement vers un sous-type statique, un sous-type dynamique et un type contraint à base anonyme ;
- longueurs différentes en 1 et en 2 dimensions ;
- cible nulle avec opérande non nul, et inversement ;
- opérande et cible tous deux nuls, admis même avec des longueurs différentes dans l'autre dimension ;
- composants ;
- opérande de forme appel de fonction ;
- affectation ;
- actuel `in out` : `INC (A10 (X))` modifie `X` et voit les bornes de `A10`.

Avant le lot : glissement absent, contrôles absents, et une exception non rattrapée. Après : PASSED avec T1m et avec T2.

```ada
WITH REPORT; USE REPORT;
PROCEDURE CONVC1 IS
     TYPE ARR IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     SUBTYPE A10 IS ARR (10 .. 12);
     SUBTYPE AD IS ARR (IDENT_INT (5) .. 7);
     SUBTYPE A0 IS ARR (5 .. 4);
     TYPE CT IS ARRAY (1 .. 3) OF INTEGER;
     TYPE M IS ARRAY (INTEGER RANGE <>, INTEGER RANGE <>) OF INTEGER;
     SUBTYPE M23 IS M (1 .. 2, 4 .. 6);
     SUBTYPE M03 IS M (1 .. 0, 1 .. 3);
     SUBTYPE C1 IS INTEGER RANGE -8 .. 0;
     SUBTYPE C2 IS INTEGER RANGE -8 .. 1;
     SUBTYPE D1 IS INTEGER RANGE -8 .. IDENT_INT (1);
     SUBTYPE D2 IS INTEGER RANGE -8 .. IDENT_INT (1);
     TYPE TC1 IS ARRAY (1 .. 2) OF C1;
     TYPE TC2 IS ARRAY (1 .. 2) OF C2;
     TYPE TD1 IS ARRAY (1 .. 2) OF D1;
     TYPE TD2 IS ARRAY (1 .. 2) OF D2;
     X : ARR (1 .. 3) := (7, 8, 9);
     X4 : ARR (1 .. 4) := (OTHERS => 0);
     X0 : ARR (IDENT_INT (1) .. IDENT_INT (0));
     MX : M (2 .. 3, 1 .. 3) := ((1, 2, 3), (4, 5, 6));
     MY : M (1 .. 2, 1 .. 2) := ((1, 2), (3, 4));
     MN : M (1 .. 0, 1 .. 5);
     XC1 : TC1 := (0, -1);
     XD1 : TD1 := (0, 1);
     Y : A10;
     N : INTEGER := 0;
     PROCEDURE P (V : ARR; F, L : INTEGER) IS
     BEGIN
          IF V'FIRST /= F OR V'LAST /= L THEN FAILED ("BORNES" & INTEGER'IMAGE (V'FIRST)); END IF;
          IF V'LENGTH = 3 AND THEN V (F) /= 7 AND THEN V (F) /= 11 THEN FAILED ("VALEUR" & INTEGER'IMAGE (V (F))); END IF;
          N := N + 1;
     END P;
     PROCEDURE Q (V : CT) IS BEGIN IF V'FIRST /= 1 OR V (3) /= 9 THEN FAILED ("CT"); END IF; N := N + 1; END Q;
     PROCEDURE PM (V : M; F1, F2 : INTEGER) IS
     BEGIN
          IF V'FIRST (1) /= F1 OR V'FIRST (2) /= F2 THEN FAILED ("BORNES M"); END IF;
          IF V'LENGTH (1) > 0 AND THEN V (F1 + 1, F2 + 2) /= 6 THEN FAILED ("VALEUR M"); END IF;
          N := N + 1;
     END PM;
     PROCEDURE PTC2 (V : TC2) IS BEGIN N := N + 1; END PTC2;
     PROCEDURE PTD2 (V : TD2) IS BEGIN IF V (2) /= 1 THEN FAILED ("TD2"); END IF; N := N + 1; END PTD2;
     PROCEDURE INC (V : IN OUT A10) IS
     BEGIN
          IF V'FIRST /= 10 THEN FAILED ("IN OUT BORNES"); END IF;
          V (11) := V (11) + 100;
          N := N + 1;
     END INC;
     FUNCTION F RETURN ARR IS
          R : ARR (IDENT_INT (21) .. IDENT_INT (23)) := (11, 12, 13);
     BEGIN
          RETURN R;
     END F;
     PROCEDURE ERREUR (MSG : STRING) IS BEGIN FAILED ("PAS DE CONSTRAINT_ERROR : " & MSG); END ERREUR;
BEGIN
     TEST ("CONVC1", "CONVERSION VERS UN SOUS-TYPE TABLEAU CONTRAINT (LRM 4.6) : GLISSEMENT ET CONTROLES");
     BEGIN P (A10 (X4), 10, 12); ERREUR ("LONGUEUR"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN P (AD (X4), 5, 7); ERREUR ("LONGUEUR, SOUS-TYPE DYNAMIQUE"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN PM (M23 (MY), 1, 4); ERREUR ("LONGUEUR 2 DIMENSIONS"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN P (A0 (X), 5, 4); ERREUR ("CIBLE NULLE, OPERANDE NON NUL"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN P (A10 (X0), 10, 12); ERREUR ("OPERANDE NUL, CIBLE NON NULLE"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN PTC2 (TC2 (XC1)); ERREUR ("COMPOSANTS"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     IF N /= 0 THEN FAILED ("CORPS EXECUTE SANS CONTROLE"); END IF;
     P (A10 (X), 10, 12);
     P (AD (X), 5, 7);
     P (A10 (F), 10, 12);
     Q (CT (X));
     PM (M23 (MX), 1, 4);
     P (A0 (X0), 5, 4);
     PM (M03 (MN), 1, 1);
     PTD2 (TD2 (XD1));
     Y := A10 (X);
     IF Y (10) /= 7 OR Y (12) /= 9 THEN FAILED ("AFFECTATION"); END IF;
     INC (A10 (X));
     IF X (2) /= 108 THEN FAILED ("IN OUT : X (2) =" & INTEGER'IMAGE (X (2))); END IF;
     IF N /= 9 THEN FAILED ("CONVERSIONS LICITES :" & INTEGER'IMAGE (N)); END IF;
     RESULT;
END CONVC1;
```

## Validation

| | Lot 22 | Lot 23 |
|---|---|---|
| T1m | 747 | **750** |
| T2 | 750 | **753** |

- Gagnés, sur T1m comme sur T2 : c46042a, c64103c, c64103d. Perdus : 0 sur l'un et l'autre.
- Seuls autres changements de verdict : c46044a passe d'un plantage (`CD_IMPL_SIZE` sur `DN_PRIVATE`) au TROU explicite « contrainte des composants non comparable » (sous-types de composants anonymes à bornes dynamiques, `DIGITS`, `DELTA`…). TROU 136 → 137.
- c46044b reste FAILED, mais ses sous-tests de **conversion** passent désormais. Les sous-tests en échec sont des **affectations** de tableaux de longueurs différentes entre sous-types à bornes dynamiques (`C1A := C1B`), défaut distinct.
- Témoins : tous passent, `convnc1` et `convc1` compris, avec T1m et avec T2.
- Autocompilation : point fixe T2 = T3 (`cmp` identique).
- STANDARD et TEXT_IO inchangés.
