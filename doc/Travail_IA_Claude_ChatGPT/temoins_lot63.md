# Témoins du lot 63 — copie des corps génériques (lot A)

Ajouté à `tests_TLALOC` (dans le patch) et à la liste de `tous_temoins.sh` (`… attr61 attr62 gencorps1`). Les **105 témoins** passent avec T1 et T2.

`gencorps1` : un corps générique qui contient les nœuds que la copie doit recopier — boucle nommée et `EXIT` nommé, étiquette et `GOTO` en avant, bloc, type record et sous-type locaux, agrégats, `CASE`, fonction locale, gestionnaire d'exception — et deux instances. Au lot 63, l'expanseur ne lit pas encore la copie (modèle partagé) : le témoin vérifie que la copie ne casse rien, et il gardera la copie sous contrôle quand les lots B et C la compileront.

Le cas « corps analysé après l'instanciation » n'est pas dans le témoin : le modèle partagé ne sait pas compiler une instance avant le corps de son générique (`<générique>_L0.elab` introuvable au CODE). Il est mesuré par la campagne (6 tests).

**Contrôle de copie** (mise au point) : passer `CONTROLE_COPIES` à `TRUE` en tête du corps de `GEN_SUBS` ; chaque copie affiche `!! COPIE GENERIQUE <nom> <n> NOEUDS, <f> FUITES`, et chaque fuite (nœud du corps d'origine, ou entité du générique non remplacée, atteint depuis la copie) est nommée. Sur la campagne T1 : 674 copies, 100 448 nœuds, une fuite (c67002c, `"/="` implicite d'un `"="` formel).

## gencorps1.ada

```ada
WITH REPORT; USE REPORT;
PROCEDURE GENCORPS1 IS
     -- LOT 63 : COPIE DES CORPS GENERIQUES PAR LE FRONTAL. LE CORPS
     -- CONTIENT LES NOEUDS QUE LA COPIE DOIT RECOPIER (BOUCLE NOMMEE,
     -- ETIQUETTE ET GOTO EN AVANT, BLOC, TYPE ET SOUS-TYPE LOCAUX,
     -- AGREGAT, CASE, FONCTION LOCALE, GESTIONNAIRE) ; DEUX INSTANCES.
     -- L'EXPANSEUR NE VOIT PAS ENCORE LA COPIE (LOT 63) : LE TEMOIN
     -- GARDE LA COPIE SOUS CONTROLE QUAND LES LOTS SUIVANTS LA COMPILERONT.
     TYPE MF IS DIGITS 5;
     TYPE LF IS DIGITS 8;

     GENERIC
          TYPE T IS DIGITS <>;
     FUNCTION ECHELLE (X : T; N : INTEGER) RETURN T;

     FUNCTION ECHELLE (X : T; N : INTEGER) RETURN T IS
          TYPE PAIRE IS RECORD
               A, B : INTEGER;
          END RECORD;
          SUBTYPE PETIT IS INTEGER RANGE 0 .. 10;
          P : PAIRE := (A => 0, B => 1);
          K : PETIT := 0;
          R : T := 0.0;
          FUNCTION DOUBLE (I : INTEGER) RETURN INTEGER IS
          BEGIN
               RETURN I + I;
          END DOUBLE;
     BEGIN
          IF N < 0 THEN
               GOTO FIN;
          END IF;
          COMPTE :
          LOOP
               EXIT COMPTE WHEN K >= N;
               K := K + 1;
               P := (A => P.A + 1, B => DOUBLE (P.B));
          END LOOP COMPTE;
          DECLARE
               M : INTEGER := P.A;
          BEGIN
               CASE M IS
                    WHEN 0      => R := 0.0;
                    WHEN 1 .. 5 => R := X * T (P.B);
                    WHEN OTHERS => R := X;
               END CASE;
          END;
          RETURN R;
     <<FIN>>
          RETURN -X;
     EXCEPTION
          WHEN CONSTRAINT_ERROR =>
               RETURN X;
     END ECHELLE;

     FUNCTION E1 IS NEW ECHELLE (MF);
     FUNCTION E2 IS NEW ECHELLE (LF);


BEGIN
     TEST ("GENCORPS1", "COPIE DES CORPS GENERIQUES (LOT 63)");
     IF E1 (1.5, 2) /= 6.0 OR E2 (0.25, 3) /= 2.0 OR E1 (1.5, -1) /= -1.5
          OR E2 (2.0, 11) /= 2.0 OR E1 (3.0, 0) /= 0.0 THEN
          FAILED ("ECHELLE");
     END IF;
     RESULT;
END GENCORPS1;
```
