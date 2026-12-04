# Lot 88 : bornes des littéraux chaîne et de « & », contraintes d'accès anonymes, tranches, affectations à recouvrement (note de conception et de réalisation)

*4 décembre 2026. Suite de l'étape 2 (contrôles absents), après le lot 87 appliqué. Prototype mesuré livré avec la note, à valider.*

## 1. Point de départ

Après le lot 87 : 1 496 PASSED. La plus grosse grappe du chapitre 4 était celle des bornes de littéraux chaîne (c42007a…f, c42005a, c42006a). Venaient ensuite :

- les contraintes d'accès anonymes (c37211e, c48008b/d) ;
- les tranches hors bornes (c41204a) ;
- les affectations dont la source lit la cible (c52102a…d).

## 2. Bornes d'un littéral chaîne (LRM 4.2)

**Constat.** La macro `STR` pose une info figée `1 .. N`. Le frontal laisse `SM_EXP_TYPE` vide sur un littéral chaîne (`RESOLVE_STRING_SUBAGGREGATE`). L'expanseur ne savait donc jamais à quel type le littéral appartient.

**Règle.** Dans un contexte non contraint, la borne inférieure est `S'FIRST`, où `S` est le sous-type d'indice. La borne supérieure doit appartenir à `S`. Chaque caractère doit appartenir au sous-type composant.

**Réalisation.**

- `EXPRESSIONS.CODE_DOUBLET_LITTERAL( LIT, NOM, TYPE_CTX, CONTROLE_NUL )` émet le `STR`, puis empile l'@doublet du littéral.
  - Si `S'FIRST` vaut statiquement 1 (cas de `STRING`), c'est l'@doublet statique, comme avant : TLALOC n'en grossit pas.
  - Sinon, un doublet et une info neufs sont posés dans la VARzone : `S'FIRST .. S'FIRST + N - 1`. La borne supérieure est contrôlée contre `S'LAST`, et le contrôle est plié si tout est statique.
- Le contexte est donné par l'appelant, puisque le frontal ne le pose pas :
  - le formel pour un paramètre ;
  - le sous-type résultat pour un `return` ;
  - le type de l'objet pour une constante ;
  - le contexte de l'opérande pour « & ».
- **Littéral nul** dans une déclaration d'objet : `S'FIRST` doit avoir un prédécesseur dans la base (c42005a). Ailleurs, un littéral nul garde `1 .. 0`. Une affectation à une tranche nulle ne doit pas lever (c52103g), et `S'FIRST − 1` déborderait sur 32 bits.
- `CODE_STRING_LITERAL( …, TYPE_CTX )` contrôle chaque caractère contre un sous-type composant d'énumération, à la compilation (c42006a). Un sous-type plein (`CHARACTER`) n'est pas parcouru.

## 3. Bornes de « & » (LRM 4.5.3)

**Constat.** Le hors-ligne `STANDARD.CONCAT_STRING` et le développement en ligne posaient `1 .. N`.

**Règle.** Le résultat a pour borne inférieure celle de l'opérande gauche. Si l'opérande gauche est nul, le résultat est l'opérande droit.

**Réalisation.**

- **Runtime** (`CONCAT_STRING`) : il rend `R` si `L` est nul, sinon `L'FIRST .. L'LAST + R'LENGTH`. Une borne `L'FIRST < 1` (indice d'un autre type, énumération par exemple) garde `1 .. N` : un objet `STRING` ne peut pas la porter. Le texte compile avec le T2 du lot 87, et `T_a` le recompile en `T_b` = T2t.
- **Développement en ligne** (composants de plus d'un octet) : l'info du résultat est corrigée après la copie. La correction est omise quand l'indice commence statiquement à 1 et que l'opérande gauche est un littéral non vide ou un composant isolé.
- **Prototype écarté.** Une correction faite en ligne à chaque « & » d'octets faisait passer TLALOC de 10,5 à 13,1 Mo (+25 %). Elle est remplacée par la correction dans le runtime : +68 Ko.

## 4. Contraintes d'accès anonymes (LRM 3.7.2, 3.6.1, 4.8)

`FULL_TYPE_VIEW` suit un sous-type d'accès contraint jusqu'à sa base. Le contrôle du lot 87 sur `DN_CONSTRAINED_ACCESS` ne se déclenchait donc jamais. `CONTROLER_COMPATIBILITE` teste maintenant le type **brut**.

Sites ajoutés ou corrigés :

- objet `X : ACC (E)` (type brut `SM_OBJ_TYPE`) ;
- composant de record `C : ACC (E)` à contrainte fixe ;
- désigné d'un type d'accès `ACCESS ACC (E)` ;
- allocateur `NEW ACC (E)` ;
- désigné tableau, `ACC (L .. R)` ou `NEW A_UA (L .. R)`. La nouvelle procédure `CONTROLER_INDICES_TABLEAU` vérifie que chaque intervalle non nul est dans le sous-type d'indice de la base. Elle plie le contrôle si tout est statique, sinon elle évalue les bornes dans des temporaires.

Gagnés : c37211e, c48008b, c48008d, et c37210a.

## 5. Tranche d'un objet nommé (LRM 4.1.2)

Une tranche non nulle `X (L .. R)` d'un objet ou d'un paramètre n'était pas contrôlée contre les bornes de `X`. Seuls les préfixes d'accès (Q1b) l'étaient. Le contrôle est ajouté dans la branche `DN_USED_OBJECT_ID` de `CODE_SLICE`, les bornes du préfixe étant lues dans son info (c41204a). C'est le contrôle le plus fréquent dans le code de TLALOC : environ +150 Ko.

## 6. Affectations à recouvrement (LRM 5.2, 5.2.1)

- **Agrégat qui lit sa cible tableau** (`A := (1, A (1), A (2), A (1))`) : `REFERENCE_OBJET` (lot 50, records) sert aussi aux tableaux. L'agrégat est construit dans un temporaire de la co-pile, de la taille de la cible, puis copié.
- **Tranches d'un même objet** (`B (0 .. 4) := B (-4 .. 0)`) : `BLKMOV` copie en montant. Quand la cible est au-dessus de la source, `CODE_COPIE_TABLEAU( …, RECOUVREMENT => TRUE )` passe par un temporaire de la co-pile. Ce choix est fait à l'exécution, et seulement quand la source nomme l'objet de la tranche cible.

Gagnés : c52102a, c52102b, c52102c, c52102d.

## 7. Témoin corrigé

`concat1` (lot 30) attendait `S5 & "FG"` aux bornes `1 .. 7`, alors que `S5` est `(3 .. 7)`. En Ada, le résultat va de 3 à 9. Le témoin indexait aussi `B (1 .. 5)` sur un résultat qui commence à 3. Il est récrit selon le LRM 4.5.3, comme les témoins erronés du lot 85.

## 8. Mesures

| Contrôle | Résultat |
|---|---|
| Campagne T1 (`camp_88d`, référence `camp_87c`) | 1 496 → **1 517** (+21), 0 perdu |
| Campagne T2 (`camp_88dt2`, référence `camp_87ct2`) | 1 496 → **1 517** (+21), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| Témoins | 164 (+ 3, `concat1` récrit), tous passent avec T1 et T2 |
| Point fixe T2 = T3 | 10 720 168 octets (+2,2 %) |
| Mêmes sources, deux compilateurs (T2 du lot 87) | `T_b` = T2t ; `T_a` (10 624 696) ≠ T2t : sans les contrôles de tranche ni les temporaires neufs, avec l'ancien « & » |
| fasmg `-p50` | 10 729 624 octets, 22 passes |

Gagnés :

- c36204b, c36304a, c43205e ;
- c37210a, c37211e ;
- c41204a ;
- c42005a, c42006a, c42007a, c42007b, c42007c, c42007d, c42007e ;
- c45342a, c45344a ;
- c48008b, c48008d ;
- c52102a, c52102b, c52102c, c52102d.

Une campagne intermédiaire a perdu c52103g et c52103q : le contrôle du littéral nul s'appliquait aussi à une affectation. Il a été corrigé avant livraison (§ 2).

## 9. Suite

- **Composants scalaires de record à intervalle dynamique** (c37005a) : il faut un patron porté par le composant. Le frontal ne nomme pas ces sous-types d'après leur porteur, comme il le fait pour `_T__comp`.
- **Qualification d'un agrégat nul** contre un sous-type contraint : les bornes doivent être égales (c48009e/f).
- **Tranche cible hors bornes** : la copie part avant l'exception (c52104x 12A, c52103x).
- **« & » au-delà du sous-type d'indice** (c45345a/c/d) ; littéral chaîne en sous-agrégat contraint (c42007f).
- **Restes du chapitre 4** : c41304b (composant de variante absent), c43004b/c, c43206a, c46014a, c46054a, c47007a.
