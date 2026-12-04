# Lot 74 : espace de données d'un agrégat en paramètre effectif

Note : `claude/conception_lot74.md`. Patch : `lot74.patch`, relatif au lot 73 (`05770761`). Témoin : `agract1` (`claude/temoins_lot74.md`).

**Défaut.** Un agrégat passé en paramètre effectif à un formel tableau contraint, ou record statique, recevait son espace de données par `VAR <anon>__dat, T.SIZ__`. Or `SIZ__` est une **cellule** du patron : le symbole vaut son déplacement dans le cadre, pas la taille. La réserve était donc arbitraire et débordait sur le cadre : dernier composant faux au retour d'une fonction (cd5003c, cd5003f), données voisines écrasées. La forme était la même pour un record.

**Correction.**
- Record statique : la constante `size` de sa base, comme les autres temporaires de record.
- Tableau : `CO_VAR` de `SIZ__ / 8` octets, comme `COVAR_ALLOCATE` pour une variable.
- L'agrégat s'écrit à `[_disp]`.

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-instructions.adb`

### INVERSE_RECURSE_ON_PARAMETERS (actuel agregat : espace de donnees)

**Ancre**

```ada
	      PUT_LINE( tab & "LVA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "_disp" );
	    end;

	  else
	  PUT_LINE( tab & "VAR " & ANONYMOUS_STR & "_disp, q" );
	  PUT_LINE( tab & "VAR " & ANONYMOUS_STR & "__u, q" );
```

**Bloc à remplacer**

```ada
	  PUT( tab & "VAR " & ANONYMOUS_STR & "__dat, " );
	  CODI.REGIONS_PATH( TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR & ".SIZ__" );

	  PUT_LINE( tab & "LVA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "__dat" );
	  PUT_LINE( tab & "SA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "_disp" );

	  PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, TYPE_SPEC ) ) & ", " );
	  CODI.REGIONS_PATH( TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR & ".use__info" );
	  PUT_LINE( tab & "SA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "__u" );

	  PUT_LINE( tab & "LVA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "__dat" );
```

**Bloc à insérer à la place**

```ada
			--| Lot 74 : espace des donnees de l'agregat.  Avant : << VAR __dat,
			--| T.SIZ__ >> -- or SIZ__ est une CELLULE du patron : le symbole
			--| vaut son DEPLACEMENT dans le cadre, pas la taille ; la reserve,
			--| arbitraire, debordait sur le cadre (dernier composant faux au
			--| retour d'une fonction, cd5003c/f).  Record (statique) : la
			--| constante size de sa base ; tableau : CO_VAR de SIZ__ / 8 octets,
			--| comme COVAR_ALLOCATE pour une variable.
	  if  CODI.FULL_TYPE_VIEW( TYPE_SPEC ).TY = DN_RECORD
	    or else  CODI.FULL_TYPE_VIEW( TYPE_SPEC ).TY = DN_CONSTRAINED_RECORD
	  then
	    declare
	      R_BASE	: TREE	:= CODI.FULL_TYPE_VIEW( TYPE_SPEC );
	    begin
	      if  R_BASE.TY = DN_CONSTRAINED_RECORD  then
	        R_BASE := CODI.FULL_TYPE_VIEW( D( SM_BASE_TYPE, R_BASE ) );
	      end if;
	      PUT( tab & "VAR " & ANONYMOUS_STR & "__dat, " );
	      CODI.REGIONS_PATH( D( XD_SOURCE_NAME, R_BASE ) );
	      PUT_LINE( TYPE_INFO_STR( R_BASE ) & ".size" );
	      PUT_LINE( tab & "LVA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "__dat" );
	    end;
	  else
	    PUT( tab & "LD " & IMAGE( DI( CD_LEVEL, TYPE_SPEC ) ) & ", " );
	    CODI.REGIONS_PATH( TYPE_NAME );
	    PUT_LINE( TYPE_NAME_STR & ".SIZ__" );
	    PUT_LINE( tab & "LI" & tab & '8' );
	    PUT_LINE( tab & "DIV" );
	    PUT_LINE( tab & "CO_VAR" );
	  end if;
	  PUT_LINE( tab & "SA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "_disp" );

	  PUT( tab & "LA " & IMAGE( DI( CD_LEVEL, TYPE_SPEC ) ) & ", " );
	  CODI.REGIONS_PATH( TYPE_NAME );
	  PUT_LINE( TYPE_NAME_STR & ".use__info" );
	  PUT_LINE( tab & "SA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "__u" );

	  PUT_LINE( tab & "LA " & IMAGE( CODI.CUR_LEVEL ) & ", " & ANONYMOUS_STR & "_disp" );		--| lot 74 : @donnees (data_ptr)
```


## `agract1.ada`

### Temoin agract1 (fichier nouveau)

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
WITH REPORT; USE REPORT;
PROCEDURE AGRACT1 IS
     -- LOT 74 : AGREGAT EN PARAMETRE EFFECTIF D'UN FORMEL TABLEAU CONTRAINT
     -- OU RECORD -- SON ESPACE DE DONNEES ETAIT RESERVE PAR << VAR __dat,
     -- T.SIZ__ >>, DEPLACEMENT DE LA CELLULE SIZ__ DANS LE CADRE ET NON
     -- TAILLE : LE DERNIER COMPOSANT REVENAIT FAUX (CD5003C, CD5003F) ET LES
     -- DONNEES VOISINES DU CADRE ETAIENT ECRASEES.
     TYPE REC IS
          RECORD
               A, B, C, D, E, F, G, H, I, J : INTEGER;
          END RECORD;
     TYPE TAB IS ARRAY (1 .. 10) OF INTEGER;
     TYPE GRAND IS ARRAY (1 .. 100) OF INTEGER;
     R : REC;
     X : TAB;
     S : INTEGER := 0;
     TEMOIN : INTEGER := 12345;

     FUNCTION ID (Q : REC) RETURN REC IS
     BEGIN
          RETURN Q;
     END ID;

     FUNCTION SOMME (Q : GRAND) RETURN INTEGER IS
     BEGIN
          RETURN Q (1) + Q (100);
     END SOMME;

     PACKAGE P IS
          Y : TAB := (OTHERS => 0);
     END P;

     PACKAGE BODY P IS
          FUNCTION IDENT (Q : TAB) RETURN TAB IS
          BEGIN
               RETURN Q;
          END IDENT;
     BEGIN
          Y := IDENT (TAB'(OTHERS => 3));
     END P;

BEGIN
     TEST ("AGRACT1", "AGREGAT EN PARAMETRE EFFECTIF : ESPACE DE " &
                      "DONNEES (LOT 74)");

     IF P.Y /= (1 .. 10 => 3) THEN
          FAILED ("TABLEAU RENDU PAR UNE FONCTION D'UN CORPS DE " &
                  "PAQUETAGE LOCAL :" & INTEGER'IMAGE (P.Y (10)));
     END IF;

     R := ID ((1, 2, 3, 4, 5, 6, 7, 8, 9, 10));
     IF R /= (1, 2, 3, 4, 5, 6, 7, 8, 9, 10) THEN
          FAILED ("RECORD RENDU");
     END IF;

     X := (1, 2, 3, 4, 5, 6, 7, 8, 9, IDENT_INT (10));
     IF X (10) /= 10 THEN
          FAILED ("TABLEAU");
     END IF;

     FOR K IN 1 .. 10_000 LOOP
          S := S + SOMME ((OTHERS => K MOD 7));
     END LOOP;
     IF S /= 59_996 OR ELSE TEMOIN /= 12345 THEN
          FAILED ("BOUCLE :" & INTEGER'IMAGE (S));
     END IF;

     RESULT;
END AGRACT1;
```

