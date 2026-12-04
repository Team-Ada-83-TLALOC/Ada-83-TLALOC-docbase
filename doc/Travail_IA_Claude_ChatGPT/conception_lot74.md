# Lot 74 : espace de données d'un agrégat en paramètre effectif

*Courte note de correction. Le lot reprend la piste du § 7.2 de `conception_lot73.md`, que l'utilisateur a acceptée (« D'accord allons-y »).*

## 1. Le défaut

cd5003c et cd5003f échouaient sur `TEST_VAR := IDENT (ATYPE'(OTHERS => 3))` : le dernier composant revenait faux (32764, 32767). Un essai de 15 lignes le reproduit, sans clause d'adresse (`retarr1`) : une fonction d'un corps de paquetage local reçoit un agrégat et le rend.

La cause n'est pas dans le retour, mais dans le **passage de l'agrégat** (`INVERSE_RECURSE_ON_PARAMETERS`, branche des agrégats vers un formel tableau contraint ou record statique). L'espace des données y était réservé par :

```
VAR <anon>__dat, <T>.SIZ__
```

Or `SIZ__` est une **cellule** du patron (`VAR SIZ__, D`, remplie à l'élaboration du type). Le symbole `<T>.SIZ__` vaut donc son déplacement dans le cadre de la déclaration, pas une taille.

- La réserve était arbitraire : quelques octets pour un type déclaré tôt dans un sous-programme.
- L'agrégat débordait sur les variables voisines du cadre.
- Le mal dépendait de la position du type dans son cadre. Selon cette position, un essai voisin passait (`adr1`) ou corrompait une donnée sans bruit. Un essai en boucle (`boucle1`, un million d'appels) calculait une somme fausse (857 143 au lieu de 857 144).

Les records passaient par la même forme. TLALOC en emploie 31 dans son propre code (`TREE`, `SEQ_TYPE`, `UDIGIT_PAIR_TYPE`) ; la réserve se trouvait suffire par chance.

## 2. Correction

Elle suit les règles déjà en usage ailleurs pour le même besoin :

| Type de l'agrégat | Espace des données |
|---|---|
| record statique | `VAR <anon>__dat, <base>.size` (constante du patron du record), comme les autres temporaires de record (`CODE_RECORD_EQUALITY`, conversions, `__CRD`) |
| tableau contraint | `LD lvl, <T>.SIZ__ ; LI 8 ; DIV ; CO_VAR`, comme `COVAR_ALLOCATE` pour une variable tableau |

L'agrégat s'écrit à l'adresse rangée dans `_disp` (`LA lvl, <anon>_disp`). Le record dynamique (option B) et le formel non contraint gardent leurs branches.

**Co-pile.** Dans une boucle, chaque appel réserve son espace sur la co-pile, comme le fait déjà la place du résultat d'une fonction tableau (contrat d'évasion n° 147 : rendue à la sortie du cadre). Un million d'appels avec un agrégat de 100 entiers passent.

## 3. Mesures

- **T1 et T2 : 1 375 → 1 377 PASSED** (cd5003c, cd5003f), 0 perdu. Campagnes `camp_74a` (T1) et `camp_74t2` (T2).
- Les 135 témoins passent avec T1 et T2, dont `agract1`, nouveau. `agract1` échoue avec le compilateur du lot 73.
- Point fixe T2 = T3 : 10 009 312 octets.
- `T_a` (10 009 344) ≠ T2t ; `T_b` = T2t. **Expliqué** : les 31 agrégats records de TLALOC passés en paramètre reçoivent désormais `.size` au lieu de `.SIZ__` (et `LA _disp` au lieu de `LVA __dat`, même adresse). Ces deux différences sont les seules dans ses `.FINC`. TLALOC n'a aucun agrégat tableau dans ce cas.
- fasmg assemble TLALOC entier : 10 018 680 octets, 21 passes.

Pour ces 31 agrégats, TLALOC avait jusqu'ici une réserve de cadre fausse qui, par chance, ne débordait pas.
