# Témoins du lot 101

*6 décembre 2026. Lot 101 : sous-types non contraints (LRM 3.6.1, 3.7.2), formels génériques (12.1), masquage dans une spécification (8.3), partie formelle et familles d'entrées (6.1, 9.5), types privés (7.4) ; deux défauts d'instance de l'expanseur.*

## Résultats

`tous_temoins.sh` : **191 / 201** avec T1 (`C=camp_101l`) et **191 / 201** avec T2 (`C=camp_101lt2`). Les dix sans verdict REPORT sont ceux des lots précédents (`array_test1…3`, `mini_sc`, `mini_u4u5`, `multiunit_test`, `retpkg1`, `sublvl_test`, `test_ren0`, `visel_test`).

## Témoins existants corrigés

Les contrôles neufs ont refusé cinq témoins des lots précédents. Les cinq refus sont justes : ces témoins n'étaient pas de l'Ada 83. Chaque correction garde ce que le témoin vérifie.

| Témoin | Ligne refusée | Règle | Correction |
|---|---|---|---|
| `aggchk1` | `X : TB := (A => IDENT_INT (0), R => 1)`, `TB` à discriminant sans défaut | 3.7.2 : variable d'un type à discriminants non contraint | `X : CONSTANT TB := …` (le CONSTRAINT_ERROR attendu vient de l'agrégat) |
| `attr62` | `M2 : M := M1`, `M3 : NM := NM (M1)`, `M` tableau non contraint | 3.6.1 : variable d'un tableau non contraint, même initialisée | `CONSTANT` (les deux objets ne sont que lus) |
| `bornes1` | `S : STRING := "ABC"` dans `P` | 3.6.1 | `S : STRING (1 .. 3) := "ABC"` (`S'FIRST = 1` vérifié comme avant) |
| `recdyn2` | `M : DEF := MK (IDENT_INT (4))`, `DEF` à discriminant sans défaut | 3.7.2 | `M : CONSTANT DEF := …` (seulement lu) |
| `legal99` | `TYPE FT IS ARRAY (1 .. 2) OF E` (formel) | 12.1 : l'index d'un formel tableau contraint est une marque de type | `SUBTYPE I2 IS INTEGER RANGE 1 .. 2`, `ARRAY (I2)` ; l'actuel `ACREC` aussi |

La permission d'initialiser une variable d'un sous-type non contraint vient de l'Ada 95. GNAT en mode `-gnat83` l'accepte, et TLALOC l'acceptait aussi jusqu'ici.

## Nouveau témoin : `legal101.ada`

Programme légal que les contrôles du lot 101 doivent accepter, et qui exerce les corrections de l'expanseur. Il passe avec le T1 du lot 101. Avec le T2 du lot 100, sa compilation échoue (`RETURN A (1)` d'un formel tableau contraint dans une instance).

- **Sous-types non contraints (3.6.1, 3.7.2).** `V : DREC` (discriminant par défaut, variable mutable), `K : CONSTANT TAB := (4, 5, 6)` (constante non contrainte), `W : DREC (3)`.
- **Partie formelle (6.1).** `E6 (T : INTEGER; X : LEGAL101.T := (T => 3); Y : INTEGER := T_VAR.T; Z : INTEGER := FUN (T => 3))` : le nom `T` du formel apparaît comme choix d'agrégat, sélecteur et nom d'association, ce qui reste permis.
- **Types privés (7.4.1).** `P1` complété par `NEW TAB3` (dérivé contraint), `P2` (limité) par un tableau contraint, `P3` à discriminant par défaut par un article conforme.
- **Formels génériques (12.1).** `GFORM` : formel privé à discriminant `PD (D : INTEGER)`, formel tableau contraint `FT IS ARRAY (I2) OF E`, objet `V0 : E` ; instancié avec `DREC`, `TAB3`, `ATAB`.
- **`T'CONSTRAINED` (7.4.2).** `PT'CONSTRAINED` instancié avec `CREC` (TRUE), `DREC` (FALSE), `INTEGER` (TRUE).
- **Résultat composant (expanseur).** `G1.PREMIER (((1, 2, 3), (4, 5, 6))) = (1, 2, 3)` : `RETURN A (1)` dans l'instance.
- **Homonymes (8.3).** `PROCEDURE HP` et le composant `HOM.R.HP`, `FUNCTION HF (I : INTEGER := HOM.RV.HP)` et `HOM.HF` employé dans le corps de `HF` : le masquage ne vaut que dans la spécification, et pour le seul désignateur.

Le témoin écrit d'abord comportait deux formes refusées :
- `HOM.R'(HP => 2).HP` : une expression qualifiée n'est pas un nom en Ada 83, on ne sélectionne pas un composant dessus (erreur de syntaxe juste) ; le témoin emploie la constante `HOM.RV` ;
- une tâche à famille d'entrées : le tasking est hors périmètre de l'expanseur (TROU `CODE_TASK_DECL`), la partie a été retirée.

`TYPE P1 IS NEW CREC` (privé complété par un dérivé d'article contraint) fait planter l'expanseur (`conception_lot101.md` § 7) ; le témoin emploie `NEW TAB3`.

## legal101.ada

```ada
-- LEGAL101 : lot 101.
--   Programme legal que les controles ajoutes au lot 101 doivent accepter,
--   et qui exerce les corrections du lot :
--   sous-types non contraints (LRM 3.6.1, 3.7.2) : variable d'un type a
--   discriminants par defaut, constante d'un tableau non contraint ;
--   formels generiques (12.1) : prive a discriminants, tableau contraint
--   indexe par une marque de type, objet IN d'un type non limite ;
--   visibilite (8.3) : homonymes visibles hors de la specification d'un
--   sous-programme, d'une entree, d'une instanciation ; formels d'une partie
--   formelle nommes ailleurs (selection, choix d'agregat, association) ;
--   types prives (7.4.1) : completes dans la partie privee, par un type
--   contraint ; expanseur : P'CONSTRAINED d'un formel prive instancie par un
--   article a discriminant par defaut (FALSE), RETURN A (1) d'un formel
--   tableau contraint a composant formel.
WITH REPORT; USE REPORT;
PROCEDURE LEGAL101 IS

     TYPE TAB IS ARRAY (INTEGER RANGE <>) OF INTEGER;
     SUBTYPE TAB3 IS TAB (1 .. 3);
     SUBTYPE I2 IS INTEGER RANGE 1 .. 2;
     TYPE ATAB IS ARRAY (I2) OF TAB3;
     TYPE DREC (D : INTEGER := 1) IS
          RECORD
               C : INTEGER := 0;
          END RECORD;
     SUBTYPE CREC IS DREC (2);

     V : DREC;                                    -- DISCRIMINANT PAR DEFAUT
     K : CONSTANT TAB := (4, 5, 6);               -- CONSTANTE NON CONTRAINTE
     W : DREC (3);

     TYPE T IS
          RECORD
               T : INTEGER;
          END RECORD;
     T_VAR : T := (T => 1);

     FUNCTION FUN (T : INTEGER) RETURN INTEGER IS
     BEGIN
          RETURN T + 1;
     END FUN;

     PROCEDURE E6 (T : INTEGER;
                   X : LEGAL101.T := (T => 3);
                   Y : INTEGER := T_VAR.T;
                   Z : INTEGER := FUN (T => 3)) IS
     BEGIN
          IF X.T /= 3 OR Y /= 1 OR Z /= 4 OR T /= 9 THEN
               FAILED ("PARTIE FORMELLE");
          END IF;
     END E6;

     PACKAGE PRIV IS
          TYPE P1 IS PRIVATE;
          TYPE P2 IS LIMITED PRIVATE;
          TYPE P3 (D : INTEGER := 2) IS PRIVATE;
          FUNCTION VAL (X : P1) RETURN INTEGER;
          FUNCTION MK RETURN P1;
     PRIVATE
          TYPE P1 IS NEW TAB3;                    -- DERIVE CONTRAINT
          TYPE P2 IS ARRAY (I2) OF INTEGER;
          TYPE P3 (D : INTEGER := 2) IS
               RECORD
                    C : INTEGER := 7;
               END RECORD;
     END PRIV;

     PACKAGE BODY PRIV IS
          FUNCTION VAL (X : P1) RETURN INTEGER IS
          BEGIN
               RETURN X'LAST;
          END VAL;
          FUNCTION MK RETURN P1 IS
               R : P1 := (OTHERS => 0);
          BEGIN
               RETURN R;
          END MK;
     END PRIV;

     GENERIC
          TYPE PD (D : INTEGER) IS PRIVATE;
          TYPE E IS PRIVATE;
          TYPE FT IS ARRAY (I2) OF E;
          V0 : E;
     PACKAGE GFORM IS
          FUNCTION PREMIER (A : FT) RETURN E;
          X : E := V0;
     END GFORM;

     PACKAGE BODY GFORM IS
          FUNCTION PREMIER (A : FT) RETURN E IS
          BEGIN
               RETURN A (1);
          END PREMIER;
     END GFORM;

     GENERIC
          TYPE PT IS PRIVATE;
     FUNCTION CST RETURN BOOLEAN;

     FUNCTION CST RETURN BOOLEAN IS
     BEGIN
          RETURN PT'CONSTRAINED;
     END CST;

     PACKAGE G1 IS NEW GFORM (DREC, TAB3, ATAB, (7, 8, 9));
     FUNCTION C1 IS NEW CST (CREC);
     FUNCTION C2 IS NEW CST (DREC);
     FUNCTION C3 IS NEW CST (INTEGER);

     PACKAGE HOM IS
          TYPE R IS
               RECORD
                    HP : INTEGER;
               END RECORD;
          HF : INTEGER := 5;
          RV : CONSTANT R := (HP => 2);
     END HOM;

     PROCEDURE HP (I : INTEGER) IS                -- HOM.HP N'EST PAS EN CAUSE
     BEGIN
          NULL;
     END HP;

     FUNCTION HF (I : INTEGER := HOM.RV.HP) RETURN INTEGER IS
     BEGIN
          RETURN I + HOM.HF;                      -- HORS DE LA SPECIFICATION
     END HF;

BEGIN
     TEST ("LEGAL101", "SOUS-TYPES NON CONTRAINTS, FORMELS GENERIQUES, " &
                       "VISIBILITE, TYPES PRIVES (LOT 101)");

     V := (D => 4, C => 1);
     IF V.D /= 4 OR K'LAST - K'FIRST /= 2 OR W.D /= 3 THEN
          FAILED ("OBJETS");
     END IF;

     E6 (9);

     IF PRIV.VAL (PRIV.MK) /= 3 THEN
          FAILED ("PRIVE COMPLETE PAR UN DERIVE CONTRAINT");
     END IF;

     IF G1.PREMIER (((1, 2, 3), (4, 5, 6))) /= (1, 2, 3) OR G1.X (2) /= 8 THEN
          FAILED ("FORMEL TABLEAU CONTRAINT");
     END IF;

     IF NOT C1 THEN FAILED ("CREC'CONSTRAINED"); END IF;
     IF C2 THEN FAILED ("DREC'CONSTRAINED"); END IF;
     IF NOT C3 THEN FAILED ("INTEGER'CONSTRAINED"); END IF;

     HP (1);
     IF HF /= 7 THEN
          FAILED ("HOMONYMES");
     END IF;

     RESULT;
END LEGAL101;
```
