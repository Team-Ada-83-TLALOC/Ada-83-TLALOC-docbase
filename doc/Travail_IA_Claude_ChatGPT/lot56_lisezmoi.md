# Lot 56 — découpage d'`EXPANDER.EXPRESSIONS` en paquetages internes séparés

*29 novembre 2026. À appliquer après le lot 55. Note `claude/conception_remaniement_expressions.md`, validée le 29 novembre : (a), (b) et (d) ; (c) `CODE_RECORD_EQUALITY` passe sous `COMPOSITES`. (e) fait l'objet du lot 57.*

**Remaniement purement mécanique.**
- Les 72 sous-programmes de premier niveau de l'ancien `expander-expressions.adb` (9 468 lignes) sont recopiés tels quels, chacun avec ses commentaires de tête et son cartouche. Seuls 15 appels entre paquetages sont qualifiés, par exemple `AGREGATS.CODE_ARRAY_AGGREGATE_OPERAND` (liste ci-dessous).
- La tête du corps d'`EXPRESSIONS`, les spécifications internes et les points d'entrée sont écrits à la main.
- `expander.adb` : sept sous-programmes sortent de la partie privée d'`EXPRESSIONS`.
- `comp_TLALOC` : les nouveaux fichiers.

**Livraison** : par exception convenue, en fichiers entiers (`lot56_fichiers.tar.gz`, arborescence `src/expander` et `bin`), plus `lot56.patch` (git, renommage compris).
- À la main : supprimer `src/expander/expander-expressions-code_record_equality.adb`, qui devient `expander-expressions-composites-code_record_equality.adb`. Seule sa clause `separate` change : `separate ( EXPANDER.EXPRESSIONS.COMPOSITES )`.
- Avec git : `git apply lot56.patch` fait le renommage.

## Vérifications

- **`verifier_decoupage.py`** (joint), indépendant du compilateur : `python3 verifier_decoupage.py <expander-expressions.adb du lot 55> src/expander`.
  - Il retrouve tels quels, d'un seul tenant, les 65 corps qu'il reconnaît (indentation « procedure » à 2 blancs) et liste les qualifications ajoutées.
  - Il vérifie aussi que **chaque ligne non blanche** de l'ancien corps, hors tête, se retrouve dans les nouveaux fichiers (8 317 lignes, 0 manquante).
- **Code généré inchangé :**
  - les sources du lot 56, compilées par le T1 du lot 55 et par celui du lot 56, donnent le même T2, octet pour octet (9 701 312 octets), et les mêmes 87 `.FINC` ;
  - sur l'ACVC, les **23 293 `.FINC`** produits (bases comprises) sont identiques entre les deux compilateurs ;
  - verdicts identiques : 979 / 979 sur T1. La campagne T2 a été faite sur le lot 57, qui ne change pas non plus le code généré : 979, mêmes verdicts que le lot 55 test par test.
- Point fixe T2 = T3 atteint ; 96 témoins avec T1 et T2.

## Tailles

| Fichier (`src/expander/`) | Lignes |
|---|---|
| `expander-expressions.adb` (noyau, spécifications, points d'entrée) | 2 040 |
| `expander-expressions-agregats.adb` | 1 277 |
| `expander-expressions-agregats-code_array_aggregate.adb` | 1 356 |
| `expander-expressions-agregats-code_array_aggregate_operand.adb` | 761 |
| `expander-expressions-conversions.adb` | 1 117 |
| `expander-expressions-composites.adb` | 886 |
| `expander-expressions-composites-code_record_equality.adb` (déplacé) | 857 |
| `expander-expressions-controles.adb` | 790 |
| `expander-expressions-appels.adb` | 776 |
| `expander-expressions-allocateurs.adb` | 648 |
| `expander-expressions-fixes.adb` | 329 |
| `expander-expressions-attributs.adb`, `-code_indexed.adb` (inchangés) | 1 864, 887 |

Le noyau compte 1 590 lignes de corps. Le reste du fichier : la tête (organisation, spécifications internes, souches, environ 180 lignes) et les 19 points d'entrée (environ 165 lignes).

## `expander-expressions.adb` : la tête, écrite à la main

À lire en premier : elle présente l'organisation. Elle remplace les lignes 20 à 66 du lot 55. Ce qui en sort :
- les variables des agrégats (lignes 22 à 41) passent dans le corps d'`AGREGATS` ;
- `DEUX_PUISSANCE_62` (ligne 20) passe dans `FIXES` ;
- la souche de `CODE_RECORD_EQUALITY` passe dans `COMPOSITES`.

```ada

	--=====================================================================--
	--  Organisation (remaniement du 29 novembre 2026)                     --
	--                                                                     --
	--  Ce corps garde le NOYAU des expressions : aiguillage (CODE_EXP,    --
	--  CODE_NAME, CODE_EXP_EXP), noms (identificateurs, selection,        --
	--  tranche, .ALL), adresses, litteraux, formes de court-circuit.      --
	--  Le reste est reparti en paquetages internes a corps SEPARES, par   --
	--  categorie d'expressions ; chacun ne montre que sa specification :  --
	--                                                                     --
	--    ATTRIBUTS     attributs                                          --
	--    FIXES         arithmetique et valeurs statiques des types fixes  --
	--    CONTROLES     bornes discretes, controles, discriminants elabores--
	--    AGREGATS      agregats tableaux et records (etat encapsule)      --
	--    COMPOSITES    operandes et operateurs composites, copies         --
	--    CONVERSIONS   conversions, qualifications, appartenance          --
	--    APPELS        appels de fonctions et operateurs                  --
	--    ALLOCATEURS   allocateurs                                        --
	--                                                                     --
	--  plus CODE_INDEXED en sous-unite.  Les sous-programmes de la        --
	--  specification d'EXPRESSIONS portes par un paquetage interne y      --
	--  sont repris par un point d'entree d'une instruction (voir plus     --
	--  bas).  Toutes les specifications precedent les souches : chaque    --
	--  sous-unite voit les autres.                                        --
	--=====================================================================--


	-- Outils de tableaux du noyau, employes aussi par les sous-unites.
  function  PREFIXE_ACCES_TABLEAU	( NAME :TREE; IMPLICITE :BOOLEAN := TRUE )	return TREE;
  procedure CHAMP_EN_TETE		( N :LABEL_TYPE; ARR :TREE; CHAMP :STRING );
  function  CODE_INFO_ACCES		( ACC_EXP :TREE )				return LABEL_TYPE;
  function  COMP_SIZE_BITS		( T :TREE )					return INTEGER;		--| lot 53 : visible de CODE_INDEXED

			---------
  package			ATTRIBUTS
			---------
  is

    procedure CODE_ATTRIBUTE		( ATTRIBUTE :TREE );

  end	ATTRIBUTS;
	---------

			-----
  package			FIXES
			-----
  is

    procedure CODE_STATIC_FIXED_VALUE	( VALUE, FIXED_TYPE :TREE;  BORNE_DE_TYPE :BOOLEAN := FALSE );
    function  VALEUR_FIXE_STATIQUE	( EXP, FIXED_TYPE :TREE )		return TREE;
    procedure CODE_FIXED_MUL_DIV_CONVERSION ( CONVERSION : TREE );
    procedure EMIT_FIXED_RESCALE	( MULT, DIV : ENTIERS_EXACTS.ENTIER_EXACT );
    function  TERME_SMALL		( SMALL :TREE;  NUMERATEUR :BOOLEAN )	return ENTIERS_EXACTS.ENTIER_EXACT;

  end	FIXES;
	-----

			---------
  package			CONTROLES
			---------
  is

    procedure CODE_DISCRETE_RANGE_BOUND	( DISCRETE_RANGE :TREE; IS_LAST :BOOLEAN );
    procedure CODE_RANGE_CHECK		( TYPE_SPEC :TREE );
    procedure CODE_ZERO_DIVIDE_CHECK;
    procedure CODE_CONTROLE_TYPE_DE_BASE	( RES_TYPE :TREE;
					  EXCEPTION_LBL :STRING := "STANDARD.ne_raise_";
					  DISCRET :BOOLEAN := FALSE;
					  OCTETS_PERMIS :BOOLEAN := FALSE );
    procedure ELABORER_DISCRIMINANTS	( C :TREE );
    procedure CODE_VALEUR_DISCRIMINANT	( C, ACCES, DISCR_ID, EXP :TREE );

  end	CONTROLES;
	---------

			--------
  package			AGREGATS
			--------
  is

    procedure CODE_AGGREGATE		( AGGREGATE, TYPE_SPEC :TREE;
					  DST_SLICE_RANGE :TREE := TREE_VOID );
    procedure CODE_ARRAY_AGGREGATE_OPERAND	( AGG : TREE; ANON : STRING; CONTEXT_TYPE :TREE;
					  CONTRAINTE_APPLICABLE :BOOLEAN := FALSE );
    procedure CODE_AGREGAT_TABLEAU_DYNAMIQUE	( AGG, ARR_TYPE :TREE;  DATA_VAR, FST_VAR, LST_VAR, PAS_VAR :STRING );
    procedure CODE_VALEUR_COMPOSANT_DYNAMIQUE	( COMP_ID, VALEUR :TREE );
    procedure BORNES_CHOIX		( CH :TREE;  BAS, HAUT :out INTEGER;  OK :out BOOLEAN );
    function  NB_DIMENSIONS_DE		( T :TREE )		return NATURAL;

  end	AGREGATS;
	--------

			----------
  package			COMPOSITES
			----------
  is

    procedure CODE_ARRAY_OPERAND	( E : TREE; ANON : STRING; CONTEXT_TYPE :TREE;
					  CONTRAINTE_APPLICABLE :BOOLEAN := FALSE );
    procedure CODE_COMPOSITE_OPERATOR	( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE );
    procedure CODE_RECORD_EQUALITY	( OP_STR :STRING; PRM_1, PRM_2 :TREE; CONTEXT_TYPE :TREE;
					  A_CELL, B_CELL :STRING := "" );
    procedure CODE_DOUBLET_DYNAMIQUE	( SELECTED : TREE; ANON : STRING );
    procedure CODE_COPIE_RECORD_DYNAMIQUE	( SRC_EXP : TREE; REC_TYPE : TREE );
    procedure CODE_COPIE_TABLEAU	( SRC_EXP, ARR :TREE;  DST_D, DST_I :STRING );
    procedure CODE_AFFECTATION_EN_TETE	( DST_ALL, SRC_EXP :TREE );

  end	COMPOSITES;
	----------

			-----------
  package			CONVERSIONS
			-----------
  is

    procedure CODE_CONVERSION		( CONVERSION :TREE );
    procedure CONTROLE_CONVERSION_TABLEAU	( SRC_EXP, SRC_TYPE, TARGET_TYPE :TREE;
					  DOUBLET_GARANTI :BOOLEAN := FALSE );
    procedure CODE_QUALIFIED		( QUALIFIED :TREE );
    procedure CODE_RANGE_MEMBERSHIP	( RANGE_MEMBERSHIP :TREE );
    procedure CODE_TYPE_MEMBERSHIP	( TYPE_MEMBERSHIP :TREE );

  end	CONVERSIONS;
	-----------

			------
  package			APPELS
			------
  is

    procedure CODE_FUNCTION_CALL	( FUNCTION_CALL :TREE );
    procedure PREPARE_FUNCTION_RESULT_PLACE	( FUNC_DEF, CALL_NODE :TREE );

  end	APPELS;
	------

			-----------
  package			ALLOCATEURS
			-----------
  is

    procedure CODE_QUALIFIED_ALLOCATOR	( QUALIFIED_ALLOCATOR :TREE );
    procedure CODE_SUBTYPE_ALLOCATOR	( SUBTYPE_ALLOCATOR :TREE );

  end	ALLOCATEURS;
	-----------


  package	body ATTRIBUTS	is separate;
  package	body FIXES	is separate;
  package	body CONTROLES	is separate;
  package	body AGREGATS	is separate;
  package	body COMPOSITES	is separate;
  package	body CONVERSIONS	is separate;
  package	body APPELS	is separate;
  package	body ALLOCATEURS	is separate;

  procedure CODE_INDEXED		( INDEXED :TREE ) is separate;

```

Suivent les 19 **points d'entrée**, d'une instruction chacun, par paquetage (voir le fichier) :
- FIXES : `CODE_STATIC_FIXED_VALUE`, `VALEUR_FIXE_STATIQUE` ;
- CONTROLES : `CODE_DISCRETE_RANGE_BOUND`, `CODE_RANGE_CHECK`, `CODE_ZERO_DIVIDE_CHECK`, `CODE_CONTROLE_TYPE_DE_BASE`, `ELABORER_DISCRIMINANTS`, `CODE_VALEUR_DISCRIMINANT` ;
- AGREGATS : `CODE_AGGREGATE`, `CODE_AGREGAT_TABLEAU_DYNAMIQUE`, `CODE_VALEUR_COMPOSANT_DYNAMIQUE`, `BORNES_CHOIX` ;
- COMPOSITES : `CODE_ARRAY_OPERAND`, `CODE_RECORD_EQUALITY`, `CODE_DOUBLET_DYNAMIQUE`, `CODE_COPIE_RECORD_DYNAMIQUE`, `CODE_COPIE_TABLEAU`, `CODE_AFFECTATION_EN_TETE` ;
- CONVERSIONS : `CONTROLE_CONVERSION_TABLEAU`.

Puis le noyau, dans l'ordre d'origine.

## Chaque paquetage interne

En tête :
- le cartouche SPDX, `with TEXT_IO; use TEXT_IO;` et `separate ( EXPANDER.EXPRESSIONS )` ;
- `package body X is`, deux ou trois lignes qui présentent la catégorie, puis `package CODI renames EXPANDER.UTILS; use CODI;`, comme `ATTRIBUTS`.

Puis l'état propre au paquetage, ses souches, et les corps dans l'ordre d'origine :
- `AGREGATS` : les variables des agrégats (encapsulées : invisibles hors du paquetage), puis les souches de ses deux sous-unités, qui voient ces variables ;
- `FIXES` : `DEUX_PUISSANCE_62` ;
- `COMPOSITES` : la souche de `CODE_RECORD_EQUALITY`.

## Qualifications ajoutées (sortie de `verifier_decoupage.py`)

| Dans | Appel qualifié |
|---|---|
| `CODE_ARRAY_OPERAND` | `AGREGATS.CODE_ARRAY_AGGREGATE_OPERAND` |
| `CODE_CONVERSION` | `FIXES.CODE_FIXED_MUL_DIV_CONVERSION`, `FIXES.EMIT_FIXED_RESCALE`, `FIXES.TERME_SMALL` |
| `CODE_EXP_EXP` | `ALLOCATEURS.CODE_QUALIFIED_ALLOCATOR`, `ALLOCATEURS.CODE_SUBTYPE_ALLOCATOR`, `CONVERSIONS.CODE_CONVERSION`, `CONVERSIONS.CODE_QUALIFIED`, `CONVERSIONS.CODE_RANGE_MEMBERSHIP`, `CONVERSIONS.CODE_TYPE_MEMBERSHIP` |
| `CODE_FUNCTION_CALL` | `COMPOSITES.CODE_COMPOSITE_OPERATOR` |
| `CODE_NAME` | `APPELS.CODE_FUNCTION_CALL` |
| `CODE_QUALIFIED` | `AGREGATS.CODE_ARRAY_AGGREGATE_OPERAND`, `AGREGATS.NB_DIMENSIONS_DE` |
| `CODE_SELECTED` | `APPELS.PREPARE_FUNCTION_RESULT_PLACE` |

## `expander.adb` et `comp_TLALOC`

```diff
diff --git a/bin/comp_TLALOC b/bin/comp_TLALOC
index 3f589724..e611044c 100755
--- a/bin/comp_TLALOC
+++ b/bin/comp_TLALOC
@@ -90,8 +90,17 @@ fi
 
 ./$AdaC ../src/expander/expander-expressions.adb
 ./$AdaC ../src/expander/expander-expressions-attributs.adb
+./$AdaC ../src/expander/expander-expressions-fixes.adb
+./$AdaC ../src/expander/expander-expressions-controles.adb
+./$AdaC ../src/expander/expander-expressions-agregats.adb
+./$AdaC ../src/expander/expander-expressions-agregats-code_array_aggregate.adb
+./$AdaC ../src/expander/expander-expressions-agregats-code_array_aggregate_operand.adb
+./$AdaC ../src/expander/expander-expressions-composites.adb
+./$AdaC ../src/expander/expander-expressions-composites-code_record_equality.adb
+./$AdaC ../src/expander/expander-expressions-conversions.adb
+./$AdaC ../src/expander/expander-expressions-appels.adb
+./$AdaC ../src/expander/expander-expressions-allocateurs.adb
 ./$AdaC ../src/expander/expander-expressions-code_indexed.adb
-./$AdaC ../src/expander/expander-expressions-code_record_equality.adb
 
 ./$AdaC ../src/expander/expander-declarations.adb
 ./$AdaC ../src/expander/expander-declarations-types_decls.adb
diff --git a/src/expander/expander.adb b/src/expander/expander.adb
index 16280600..4216775b 100644
--- a/src/expander/expander.adb
+++ b/src/expander/expander.adb
@@ -354,18 +354,12 @@ is
     procedure CODE_USED_OBJECT_ID	( USED_OBJECT_ID	:TREE );
     procedure CODE_ALL		( ADA_ALL		:TREE );
 
-    procedure CODE_FUNCTION_CALL	( FUNCTION_CALL	:TREE );
-    procedure CODE_QUALIFIED_ALLOCATOR  ( QUALIFIED_ALLOCATOR:TREE );
-    procedure CODE_SUBTYPE_ALLOCATOR	( SUBTYPE_ALLOCATOR :TREE );
-
     procedure CODE_NUMERIC_LITERAL	( NUMERIC_LITERAL	:TREE );
     procedure CODE_NULL_ACCESS	( NULL_ACCESS	:TREE );
     procedure CODE_SHORT_CIRCUIT	( SHORT_CIRCUIT	:TREE );
     procedure CODE_PARENTHESIZED	( PARENTHESIZED :TREE );
-    procedure CODE_CONVERSION		( CONVERSION	:TREE );
-    procedure CODE_QUALIFIED		( QUALIFIED	:TREE );
-    procedure CODE_RANGE_MEMBERSHIP	( RANGE_MEMBERSHIP  :TREE );
-    procedure CODE_TYPE_MEMBERSHIP	( TYPE_MEMBERSHIP	:TREE );
+												--| appels, allocateurs, conversions, qualifications,
+												--| appartenance : paquetages internes du corps
 
     procedure CODE_VC_ID		( VC_ID		:TREE );
 
```

## Table d'origine

| Sous-programme | Lignes au lot 55 | Fichier (`expander-expressions…`) |
|---|---|---|
| `CODE_EXP` | 69–82 | noyau (`expander-expressions.adb`) |
| `CODE_NAME` | 87–219 | noyau (`expander-expressions.adb`) |
| `CODE_EXP_EXP` | 224–361 | noyau (`expander-expressions.adb`) |
| `CODE_USED_OP` | 366–374 | noyau (`expander-expressions.adb`) |
| `CODE_USED_NAME_ID` | 379–419 | noyau (`expander-expressions.adb`) |
| `CODE_USED_CHAR` | 424–429 | noyau (`expander-expressions.adb`) |
| `CODE_USED_OBJECT_ID` | 434–525 | noyau (`expander-expressions.adb`) |
| `PREFIXE_ACCES_TABLEAU` | 536–556 | noyau (`expander-expressions.adb`) |
| `CODE_INFO_ACCES` | 561–580 | noyau (`expander-expressions.adb`) |
| `CHAMP_EN_TETE` | 585–597 | noyau (`expander-expressions.adb`) |
| `CODE_ALL` | 602–616 | noyau (`expander-expressions.adb`) |
| `COMP_SIZE_BITS` | 621–665 | noyau (`expander-expressions.adb`) |
| `CODE_SLICE` | 670–939 | noyau (`expander-expressions.adb`) |
| `PREPARE_ARRAY_RESULT_PLACE` | 944–990 | `-appels.adb` |
| `PREPARE_FUNCTION_RESULT_PLACE` | 995–1130 | `-appels.adb` |
| `CODE_SELECTED` | 1135–1497 | noyau (`expander-expressions.adb`) |
| `CODE_OBJECT_ADDRESS` | 1502–1575 | noyau (`expander-expressions.adb`) |
| `CODE_COMPOSITE_DATA_ADDRESS` | 1580–1625 | noyau (`expander-expressions.adb`) |
| `IS_GENERIC_FORMAL_TYPE` | 1630–1658 | noyau (`expander-expressions.adb`) |
| `IS_GENERIC_FORMAL_OBJECT` | 1663–1705 | noyau (`expander-expressions.adb`) |
| `IS_GENERIC_FORMAL_SUBPROGRAM` | 1710–1733 | noyau (`expander-expressions.adb`) |
| `VALEUR_FIXE_STATIQUE` | 1738–1763 | `-fixes.adb` |
| `CODE_STATIC_FIXED_VALUE` | 1768–1796 | `-fixes.adb` |
| `CODE_ARRAY_AGGREGATE_OPERAND` | 1801–2548 | `-agregats-code_array_aggregate_operand.adb` |
| `CODE_DOUBLET_DYNAMIQUE` | 2553–2569 | `-composites.adb` |
| `CODE_COPIE_RECORD_DYNAMIQUE` | 2574–2639 | `-composites.adb` |
| `CODE_AFFECTATION_EN_TETE` | 2644–2703 | `-composites.adb` |
| `CODE_COPIE_TABLEAU` | 2708–2790 | `-composites.adb` |
| `CODE_ARRAY_OPERAND` | 2795–3076 | `-composites.adb` |
| `CODE_COMPOSITE_OPERATOR` | 3081–3402 | `-composites.adb` |
| `BORNES_CHOIX` | 3407–3490 | `-agregats.adb` |
| `CODE_CONTROLE_TYPE_DE_BASE` | 3497–3592 | `-controles.adb` |
| `CODE_FUNCTION_CALL` | 3597–4150 | `-appels.adb` |
| `COMPATIBILITE_INDICES` | 4155–4200 | `-allocateurs.adb` |
| `ECRIRE_EN_TETE` | 4205–4219 | `-allocateurs.adb` |
| `ALLOUER_EN_TETE_CONTRAINT` | 4224–4297 | `-allocateurs.adb` |
| `ALLOUER_EN_TETE_COPIE` | 4302–4395 | `-allocateurs.adb` |
| `ALLOUER_CONTRAINT_COPIE` | 4400–4463 | `-allocateurs.adb` |
| `CODE_QUALIFIED_ALLOCATOR` | 4468–4606 | `-allocateurs.adb` |
| `CODE_SUBTYPE_ALLOCATOR` | 4611–4772 | `-allocateurs.adb` |
| `NB_DIMENSIONS_DE` | 4780–4792 | `-agregats.adb` |
| `CODE_AGREGAT_TABLEAU_DYNAMIQUE` | 4797–5120 | `-agregats.adb` |
| `CODE_ARRAY_AGGREGATE` | 5125–6468 | `-agregats-code_array_aggregate.adb` |
| `CODE_AGGREGATE` | 6473–7119 | `-agregats.adb` |
| `CODE_STRING_LITERAL` | 7124–7135 | noyau (`expander-expressions.adb`) |
| `CODE_NUMERIC_LITERAL` | 7140–7198 | noyau (`expander-expressions.adb`) |
| `CODE_NULL_ACCESS` | 7203–7207 | noyau (`expander-expressions.adb`) |
| `CODE_SHORT_CIRCUIT` | 7212–7241 | noyau (`expander-expressions.adb`) |
| `CODE_PARENTHESIZED` | 7246–7251 | noyau (`expander-expressions.adb`) |
| `TERME_SMALL` | 7256–7265 | `-fixes.adb` |
| `EMIT_DIVISEUR_EXACT` | 7268–7290 | `-fixes.adb` |
| `EMIT_FIXED_RESCALE` | 7293–7322 | `-fixes.adb` |
| `CODE_FIXED_MUL_DIV_CONVERSION` | 7325–7488 | `-fixes.adb` |
| `CONTROLE_CONVERSION_TABLEAU` | 7493–7758 | `-conversions.adb` |
| `CODE_CONVERSION` | 7763–8102 | `-conversions.adb` |
| `CODE_ARRAY_AGGREGATE_DYNAMIC` | 8107–8197 | `-agregats.adb` |
| `CODE_QUALIFIED` | 8202–8442 | `-conversions.adb` |
| `CODE_RANGE_MEMBERSHIP` | 8447–8470 | `-conversions.adb` |
| `CODE_SCALAR_SUBTYPE_BOUND` | 8475–8492 | `-conversions.adb` |
| `TEST_DISCRIMINANTS` | 8497–8525 | `-conversions.adb` |
| `TEST_BORNES` | 8530–8561 | `-conversions.adb` |
| `CODE_TYPE_MEMBERSHIP` | 8566–8674 | `-conversions.adb` |
| `CODE_VC_ID` | 8679–8758 | noyau (`expander-expressions.adb`) |
| `CODE_DISCRETE_RANGE_BOUND` | 8762–9037 | `-controles.adb` |
| `CODE_VALEUR_COMPOSANT_DYNAMIQUE` | 9042–9077 | `-agregats.adb` |
| `EST_STATIQUE` | 9092–9109 | `-controles.adb` |
| `PROPRIETAIRE` | 9114–9134 | `-controles.adb` |
| `ELABORER_DISCRIMINANTS` | 9139–9186 | `-controles.adb` |
| `CODE_VALEUR_DISCRIMINANT` | 9191–9244 | `-controles.adb` |
| `CODE_ACCESS_CONSTRAINT_CHECK` | 9249–9353 | `-controles.adb` |
| `CODE_RANGE_CHECK` | 9358–9439 | `-controles.adb` |
| `CODE_ZERO_DIVIDE_CHECK` | 9444–9459 | `-controles.adb` |
