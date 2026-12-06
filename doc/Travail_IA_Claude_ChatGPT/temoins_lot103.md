# Témoins du lot 103

*6 décembre 2026. Lot 103 : reprise après erreur de syntaxe, en vérification seule (`IDL.PAR_PHASE`).*

## Résultats

`tous_temoins.sh` : **192 / 202** avec T1 (`C=camp_103l`) et **192 / 202** avec T2 (`C=camp_103lt2`). Les dix sans verdict REPORT sont ceux des lots précédents. Aucun témoin n'est ajouté ni modifié.

Les témoins sont des programmes légaux : la reprise n'agit qu'après une erreur de syntaxe, et l'analyse d'un programme légal ne passe par aucune des branches neuves, hormis la copie de la pile à chaque borne. Les campagnes C, A et les témoins le confirment.

## Essai de reprise : `syn1.ada`

Programme illégal à quatre erreurs de syntaxe, dont une lexicale :

```ada
PROCEDURE SYN1 IS
     A : INTEGER := 1__0;             -- ERREUR LEXICALE
     B : INTEGER;
     C : INTEGER := ;                 -- EXPRESSION MANQUANTE
     PROCEDURE P (X : INTEGER) IS
     BEGIN
          IF X > 0 THEN
               B := X
          END IF;                     -- ";" MANQUANT
          B := 2;
     END P;
BEGIN
     B := 3 +;                        -- OPERANDE MANQUANT
     P (B);
END SYN1;
```

Sortie de T1, lot 103 (les quatre erreurs, aucune autre) :

```
2:       A : INTEGER := 1__0;             -- ERREUR LEXICALE
                        ^ col 21: ERREUR DE SYNTAXE - 1__0
4:       C : INTEGER := ;                 -- EXPRESSION MANQUANTE
                        ^ col 21: ERREUR DE SYNTAXE - ;
9:            END IF;                     -- ";" MANQUANT
              ^ col 11: ERREUR DE SYNTAXE - END
13:       B := 3 +;                        -- OPERANDE MANQUANT
                  ^ col 14: ERREUR DE SYNTAXE - ;
```

Au lot 102, seule la première était signalée.
