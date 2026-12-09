# Conversion de type en paramètre effectif `out` / `in out` (LRM 6.4.1)

*9 décembre 2026. Suite de `conception_copie_parametres.md` (lot 17), qui laissait ouverts « les actuels
convertis (`T (V)` scalaires) ». Tests : `c64103a`, `c64103b`, `c95084a`.*

## 1. Constat

```ada
procedure P ( X : in out LG_INT );
P( LG_INT( SMALL ) );						-- SMALL d'un autre type entier
```

L'appelé reçoit une adresse (`LIQ 2, -X_ofs`). L'appelant empilait la **valeur** convertie : l'appelé
déréférençait cette valeur, d'où le signal 11. Le cas des sous-types d'une même base (lot 89) et celui des
accès étaient déjà traités, en ramenant `T (V)` à `V`. Restait la conversion entre types scalaires distincts :
deux types entiers, entier et réel, flottant et fixe.

## 2. Solution : le mécanisme de copie du lot 17, avec une conversion à l'aller et une au retour

Rien de nouveau dans le principe : la cellule `__CP<n>` (au type du formel) et la cellule `__CA<n>` (adresse de
`V`) existent déjà pour les scalaires passés par copie. On reconnaît `T (V)` quand le formel et `V` sont
scalaires et que `V` est un nom que la copie sait traiter (`COPIE_PAR_VALEUR`). On note alors le type de `V`
(`V_TYPE`) et on ramène l'actuel à `V`, comme le fait le lot 89.

| Moment | Émission |
|---|---|
| avant l'appel, `in out` | valeur de `V` lue par `__CA<n>`, convertie vers le type du formel, contrôlée contre le sous-type du formel, rangée dans `__CP<n>` |
| avant l'appel, `out` | `V` n'est pas lu ; `__CP<n>` reste indéfinie |
| appel | adresse de `__CP<n>` |
| retour normal | `__CP<n>` lue, convertie vers le type de `V`, contrôlée contre le sous-type de `V`, rangée à l'adresse gardée dans `__CA<n>`, à la taille de `V` |
| retour par exception | rien : `V` est intact |

Le nom `V` n'est évalué qu'une fois (son adresse, avant l'appel).

En mode `out`, ne pas lire `V` est voulu : sa valeur peut ne pas être convertible (un flottant de 1.0E30 vers
un entier), et le LRM ne demande aucune copie à l'aller pour un scalaire.

## 3. `CONVERTIR_SCALAIRE`

La recopie au retour demande une conversion du type du formel vers celui de `V`, pour laquelle l'arbre n'a pas
de nœud. `CODE_CONVERSION` ne savait convertir qu'à partir d'un nœud `DN_CONVERSION`.

Ses trois alternatives scalaires (cible entière ou énumérée, flottante, fixe) sont **déplacées telles quelles**
dans une procédure `CONVERSIONS.CONVERTIR_SCALAIRE ( SRC_BRUT, TARGET_TYPE )`, qui convertit le sommet de la pile
sans contrôle de gamme. `CODE_CONVERSION` l'appelle à leur place ; `EXPRESSIONS.CONVERTIR_SCALAIRE` la relaie
vers `INSTRUCTIONS`. Le code émis pour une conversion ordinaire ne change pas : T_a = T2t le confirme.

## 4. Limites

- Corps génériques, objets renommés : hors de `COPIE_PAR_VALEUR`, comme au lot 17 ; comportement inchangé.
- Au-delà de 64 copies dans un même appel (`MAX_COPIES`), l'actuel retombe dans l'ancien chemin.
- Le frontal exige que la marque de type de la conversion soit celle du formel (« TYPE MARK OF CONVERSION DOES
  NOT CONFORM TO THE FORMAL ») ; inchangé.
- Conversions de tableaux en `out` / `in out` : autre chemin (`CONTROLE_CONVERSION_TABLEAU`), non touché.

## 5. Témoin et recette

Témoin `conv_param1.ada`, cinq sections : entier ↔ entier ; contrôle avant l'appel et mode `out` ; entier ↔
flottant, fixe ↔ flottant, arrondi ; `V` indexé, sélectionné, désigné, nom évalué une fois ; appel d'entrée.
Il plante avec le compilateur précédent.

| Contrôle | Résultat |
|---|---|
| Point fixe T2 = T3 | 13 135 032 octets (avant : 13 124 912) |
| Mêmes sources, deux compilateurs | T_a = T_b = T2t |
| C, T1 et T2 | 2 173 PASSED (2 170 + 3), identiques test par test ; aucun autre verdict ne change |
| A | 139 PASSED |
| B | 1 155 + 28, critère tenu |
| Témoins, T1 et T2 | 214 / 224 |
| `./T2.exe < make_TLALOC` | redonne T2t |

Le chapitre 9 de la série C est complet : 204 PASSED et 1 non applicable (`c96005b`) sur 205 lancés.

