# Témoins du lot 107

*7 décembre 2026. Lot 107 : série B, lexique (b2a), `case` (b54), visibilité (b83).*

`tous_temoins.sh` : **195 / 205** avec T1 (`C=camp_107l`) et avec T2 (`C=camp_107lt2`). Les dix témoins qui ne passent pas sont les mêmes qu'aux lots précédents (unités multiples, sans programme principal autonome).

## Nouveau témoin : `legal107.ada`

Témoin de non-régression : un programme légal que les contrôles neufs du frontal doivent accepter (il passe aussi avec le compilateur du lot 106 ; les illégalités sont couvertes par les tests B de l'ACVC eux-mêmes, 41 gagnés).

- littéraux basés avec `:` à la place de `#` (`16:FF:`, `16:F.8:E1`) et littéraux ordinaires ;
- étiquette `MARQUE` dans un bloc, homonyme d'une exception du corps englobant (l'étiquette est déclarée dans le bloc, LRM 5.1) ; `GOTO` dans le bloc ;
- mêmes noms d'étiquette et de boucle (`FIN`, `BOUCLE`) dans deux corps de procédure différents ;
- `case` sur un nombre nommé, avec `OTHERS` ;
- `case` sur un objet formel générique `in out`, avec `OTHERS`, dans une instance ;
- fonction `ROUGE` sans paramètre, homonyme d'un littéral du type dérivé `TEINTE` (littéral implicite, caché par la fonction).

Résultats : PASSED avec T1 et T2 des lots 106 et 107.
