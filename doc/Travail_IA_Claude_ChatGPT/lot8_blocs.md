# Lot 8 — V_SUB à opérandes égaux (arithmétique universelle), carte TARGET_CODE (CODE /MAP)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `idl-sem_phase-univ_ops.adb`

### V_SUB — opérandes égaux : comparaison des seuls chiffres significatifs, sortie immédiate

**Ancre**

```ada
--|		PROCEDURE V_SUB
--|
procedure V_SUB ( A :VECTOR; R :in out VECTOR ) is		--| ON SUPPOSE |A| <= |R| !!!
  TEMP	: UDIGIT;
  BORROW  : UDIGIT := 0;
begin
```

**Bloc à remplacer**

```ada
  if A.L = R.L and then A = R then
    R.L := 1;
    R.D( 1 ) := 0;
```

**Bloc à insérer à la place**

```ada
  if V_EQUAL( A, R ) then				--| |A| = |R| : RESTE NUL, ET RIEN A SOUSTRAIRE.
    R.L := 1;					--| (L'EGALITE DE RECORDS COMPARAIT AUSSI LES
    R.D( 1 ) := 0;				--| CHIFFRES NON INITIALISES AU-DELA DE L, ET LA
    return;					--| BOUCLE SOUSTRAYAIT ENSUITE A DU ZERO : 0 - A)
```


## `target_code.adb`

### TARGET_CODE (pilote) — appel de SYMBOLS.DUMP_MAP sous /MAP

**Ancre**

```ada
    EMITS.P2B_ADDRESSES( 1, IR.ELT_ID( IR.ELT_COUNT ) );
    PUT( '.' );

    EMITS.P3_EMIT( 1, IR.ELT_ID( IR.ELT_COUNT ), IDL.LIB_PATH( 1 .. IDL.LIB_PATH_LENGTH ) & UNIT_NAME & EXE_EXT );
    NEW_LINE;

```

**Bloc à insérer après l'ancre**

```ada
    if  GENERATE_BINARY_MAP  then										--| CODE /MAP : valeur, classe et chemin de
      SYMBOLS.DUMP_MAP;											--| chaque symbole (adresses des labels de
    end if;												--| procedure : diagnostic d'un executable)

```

