# Lot 104 : domaine d'un case sur un type privé (c54a04a) ; harnais élargi aux tests à lettre de section

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `idl-sem_phase-def_walk.adb`

### WALK_COMP_LIST, partie variante (VUE_SCALAIRE)

**Ancre**

```ada
				        -- WALK THE PRAGMA
	  WALK (D (AS_PRAGMA, VARIANT), H);
	end if;
        end loop;
        if NAME.PT = P and then D (SM_DEFN, NAME).PT = P and then A_ATTRIBUT (SM_OBJ_TYPE, D (SM_DEFN, NAME)) then	--| LOT 102 :
	  declare										--| CHOIX COMPLETS ET
```

**Bloc à remplacer**

```ada
	    ST	: TREE	:= D (SM_OBJ_TYPE, D (SM_DEFN, NAME));					--| DISJOINTS (LRM 3.7.3)
	  begin
	    if ST.PT /= P or else ST.TY not in CLASS_SCALAR or else not CHK_STAT.IS_STATIC_SUBTYPE (ST) then
	      ST := GET_BASE_TYPE (ST);
```

**Bloc à insérer à la place**

```ada
	    ST	: TREE	:= REQ_UTIL.VUE_SCALAIRE (D (SM_OBJ_TYPE, D (SM_DEFN, NAME)));		--| DISJOINTS (LRM 3.7.3)
	  begin
	    if ST.PT /= P or else ST.TY not in CLASS_SCALAR or else not CHK_STAT.IS_STATIC_SUBTYPE (ST) then
	      ST := REQ_UTIL.VUE_SCALAIRE (GET_BASE_TYPE (ST));
```


## `idl-sem_phase-req_util.adb`

### VUE_SCALAIRE (nouvelle)

**Ancre**

```ada
        end if;
      when others =>
        null;
    end case;
  end BORNES_STATIQUES;

```

**Bloc à insérer après l'ancre**

```ada
      --|	LOT 104 : VUE COMPLETE D'UN SOUS-TYPE PRIVE (OU INCOMPLET), QUAND ELLE EST CONNUE ICI : LE DOMAINE
      --|	D'UN CASE SUR UN OBJET D'UN TYPE PRIVE COMPLETE PAR UN SOUS-TYPE DISCRET (c54a04a)
  function VUE_SCALAIRE (T : TREE) return TREE is
    ST	: TREE	:= T;
  begin
    loop
      exit when ST.PT /= P;
      if ST.TY in CLASS_PRIVATE_SPEC and then D (SM_TYPE_SPEC, ST) /= TREE_VOID then
        ST := D (SM_TYPE_SPEC, ST);
      elsif ST.TY = DN_INCOMPLETE and then D (XD_FULL_TYPE_SPEC, ST) /= TREE_VOID then
        ST := D (XD_FULL_TYPE_SPEC, ST);
      else
        exit;
      end if;
    end loop;
    return ST;
  end VUE_SCALAIRE;

```

### DOMAINE_DU_CASE (vue complete du sous-type et du type de base)

**Ancre**

```ada
      if DEFN.PT = P and then DEFN.TY in CLASS_OBJECT_NAME and then A_ATTRIBUT (SM_OBJ_TYPE, DEFN) then
        ST := D (SM_OBJ_TYPE, DEFN);
      end if;
    elsif EXP.TY = DN_QUALIFIED or else EXP.TY = DN_CONVERSION then
      ST := D (SM_EXP_TYPE, EXP);
    end if;
```

**Bloc à remplacer**

```ada
    if ST.PT = P and then ST.TY in CLASS_SCALAR and then CHK_STAT.IS_STATIC_SUBTYPE (ST) then
      return ST;
    end if;
    if A_ATTRIBUT (SM_EXP_TYPE, EXP) then
      ST := GET_BASE_TYPE (D (SM_EXP_TYPE, EXP));
```

**Bloc à insérer à la place**

```ada
    ST := VUE_SCALAIRE (ST);								--| LOT 104
    if ST.PT = P and then ST.TY in CLASS_SCALAR and then CHK_STAT.IS_STATIC_SUBTYPE (ST) then
      return ST;
    end if;
    if A_ATTRIBUT (SM_EXP_TYPE, EXP) then
      ST := VUE_SCALAIRE (GET_BASE_TYPE (VUE_SCALAIRE (D (SM_EXP_TYPE, EXP))));		--| LOT 104
```


## `idl-sem_phase.adb`

### REQ_UTIL : VUE_SCALAIRE

**Ancre**

```ada
    procedure CONTROLER_OTHERS			( EXP, CONTEXTE :TREE; SANS_CONTEXTE :BOOLEAN := FALSE );	--| LOT 99 (LRM 4.3.2)
    procedure VERIFIER_INCOMPLETS		( DECL_S :TREE; SITE :TREE := TREE_VOID );		--| LOT 100 (LRM 3.8.1)
    procedure VERIFIER_CORPS			( DECL_S, ITEM_S, SITE :TREE );			--| LOT 102 (LRM 3.9, 7.3, 9.1)
    procedure NOTER_CORPS			( ID :TREE );					--| LOT 102 : SOUS-PROGRAMME A CORPS
    procedure CONTROLER_CHOIX_DISCRETS	( ELEMS, DOMAINE :TREE );			--| LOT 102 (LRM 3.7.3, 5.4)
    function  DOMAINE_DU_CASE			( EXP :TREE )		return TREE;		--| LOT 102 (LRM 5.4)
```

**Bloc à insérer après l'ancre**

```ada
    function  VUE_SCALAIRE			( T :TREE )		return TREE;		--| LOT 104 : VUE COMPLETE D'UN PRIVE
```

