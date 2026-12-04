# Lot 89 : qualification, « & » à composants non scalaires, paramètres tableau, agrégats contrôlés avant écriture (note de conception et de réalisation)

*4 décembre 2026. Suite de l'étape 2 (contrôles absents) et de la traîne des chapitres 4 à 6, après le lot 88 validé. Prototype mesuré livré avec la note, à valider.*

## 1. Qualification d'un agrégat (LRM 4.7, 4.3.2)

`T'(L .. R => X)` avec `T` tableau **contraint** : un agrégat à un seul choix nommé, sans `others`, a les bornes de ce choix. Elles doivent être celles de `T`, dans chaque dimension, sans glissement (c47007a, c48009e/f). Un agrégat nul ne fait pas exception : `NULLA'(2 .. 1 => 0)` lève `CONSTRAINT_ERROR` si `NULLA` va de 1 à 0.

`EXPRESSIONS.CONTROLE_QUALIFICATION_AGREGAT( QUALIFIED )` compare les bornes du choix, relues, à celles des sous-types d'indice de `T`, dimension par dimension. Les autres formes (positionnelle, choix multiples) gardent les contrôles de longueur existants.

Le contrôle est appelé à chaque site d'un agrégat qualifié :

- `CODE_QUALIFIED` ;
- l'affectation ;
- l'initialisation d'un objet contraint ou non contraint ;
- l'actuel d'un appel ;
- l'allocateur `NEW T'(…)`.

## 2. « & » (LRM 4.5.3)

- **Composant non scalaire** en opérande (record, privé, accès, tableau) : il n'était traité que s'il était scalaire, et le cas record finissait en SIGSEGV. Un tableau d'un élément est maintenant posé sur la co-pile. Un composant se reconnaît à son type de base, égal à celui du composant du contexte (c45347a…d). Le test du cas scalaire prend aussi la vue complète, pour les privés.
- **Opérande gauche nul**, développement en ligne : le résultat prend les deux bornes de `R`, `R` nul compris (c45343a).
- **Borne supérieure du résultat** contrôlée contre le sous-type d'indice (c45345a/c/d). Le contrôle est omis quand ce sous-type finit à la borne de sa base (cas de `STRING` : `POSITIVE'LAST = INTEGER'LAST`), comparée aussi en valeur longue.
  - Un premier essai lisait mal `INTEGER'LAST` et posait ce contrôle sur les 9 365 « & » de TLALOC : +911 Ko. Corrigé.

## 3. Paramètres (LRM 6.4.1)

- **Objet tableau actuel d'un formel contraint** : en tout mode, il doit appartenir au sous-type du formel. Ses bornes sont donc comparées à celles du formel avant l'appel, dimension par dimension (c64104c, cc1311b). Ada 83 ne fait pas glisser un paramètre : c'est l'appartenance de 3.6.1, pas la conversion de 4.6.
  - Un essai intermédiaire convertissait en mode `in` (glissement) : il a fait perdre cc1311b, et il est abandonné.
- **Actuel `S (V)` d'un formel `out` / `in out` scalaire**, où `S` et le sous-type de `V` ont la même base. `V` est passé par la copie existante (`COPIE_PAR_VALEUR`) : pas de contrôle avant l'appel en mode `out`, et le sous-type de `V` est contrôlé au retour (c64105a).

## 4. Agrégats contrôlés avant écriture (LRM 5.2)

Un agrégat est construit dans sa cible. Un composant hors de son sous-type levait donc l'exception après l'écriture des composants précédents (c52012a/b). Le contrôle se fait maintenant **avant toute écriture**, pour les records et pour les tableaux :

- valeur et sous-type statiques : décidé à la compilation ;
- valeur statique, bornes dynamiques : contrôle émis à part, avant l'agrégat.

De plus, un composant scalaire d'agrégat tableau est contrôlé contre son sous-type à l'écriture. Il ne l'était pas du tout.

## 5. Autres contrôles

- **Sous-type anonyme à bornes statiques sans patron**, par exemple le composant de record `A : INTEGER RANGE 1 .. 10` : `CODE_RANGE_CHECK` l'élidait. Il émet maintenant un contrôle en ligne (c62009a, valeur par défaut). Les bornes dynamiques restent à faire (c37005a).
- **Conversion vers un sous-type d'accès contraint** `ACREC3 (A)` : contrôle sur le type brut, car la vue complète en est la base (c46054a).

## 6. Défaut corrigé en route

Les nouveaux contrôles lisaient `D( SM_VALUE, E )` sur des expressions quelconques. Sur un `DN_INDEXED`, cela fait planter l'expanseur (« PAS D'ATTRIBUT SM_VALUE », vu en autocompilation sur `univ_ops`, puis sur 8 tests de la campagne). Toutes ces lectures passent maintenant par `CODI.VALEUR_OU_VIDE`, celles du lot 88 comprises.

## 7. Mesures

| Contrôle | Résultat |
|---|---|
| Campagne T1 (`camp_89e`, référence `camp_88d`) | 1 517 → **1 537** (+20), 0 perdu |
| Campagne T2 (`camp_89et2`, référence `camp_88dt2`) | 1 517 → **1 537** (+20), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| Témoins | 168 (+ 4), tous passent avec T1 et T2 |
| Point fixe T2 = T3 | 10 828 424 octets (+1 %) |
| Mêmes sources, deux compilateurs (T2 du lot 88) | `T_b` = T2t ; `T_a` (10 823 040) ≠ T2t : sans les contrôles neufs |
| fasmg `-p50` | 10 837 880 octets, 22 passes |

Gagnés :

- c32117a, c37008a ;
- c45343a, c45345a, c45345c, c45345d, c45347a, c45347b, c45347c, c45347d ;
- c46054a, c47007a, c48009e, c48009f ;
- c52012a, c52012b ;
- c61008a, c62009a, c64104c, c64105a.

## 8. Suite

- **Composant de record à intervalle dynamique** (c37005a) : un patron porté par le composant.
- **Composant de variante absent** (c41304b) : contrôle du discriminant à la sélection.
- **Sous-agrégat ou littéral positionnel** dans un composant contraint : bornes `S'FIRST ..` contre celles du composant (c42007f, c43205f, c43206a, c43004b/c).
- **Indices de 64 bits** (c43215a/b, c36303a) : bornes rangées sur 32 bits.
- **Valeur universelle hors du type du formel**, `IDENT_INT (MAX_INT)` (c46014a).
- **Tranche cible hors bornes** : la copie part avant l'exception (c52104x, c52103x).
