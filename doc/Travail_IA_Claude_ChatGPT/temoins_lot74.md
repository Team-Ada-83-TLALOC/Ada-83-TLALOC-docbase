# Témoins du lot 74 : agrégat en paramètre effectif

Le patch verse un témoin nouveau dans `tests_TLALOC/` : **`agract1.ada`**.

| Partie | Vérification |
|---|---|
| `P.Y := IDENT (TAB'(OTHERS => 3))` dans le corps d'un paquetage local | les 10 composants valent 3 (avant : le dernier valait 32767) |
| `R := ID ((1, …, 10))`, record de 10 entiers | record rendu intact |
| tableau de 10 entiers affecté par agrégat | dernier composant juste |
| boucle de 10 000 appels `SOMME ((OTHERS => K MOD 7))`, agrégat de 100 entiers | somme 59 996 ; une variable voisine (`TEMOIN`) intacte |

Résultats :

- `agract1` passe avec T1 et T2 du lot 74, et échoue avec le compilateur du lot 73.
- Les 135 témoins passent avec T1 et T2 : la liste du lot 73, plus `agract1`.

La liste de `tous_temoins.sh` se termine par `… adrgen1 vstat1 agract1 $EXTRA`.
