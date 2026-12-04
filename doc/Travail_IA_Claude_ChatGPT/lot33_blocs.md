# Lot 33 — Sous-types de records, discriminants hérités, 'CONSTRAINED étendu

Base : lot 32. Trois fichiers, quatre zones. `lot33.patch` (diff -ruN a/ b/, à appliquer par `patch -p1` à la racine). Attention : `idl-sem_phase-nod_walk.adb` est en fins de ligne CRLF, le patch les respecte.

Résultats : T1m 780 PASSED (+6), T2 783 PASSED (+6), 0 perdu, point fixe T2 = T3 (T2 : 8 513 056 octets), témoins tous verts + `sub2.ada`.
Gagnés : c37215b, c37215d, c37404a, c37404b, c74203a, cc3236a.

---

## 1. `src/sem_phase/idl-sem_phase-nod_walk.adb` — procédure `WALK`, branche `when DN_SUBTYPE_DECL =>`

### Motif

La modification V.MORIN du 18/6/2025 pose `XD_SOURCE_NAME := SOURCE_NAME` sur le TYPE_SPEC de **toute** déclaration de sous-type. Or pour `SUBTYPE S IS R;` (sans contrainte), `EVAL_TYPE_DEF` rend le nœud **même** du type nommé, partagé : on renommait donc `R` en `S`. Conséquences :

- les composants de `R` ont un `XD_REGION` qui ne coïncide plus avec le `XD_SOURCE_NAME` de leur type : **NOT VISIBLE BY SELECTION** (c37206a, c37404a/b…) ;
- l'expanseur nomme le patron du record d'après `XD_SOURCE_NAME` : mauvais nom de patron (c37213d).

On ne renomme donc que si le nœud est **nouveau** (sous-type contraint). La restriction est limitée aux RECORD : pour un tableau ou un scalaire, l'expanseur nomme le patron du sous-type d'après ce nom, en particulier dans une instance de générique (cc3224a cassait sinon). Le test « nœud partagé » est : `XD_SOURCE_NAME` actuel est un nom de type dont le `SM_TYPE_SPEC` est ce même nœud.

### Ancre

```ada
-- MODIF V.MORIN 18/6/2025 le xd_source_name d'un type_spec de subtype_decl pointait sur le type_id de base
-- semble incorrect pour cet attribut non Diana
--
```

### Bloc à remplacer

```ada
	D( XD_SOURCE_NAME, TYPE_SPEC, SOURCE_NAME );
```

### Bloc à insérer

```ada
-- Lot 33 : SANS contrainte (SUBTYPE S IS R), TYPE_SPEC est le noeud MEME du type (ou
-- sous-type) nomme, partage : le renommer cassait la visibilite par selection des
-- composants (XD_REGION des composants /= XD_SOURCE_NAME du type : NOT VISIBLE BY
-- SELECTION, c37206a, c37404a/b...) et le nom du patron dans l'expanseur (c37213d).
-- On ne renomme que le noeud NOUVEAU d'une contrainte -- pour un RECORD seulement
-- (tableaux, scalaires : l'expanseur nomme le patron du sous-type d'apres ce nom,
-- notamment dans une instance, cc3224a).
	if  TYPE_SPEC /= TREE_VOID
	  and then  ( TYPE_SPEC.TY /= DN_RECORD
		      or else  D( XD_SOURCE_NAME, TYPE_SPEC ) = TREE_VOID
		      or else  D( XD_SOURCE_NAME, TYPE_SPEC ).TY not in CLASS_TYPE_NAME
		      or else  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, TYPE_SPEC ) ) /= TYPE_SPEC )
	then
	  D( XD_SOURCE_NAME, TYPE_SPEC, SOURCE_NAME );
	end if;
```

---

## 2. `src/expander/expander-declarations-types_decls.adb` — procédure `CODE_RECORD_DECL`

### Motif

Pour `TYPE D IS NEW R;` la déclaration de `D` n'a pas de `AS_DSCRMT_DECL_S` : ses discriminants sont hérités. Les deux parcours de discriminants (insertion des champs et traitement) lisent désormais `SM_DISCRIMINANT_S` du TYPE_SPEC, qui contient aussi les discriminants hérités.

### 2a. Bloc `INSERE_LES_DISCRIMINANTS`

Ancre :

```ada
			INSERE_LES_DISCRIMINANTS:
    declare
```

Bloc à remplacer :

```ada
      DSCRMT_DECL_S		: SEQ_TYPE	:= LIST( D( AS_DSCRMT_DECL_S, TYPE_DECL ) );
```

Bloc à insérer :

```ada
      DSCRMT_DECL_S		: SEQ_TYPE	:= LIST( D( SM_DISCRIMINANT_S, TYPE_SPEC ) );		--| lot 33 : discriminants HERITES compris (TYPE D IS NEW R)
```

### 2b. Bloc `TRAITER_LES_DISCRIMINANTS`

Ancre :

```ada
			TRAITER_LES_DISCRIMINANTS:
    declare
```

Même remplacement qu'en 2a.

---

## 3. `src/expander/expander-expressions.adb` — procédure `CODE_ATTRIBUTE`

### 3a. Procédure locale `CODE_CONSTRAINED`

#### Motif

`X'CONSTRAINED` (LRM 3.7.4) pour deux nouvelles formes de préfixe :

- `P.all` : un objet désigné est toujours contraint (LRM 4.8), donc 1 ;
- `A(I)` : composant de tableau. Si l'élément est un record à discriminants par défaut :
  - record dynamique : on lit le champ caché `__MUTABLE` de l'objet composant et on rend `__MUTABLE xor 1` ;
  - record statique : 0 (le composant n'est pas contraint) ;
  - sinon : 1.

`PREFIX_DEFN` n'est plus initialisé à la déclaration, car `SM_DEFN` n'a pas de sens pour ces préfixes.

#### Ancre

```ada
    procedure	CODE_CONSTRAINED
    is		----------------
```

#### Bloc à remplacer

```ada
      PREFIX_DEFN		: TREE	:= D( SM_DEFN, PREFIX_NAME );
      TYPE_SPEC		: TREE	:= TREE_VOID;
    begin
```

#### Bloc à insérer

```ada
      PREFIX_DEFN		: TREE	:= TREE_VOID;
      TYPE_SPEC		: TREE	:= TREE_VOID;
    begin
      if  RAW_PREFIX.TY = DN_ALL  then							--| lot 33 (LRM 3.7.4, 4.8) : objet designe,
	PUT_LINE( tab & "LI" & tab & "1" );							--| toujours contraint
	return;
      elsif  RAW_PREFIX.TY = DN_INDEXED  then						--| lot 33 : composant de tableau
	TYPE_SPEC := FULL_TYPE_VIEW( D( SM_EXP_TYPE, RAW_PREFIX ) );
	if  TYPE_SPEC.TY = DN_RECORD  and then  CODI.A_DISCRIMINANTS_PAR_DEFAUT( TYPE_SPEC )  then
	  if  CODI.EST_RECORD_DYNAMIQUE( TYPE_SPEC )  then				--| __MUTABLE de l'objet composant
	    CODE_COMPOSITE_DATA_ADDRESS( RAW_PREFIX );
	    PUT( tab & "LD" & tab & ", " );
	    REGIONS_PATH( D( XD_SOURCE_NAME, TYPE_SPEC ) );
	    PUT_LINE( TYPE_INFO_STR( TYPE_SPEC ) & ".__MUTABLE" );
	    PUT_LINE( tab & "LI" & tab & "1" );
	    PUT_LINE( tab & "OUX" );
	  else
	    PUT_LINE( tab & "LI" & tab & "0" );
	  end if;
	else
	  PUT_LINE( tab & "LI" & tab & "1" );
	end if;
	return;
      end if;
      PREFIX_DEFN := D( SM_DEFN, PREFIX_NAME );
```

### 3b. Corps de `CODE_ATTRIBUTE` — aiguillage de `A(I)'CONSTRAINED`

#### Motif

Un préfixe indexé tombait sur la garde « préfixe indexé/tranche non géré (D10) ». `'CONSTRAINED` est aiguillé vers `CODE_CONSTRAINED` avant cette garde.

#### Ancre

```ada
  begin
    if  PREFIX_NAME.TY = DN_FUNCTION_CALL  then
      CODE_FUNCTION_PREFIX_ATTRIBUTE;
      return;
    end if;
```

…et plus bas, toujours dans ce corps, juste avant :

```ada
    if  PREFIX_NAME.TY = DN_INDEXED  or else  PREFIX_NAME.TY = DN_SLICE  then
      PUT_LINE( "; CODE_ATTRIBUTE : prefixe indexe/tranche non gere (D10)" );
```

#### Bloc à insérer (avant cette garde)

```ada
    if  PREFIX_NAME.TY = DN_INDEXED  and then  CHN_ATTR'LENGTH = 11
      and then  CHN_ATTR = "CONSTRAINED"
    then											--| lot 33 : A (I)'CONSTRAINED
      CODE_CONSTRAINED;
      return;
    end if;

```

---

## Témoin

`sub2.ada` : `SUBTYPE S IS R` sans contrainte, sélection des composants par `S`, `TYPE D IS NEW R` avec discriminants hérités, `A(I)'CONSTRAINED` et `P.all'CONSTRAINED`. À ajouter à `outils/tous_temoins.sh`.
