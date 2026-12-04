# Lot 41 — return vers un sous-type résultat contraint (LRM 5.8)

Trois fichiers de l'expanseur changent : `src/expander/expander.adb`, `src/expander/expander-expressions.adb` et
`src/expander/expander-instructions.adb`. Le patch `lot41.patch` s'applique sur l'état du lot 40 (`patch -p1`). Le
runtime ne change pas. Note de conception : `claude/conception_retour_contraint.md`. Nouveau témoin : `retc1`.

## Ce qui change

1. **Valeur rendue convertie au sous-type résultat contraint** (LRM 5.8, conversion de LRM 4.6).
   - `CODE_RETURN` appelle `CONTROLE_CONVERSION_TABLEAU` sur l'@doublet de la valeur, avant la copie vers le
     lieu-résultat de l'appelant.
   - Longueurs égales par dimension, sinon CONSTRAINT_ERROR (sauf deux tableaux vides).
   - Nouveau doublet `{ données, info du sous-type }` : les bornes rendues sont celles du sous-type (glissement).
2. **Patron du sous-type intact.** Avant, l'info de la valeur rendue était recopiée sur le patron : après
   `F1` (`return "WHO"` pour `STR` d'indices 3 .. 5), `STR'FIRST` valait 1 dans tout le programme.
3. **`DOUBLET_GARANTI`** : `CONTROLE_CONVERSION_TABLEAU` ne traitait que les opérandes objet ou appel. `CODE_RETURN`
   lève cette restriction, car toutes les formes y produisent un @doublet : littéral, agrégat, tranche,
   concaténation.

## Résultats

- T1m : 902 → **903** ; T2 : 905 → **906**. 0 perdu ; gagné c42007i sur les deux.
- Les 75 témoins passent avec T1 et avec T2 (`retc1` compris ; il échoue au lot 40).
- Point fixe T2 = T3 : 8 931 496 octets (+1 176).

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-expressions.adb`

### CONTROLE_CONVERSION_TABLEAU : paramètre DOUBLET_GARANTI

**Ancre**

```ada


					---------------------------
```

**Bloc à remplacer**

```ada
  procedure		CONTROLE_CONVERSION_TABLEAU	( SRC_EXP, SRC_TYPE, TARGET_TYPE :TREE )
  is			---------------------------
```

**Bloc à insérer à la place**

```ada
  procedure		CONTROLE_CONVERSION_TABLEAU	( SRC_EXP, SRC_TYPE, TARGET_TYPE :TREE;
							  DOUBLET_GARANTI :BOOLEAN := FALSE )
  is			---------------------------
	--| Lot 41 : DOUBLET_GARANTI, l'appelant garantit l'@doublet de l'operande quelle que
	--| soit sa forme (CODE_RETURN : litteral, agregat, tranche, concatenation...).
```

### CONTROLE_CONVERSION_TABLEAU, CIBLE_CONTRAINTE : formes d'opérande acceptées

**Ancre**

```ada
	-------

    begin
```

**Bloc à remplacer**

```ada
      if  SRC_EXP.TY /= DN_USED_OBJECT_ID  and then  SRC_EXP.TY /= DN_FUNCTION_CALL  then
        return;										--| forme non recensee : identite (comportement
      end if;										--| anterieur, sans controle ni glissement)

```

**Bloc à insérer à la place**

```ada
      if  SRC_EXP.TY /= DN_USED_OBJECT_ID  and then  SRC_EXP.TY /= DN_FUNCTION_CALL
        and then  not DOUBLET_GARANTI
      then
        return;										--| forme non recensee : identite (comportement
      end if;										--| anterieur, sans controle ni glissement)

```


## `expander-instructions.adb`

### CODE_RETURN (STORE_FUNCTION_RESULT, branche tableau) : conversion au sous-type résultat

**Ancre**

```ada
	      EXPRESSIONS.CODE_EXP( EXP );
	    end if;										-- Pile : @doublet_src

```

**Bloc à remplacer**

```ada
    -- doublet_src = [data_ptr_src : q, info_ptr_src : q]
    -- result__ofs contient @doublet_dest, initialisé par l'appelant.
    -- Convention BLKMOV : pile = ... @DST, LEN, @SRC.
```

**Bloc à insérer à la place**

```ada
	    if  CODI.FULL_TYPE_VIEW( RETURN_SUBTYPE ).TY = DN_CONSTRAINED_ARRAY  then		--| lot 41, LRM 5.8 : la valeur est
	      declare										--| convertie au sous-type resultat
	        SRC_TYPE	: TREE	:= RETURN_SUBTYPE;					--| contraint (LRM 4.6) : longueurs
	      begin										--| egales, sinon CONSTRAINT_ERROR ;
	        if  FULL_TYPE.TY = DN_ARRAY  or else  FULL_TYPE.TY = DN_CONSTRAINED_ARRAY  then	--| doublet { donnees, info du sous-
		SRC_TYPE := EXPR_TYPE;							--| type } : ses bornes sont rendues
	        end if;									--| (glissement) et l'info du patron
	        EXPRESSIONS.CONTROLE_CONVERSION_TABLEAU( EXP, SRC_TYPE, RETURN_SUBTYPE,		--| n'est plus ecrasee
					       DOUBLET_GARANTI => TRUE );
	      end;
	    end if;

    -- doublet_src = [data_ptr_src : q, info_ptr_src : q]
    -- result__ofs contient @doublet_dest, initialisé par l'appelant.
    -- Convention BLKMOV : pile = ... @DST, LEN, @SRC.
```


## `expander.adb`

### Spécification d'EXPRESSIONS : CONTROLE_CONVERSION_TABLEAU publiée

**Ancre**

```ada
    procedure CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING );				--| LRM 5.2.1 : controle des longueurs, glissement, copie
    procedure CODE_ARRAY_OPERAND	( E :TREE; ANON :STRING; CONTEXT_TYPE :TREE;
				  CONTRAINTE_APPLICABLE :BOOLEAN := FALSE );					--| LRM 4.3.2 : CONTEXT_TYPE contraint fournit les bornes
```

**Bloc à insérer après l'ancre**

```ada
    procedure CONTROLE_CONVERSION_TABLEAU ( SRC_EXP, SRC_TYPE, TARGET_TYPE :TREE;
				  DOUBLET_GARANTI :BOOLEAN := FALSE );					--| LRM 4.6 ; lot 41 : return (LRM 5.8)
```

