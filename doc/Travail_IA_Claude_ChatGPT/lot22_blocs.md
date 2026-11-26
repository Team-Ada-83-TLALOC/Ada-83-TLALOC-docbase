# Lot 22 — conversion vers un type tableau non contraint (LRM 4.6, règle 1)

Relatif au lot 21 (`lot22.patch` s'applique après `lot21.patch`). Note : `claude/conception_conversion_tableaux.md` (solution validée le 25 novembre : doublet à la conversion ; deux lots par paliers, celui-ci pour la cible non contrainte).

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source. Un seul fichier change.

**Objet.** `CODE_CONVERSION` refusait toute cible `DN_ARRAY` (`TROU « cible non faite »`, 19 tests). La conversion devient l'identité sur l'`@doublet` de l'opérande (mêmes données et mêmes bornes : les types d'indice sont convertibles à représentation égale), avec les contrôles du LRM 83, § 4.6 :
1. **composants** : « *a check is made that any constraint on the component subtype is the same for the operand array type as for the target array type* ». Même sous-type ou deux sous-types non contraints : rien. Bornes statiques : comparaison à la compilation, puis `BRA STANDARD.ce_raise_` si elles diffèrent. Sous-types nommés à bornes dynamiques : comparaison à l'exécution de `_S.FST` et `_S.LST`. Autres cas (sous-type anonyme à bornes dynamiques, contraintes `DIGITS` / `DELTA`, d'indice ou de discriminants) : **TROU explicite**, car les bornes d'un sous-type anonyme ne sont conservées nulle part (piège n° 80) ;
2. **bornes** : pour chaque dimension **non nulle** de l'opérande (AI83-00313 ; c46043b l'exige), `FST_k` et `LST_k` doivent appartenir au sous-type d'indice de la cible (`CODE_RANGE_CHECK`). Les bornes sont lues dans l'info de l'opérande (`@info = [@doublet + 8]`), aux offsets symboliques `FST_k` / `LST_k` du type cible ; la disposition ne dépend que du nombre de dimensions.

Formes d'opérande recensées au prototype sur les 19 tests : objet (44 conversions) et appel de fonction (13). Les deux laissent un `@doublet`, y compris un paramètre formel (la cellule contient l'`@doublet` de l'appelant). Toute autre forme donne un TROU explicite.

**Ajout à la note.** Le contrôle des composants (1) n'y figurait pas. Il vient du texte du LRM 83 (§ 4.6), que c64103c et c46043a exercent.


## `src/expander/expander-expressions.adb`

### Nouvelle procédure `CONTROLE_CONVERSION_TABLEAU` (juste avant `CODE_CONVERSION`)

**Ancre**

```ada
    end if;

  end	CODE_FIXED_MUL_DIV_CONVERSION;
	-----------------------------


```

**Bloc à remplacer**

```ada
				---------------
```

**Bloc à insérer à la place**

```ada
					---------------------------
  procedure		CONTROLE_CONVERSION_TABLEAU	( SRC_EXP, SRC_TYPE, TARGET_TYPE :TREE )
  is			---------------------------
	--| Conversion vers un type tableau NON contraint (LRM 4.6 ; AI83-00313), lot 22.
	--| Pile : @doublet de l'operande [ @donnees | @info ], PRESERVE (le resultat est cet @doublet :
	--| memes donnees, memes bornes ; les types d'indice sont convertibles a representation egale).
	--| Controles, CONSTRAINT_ERROR :
	--|   1. la contrainte du sous-type des composants est la meme pour l'operande et pour la cible ;
	--|   2. pour chaque dimension NON NULLE de l'operande, ses bornes appartiennent au sous-type
	--|      d'indice correspondant de la cible (CODE_RANGE_CHECK).
	--| Bornes lues dans l'info de l'operande, aux offsets symboliques FST_k / LST_k du type cible
	--| (disposition ne dependant que du nombre de dimensions : idiome CODE_FIRST_LAST, parametre).

    SRC_BASE	: TREE		:= FULL_TYPE_VIEW( SRC_TYPE );
    TGT		: TREE		:= FULL_TYPE_VIEW( TARGET_TYPE );
    LVL_STR	:constant STRING	:= IMAGE( CODI.CUR_LEVEL );
    CVI		:constant STRING	:= "CVI_" & NEW_LABEL;					-- cellule : @info de l'operande
    IDX_S	: SEQ_TYPE;
    IDX	: TREE;
    K		: INTEGER		:= 0;

			-------------
    procedure		BORNE_STATIQUE	( EXP :TREE;  OK :out BOOLEAN;  V :out LONG_INTEGER )
    is			-------------
      SV	: TREE;
    begin
      OK := FALSE;  V := 0;
      if  EXP = TREE_VOID  or else  EXP.TY not in CLASS_EXP  then  return;  end if;
      if  EXP.TY = DN_USED_NAME_ID  or else  EXP.TY = DN_USED_OP  then
        return;										--| pas de sm_value (STATIC_BOUND_VALUE)
      end if;
      SV := D( SM_VALUE, EXP );
      if  SV = TREE_VOID  then  return;  end if;
      if  ( SV.PT = HI  and then  SV.NOTY = DN_NUM_VAL )  or else  SV.TY = DN_NUM_VAL  then
        V := LONG_INTEGER'VALUE( PRINT_NUM( SV ) );  OK := TRUE;
      end if;
    end	BORNE_STATIQUE;
	-------------

			-------------
    procedure		CHARGER_BORNE	( S :TREE;  IS_LAST :BOOLEAN )			--| idiome LOAD_BOUND de CODE_RANGE_CHECK
    is			-------------
      NOM	:constant TREE	:= D( XD_SOURCE_NAME, S );
      NIV	:constant INTEGER	:= DI( CD_LEVEL, S );
    begin
      PUT( tab & OPER_LOAD_STR( S ) & tab & IMAGE( NIV ) & ", " );
      if  NIV /= INTEGER( CODI.CUR_LEVEL )  or else  D( XD_REGION, NOM ).TY = DN_PACKAGE_ID  then
        REGIONS_PATH( NOM );
      end if;
      PUT( TYPE_INFO_STR( S ) & "." );
      if  IS_LAST  then  PUT_LINE( "LST" );  else  PUT_LINE( "FST" );  end if;
    end	CHARGER_BORNE;
	-------------

			----------
    function		A_SON_INFO	( S :TREE )	return BOOLEAN			--| bornes elaborees dans _S.FST / _S.LST :
    is			----------						--| ni sous-type anonyme (piege n 80), ni base
    begin
      if  S = D( SM_BASE_TYPE, S )  then  return  FALSE;  end if;
      return  not ( D( XD_SOURCE_NAME, S ) = D( XD_SOURCE_NAME, D( SM_BASE_TYPE, S ) )
		and then  ( D( XD_SOURCE_NAME, S ).TY not in CLASS_TYPE_NAME
			  or else  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, S ) ) /= S ) );
    end	A_SON_INFO;
	----------

			-------------------
    procedure		CONTROLE_COMPOSANTS	( CS0, CT0 :TREE )
    is			-------------------
      CS	: TREE	:= FULL_TYPE_VIEW( CS0 );
      CT	: TREE	:= FULL_TYPE_VIEW( CT0 );
      OK1, OK2, OK3, OK4	: BOOLEAN;
      F1, L1, F2, L2		: LONG_INTEGER;
    begin
      if  CS0 = CT0  or else  CS = CT  then  return;  end if;				--| meme sous-type : rien a controler

      if  ( CS.TY = DN_INTEGER  or else  CS.TY = DN_ENUMERATION )
        and then  CS.TY = CT.TY
      then
        if  CS = D( SM_BASE_TYPE, CS )  and then  CT = D( SM_BASE_TYPE, CT )  then
	return;										--| ni l'un ni l'autre contraint
        end if;
        BORNE_STATIQUE( D( AS_EXP1, D( SM_RANGE, CS ) ), OK1, F1 );
        BORNE_STATIQUE( D( AS_EXP2, D( SM_RANGE, CS ) ), OK2, L1 );
        BORNE_STATIQUE( D( AS_EXP1, D( SM_RANGE, CT ) ), OK3, F2 );
        BORNE_STATIQUE( D( AS_EXP2, D( SM_RANGE, CT ) ), OK4, L2 );
        if  OK1  and then  OK2  and then  OK3  and then  OK4  then
	if  F1 /= F2  or else  L1 /= L2  then
	  PUT_LINE( tab & "BRA" & tab & "STANDARD.ce_raise_" );			--| contraintes statiques differentes
	end if;
	return;
        end if;
        if  A_SON_INFO( CS )  and then  A_SON_INFO( CT )  then				--| contraintes dynamiques : bornes elaborees
	CHARGER_BORNE( CS, IS_LAST => FALSE );  CHARGER_BORNE( CT, IS_LAST => FALSE );
	PUT_LINE( tab & "CNE" );  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	CHARGER_BORNE( CS, IS_LAST => TRUE );   CHARGER_BORNE( CT, IS_LAST => TRUE );
	PUT_LINE( tab & "CNE" );  PUT_LINE( tab & "BT" & tab & "STANDARD.ce_raise_" );
	return;
        end if;
      end if;

      TROU( "CODE_CONVERSION vers tableau : contrainte des composants non comparable", CT );
    end	CONTROLE_COMPOSANTS;
	-------------------

  begin
    if  SRC_EXP.TY /= DN_USED_OBJECT_ID  and then  SRC_EXP.TY /= DN_FUNCTION_CALL  then
      TROU( "CODE_CONVERSION vers tableau non contraint : forme d'operande", SRC_EXP );		--| @doublet non garanti
    end if;
    if  SRC_BASE.TY = DN_CONSTRAINED_ARRAY  then
      SRC_BASE := FULL_TYPE_VIEW( D( SM_BASE_TYPE, SRC_BASE ) );
    end if;

    CONTROLE_COMPOSANTS( D( SM_COMP_TYPE, SRC_BASE ), D( SM_COMP_TYPE, TGT ) );		-- 1. composants

    PUT_LINE( "VAR" & tab & CVI & ", Q" );							-- 2. bornes, dimension par dimension
    PUT_LINE( tab & "DUP" );
    PUT_LINE( tab & "LA" & tab & "," & INTEGER'IMAGE( CODI.ADDR_SIZE ) );			-- @info = [@doublet + 8]
    PUT_LINE( tab & "SA  " & LVL_STR & ", " & CVI );
    IDX_S := LIST( D( SM_INDEX_S, TGT ) );
    while  not IS_EMPTY( IDX_S )  loop
      POP( IDX_S, IDX );
      K := K + 1;
      if  IDX.TY = DN_INDEX  then  IDX := D( SM_TYPE_SPEC, IDX );  end if;
      declare
        SAUT	:constant STRING	:= NEW_LABEL;

			-----
        procedure	BORNE	( NOM :STRING )
        is		-----
        begin
	PUT_LINE( tab & "LA  " & LVL_STR & ", " & CVI );
	PUT( tab & "LD" & tab & ", " );
	REGIONS_PATH( D( XD_SOURCE_NAME, TGT ) );
	PUT_LINE( TYPE_INFO_STR( TGT ) & "." & NOM & IMAGE( K ) );
        end	BORNE;
	-----

      begin
        BORNE( "LST_" );  BORNE( "FST_" );
        PUT_LINE( tab & "CLT" );								-- LST < FST : dimension nulle, pas de controle
        PUT_LINE( tab & "BT" & tab & SAUT );
        BORNE( "FST_" );  CODE_RANGE_CHECK( IDX );  PUT_LINE( tab & "DROP" );
        BORNE( "LST_" );  CODE_RANGE_CHECK( IDX );  PUT_LINE( tab & "DROP" );
        PUT_LINE( SAUT & ":" );
      end;
    end loop;

  end	CONTROLE_CONVERSION_TABLEAU;
	---------------------------


		---------------
```

### `CODE_CONVERSION`, aiguillage des cibles : nouvelle branche `DN_ARRAY`

**Ancre**

```ada
			--| idl.adb) : derivation, identite sur l'@doublet.  DETTE au
			--| carnet (ETAT_PILIERS) : glissement de bornes + verification
			--| d'index LRM 4.6(11) NON EMIS -- non exerce par le corpus
			--| (conversion entre sous-types de MEME profil d'index).
	null;											--| INTENTIONNEL (cf. ci-dessus)

```

**Bloc à insérer après l'ancre**

```ada
        when DN_ARRAY =>
			--| Lot 22 : cible NON contrainte (LRM 4.6 ; AI83-00313) -- identite sur
			--| l'@doublet de l'operande, controles des composants et des bornes.
	CONTROLE_CONVERSION_TABLEAU( SRC_EXP, SRC_TYPE, TARGET_TYPE );

```


## Témoin

`convnc1.ada` (à ajouter dans `tests_TLALOC/` et à `tous_temoins.sh`). Il couvre :
- bornes hors du sous-type d'indice, en 1 et en 2 dimensions ;
- dimension nulle sautée, y compris quand l'autre dimension est hors bornes ;
- opérande entièrement nul ;
- composants à contraintes statiques ou dynamiques, différentes ou égales ;
- indice énuméré de type dérivé ;
- bornes conservées ;
- opérandes de forme appel de fonction, paramètre formel et type dérivé.

Avant le lot : TROU. Après : PASSED avec T1m et avec T2.

```ada
WITH REPORT; USE REPORT;
PROCEDURE CONVNC1 IS
     SUBTYPE SUBINT IS INTEGER RANGE IDENT_INT (0) .. IDENT_INT (9);
     SUBTYPE NOINT IS INTEGER RANGE IDENT_INT (1) .. IDENT_INT (0);
     SUBTYPE C1 IS INTEGER RANGE -8 .. 0;
     SUBTYPE C2 IS INTEGER RANGE -8 .. 1;
     SUBTYPE D1 IS INTEGER RANGE -8 .. IDENT_INT (1);
     SUBTYPE D2 IS INTEGER RANGE -8 .. IDENT_INT (1);
     SUBTYPE D3 IS INTEGER RANGE -8 .. IDENT_INT (2);
     TYPE ARR1 IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     TYPE ARR2 IS ARRAY (SUBINT RANGE <>) OF INTEGER;
     TYPE DER IS NEW ARR1;
     TYPE M1 IS ARRAY (INTEGER RANGE <>, INTEGER RANGE <>) OF INTEGER;
     TYPE M2 IS ARRAY (SUBINT RANGE <>, INTEGER RANGE <>) OF INTEGER;
     TYPE M3 IS ARRAY (SUBINT RANGE <>, NOINT RANGE <>) OF INTEGER;
     TYPE TC1 IS ARRAY (INTEGER RANGE <>) OF C1;
     TYPE TC2 IS ARRAY (INTEGER RANGE <>) OF C2;
     TYPE TD1 IS ARRAY (INTEGER RANGE <>) OF D1;
     TYPE TD2 IS ARRAY (INTEGER RANGE <>) OF D2;
     TYPE TD3 IS ARRAY (INTEGER RANGE <>) OF D3;
     TYPE COULEUR IS (ROUGE, VERT, BLEU, NOIR);
     TYPE COUL2 IS NEW COULEUR;
     SUBTYPE CLAIR IS COUL2 RANGE ROUGE .. BLEU;
     TYPE TCOUL IS ARRAY (COULEUR RANGE <>) OF INTEGER;
     TYPE TCLAIR IS ARRAY (CLAIR RANGE <>) OF INTEGER;
     A : ARR1 (IDENT_INT (1) .. IDENT_INT (10)) := (OTHERS => 0);
     B : ARR1 (IDENT_INT (3) .. IDENT_INT (5)) := (7, 8, 9);
     Z : ARR1 (IDENT_INT (10) .. IDENT_INT (9));
     MA : M1 (IDENT_INT (1) .. IDENT_INT (10), 1 .. 1) := (OTHERS => (OTHERS => 0));
     MN : M1 (IDENT_INT (1) .. IDENT_INT (10), IDENT_INT (1) .. IDENT_INT (0));
     MB : M1 (2 .. 3, 5 .. 6) := ((1, 2), (3, 4));
     XC1 : TC1 (1 .. 2) := (0, -1);
     XD1 : TD1 (1 .. 2) := (0, 1);
     CA : TCOUL (VERT .. NOIR) := (1, 2, 3);
     CB : TCOUL (ROUGE .. VERT) := (4, 5);
     N : INTEGER := 0;
     PROCEDURE P2 (V : ARR2; F, L, X : INTEGER) IS
     BEGIN
          IF V'FIRST /= F OR V'LAST /= L THEN FAILED ("BORNES ARR2" & INTEGER'IMAGE (V'FIRST)); END IF;
          IF V'LENGTH > 0 AND THEN V (V'FIRST + 1) /= X THEN FAILED ("VALEUR ARR2"); END IF;
          N := N + 1;
     END P2;
     PROCEDURE PM (V : M2) IS BEGIN N := N + 1; END PM;
     PROCEDURE PM3 (V : M3) IS BEGIN N := N + 1; END PM3;
     PROCEDURE PD (V : DER) IS
     BEGIN
          IF V'FIRST /= 3 OR V (5) /= 9 THEN FAILED ("DER"); END IF;
          N := N + 1;
     END PD;
     PROCEDURE PTC2 (V : TC2) IS BEGIN N := N + 1; END PTC2;
     PROCEDURE PTD2 (V : TD2) IS BEGIN IF V (2) /= 1 THEN FAILED ("TD2"); END IF; N := N + 1; END PTD2;
     PROCEDURE PTD3 (V : TD3) IS BEGIN N := N + 1; END PTD3;
     PROCEDURE PCL (V : TCLAIR; F : CLAIR) IS
     BEGIN
          IF V'FIRST /= F THEN FAILED ("TCLAIR BORNES"); END IF;
          N := N + 1;
     END PCL;
     FUNCTION F (L : INTEGER) RETURN ARR1 IS
          R : ARR1 (IDENT_INT (L) .. IDENT_INT (L + 2)) := (11, 12, 13);
     BEGIN
          RETURN R;
     END F;
     PROCEDURE RELAIS (V : ARR1) IS
     BEGIN
          P2 (ARR2 (V), 3, 5, 8);
     END RELAIS;
     PROCEDURE ERREUR (MSG : STRING) IS BEGIN FAILED ("PAS DE CONSTRAINT_ERROR : " & MSG); END ERREUR;
BEGIN
     TEST ("CONVNC1", "CONVERSION VERS UN TYPE TABLEAU NON CONTRAINT (LRM 4.6, AI83-00313)");
     BEGIN P2 (ARR2 (A), 1, 10, 0); ERREUR ("1 DIMENSION"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN PM (M2 (MA)); ERREUR ("2 DIMENSIONS"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN PM (M2 (MN)); ERREUR ("DIMENSION NULLE, L'AUTRE HORS BORNES"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN PM3 (M3 (MN)); ERREUR ("M3"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN PTC2 (TC2 (XC1)); ERREUR ("COMPOSANTS STATIQUES"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN PTD3 (TD3 (XD1)); ERREUR ("COMPOSANTS DYNAMIQUES"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     BEGIN PCL (TCLAIR (CA), VERT); ERREUR ("INDICE ENUMERE"); EXCEPTION WHEN CONSTRAINT_ERROR => NULL; END;
     IF N /= 0 THEN FAILED ("CORPS EXECUTE SANS CONTROLE"); END IF;
     P2 (ARR2 (B), 3, 5, 8);
     P2 (ARR2 (Z), 10, 9, 0);
     P2 (ARR2 (F (IDENT_INT (4))), 4, 6, 12);
     RELAIS (B);
     PD (DER (B));
     PTD2 (TD2 (XD1));
     PM (M2 (MB));
     PCL (TCLAIR (CB), ROUGE);
     IF N /= 8 THEN FAILED ("CONVERSIONS LICITES :" & INTEGER'IMAGE (N)); END IF;
     RESULT;
END CONVNC1;
```

## Validation

| | Lot 21 | Lot 22 |
|---|---|---|
| T1m | 745 | **747** |
| T2 | 748 | **750** |

- Gagnés, sur T1m comme sur T2 : c46041a, c46043b. Perdus : 0 sur l'un et l'autre. TROU : 147 → 136 (les tests débloqués avancent vers des défauts connus : `CODE_SLICE` d'un appel de fonction, concaténation de tableaux dérivés `INCORRECT &`, valeurs de la base hors du sous-type, D6).
- Restent en TROU, sur la nouvelle garde « contrainte des composants non comparable » : c37007a (sous-type anonyme `INTEGER RANGE L .. R` contre `DT`) et c46043a (toutes les sortes de contraintes de composants).
- c64103c/d : P1 (A) et P1 (C) ont une cible **contrainte** et relèvent du lot 23.
- Témoins : tous passent, `convnc1` compris, avec T1m et avec T2.
- Autocompilation : point fixe T2 = T3 (`cmp` identique).
- STANDARD et TEXT_IO inchangés : pas de régénération de `bin/ADA__LIB` nécessaire pour ce lot (elle l'est déjà pour le lot 21).
