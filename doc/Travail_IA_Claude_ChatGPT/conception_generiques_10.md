# Note des génériques, § 10 — lot 67 : restes du lot C

*1er décembre 2026. Suite de `claude/conception_generiques.md` (§ 9.6, restes du lot C). Programme validé (temps 1) ; l'utilisateur a proposé de finir le lot C avant le temps 2.*

## 10.1 Inventaire

Après le lot 66, 89 tests à générique échouaient (T1) : 13 mettent en jeu un générique de bibliothèque ou plusieurs fichiers (temps 2), 76 un générique local. Classés par cause :

| Cause | Tests | Sort |
|---|---|---|
| défauts ordinaires de l'expanseur révélés par les instances (constantes non statiques, conversions fixes, chemins) | ~15 | corrigés |
| contrôles d'instanciation incomplets (discriminants, accès à accès) | 8 | corrigés |
| actuel attribut d'un sous-programme formel | 2 | corrigé |
| `SUBTYPE T IS ACTUEL` non compilé (`_T` introuvable) | 2 | corrigé pour les scalaires |
| sous-type d'un formel sans taille ni small dans la copie | 1 | corrigé (frontal) |
| renommages (sous-type contrôlé, info d'un tableau, chemins) | 5 | corrigés |
| type dérivé d'un formel (`TYPE D IS NEW FORM`) | 3 | non traité (§ 10.4) |
| renommage frontal de `XD_SOURCE_NAME` d'un nœud partagé (`SUBTYPE INT IS STANDARD.INTEGER` dans un générique, formel tableau) | 3 | non traité (§ 10.4) |
| paramètres d'un sous-programme formel : sous-types de l'actuel (cc3606b) | 1 | non traité |
| sous-unités de génériques (`IS SEPARATE`), élaboration dynamique (c64104n/o) | 4 | temps 2 |
| divers (privés formels à discriminants `_PRIV.D`, `TROU`, `'WIDTH` dynamique…) | le reste | à part |

## 10.2 Réalisation

**Contrôles d'instanciation** (`CODE_CONTROLES_D_INSTANCIATION`) :
- type privé formel à discriminants (12.3.2) : sous-types des discriminants du formel et de l'actuel, un à un (listes de déclarations aplaties) ;
- sous-type désigné contraint par discriminants : valeurs de `SM_NORMALIZED_DSCRMT_S` comparées ;
- accès à un accès contraint : traité **avant** `FULL_TYPE_VIEW`, qui rend l'accès de base et perd la contrainte.

**Actuel attribut** (12.3.6) : `ATTRIBUT_RENOMME` remonte la chaîne de `renames` d'un nom de sous-programme ; s'il aboutit à un attribut (`JOUR'SUCC`), l'appel passe par la branche des attributs fonctions. `SUBPROGRAM_ORIGIN` s'arrête sur un attribut.

**`SUBTYPE T IS ACTUEL` scalaire** : compilé dans une instance (le lot 66 a rendu sûr le cas partagé). `CODE_SUBTYPE_DECL` ne touche plus du tout au `CD_LEVEL` d'un nœud partagé, même pendant l'émission : pour une énumération, le nœud est sa propre base et `PARENT__u` lisait le niveau écrasé (c35502e, perdus dans une première mesure, retrouvés).

**Frontal, `COMPLETER_SCALAIRE`** : après une copie forcée (corps) ou une copie à l'écriture d'un sous-type, un scalaire sans taille, sans small ou sans intervalle les prend à sa base substituée (celle de l'actuel). Cas : `SUBTYPE SF IS F DELTA 0.1 RANGE -1.0 .. 1.0` avec `F` formel `DELTA <>` (c35904b).

**Défauts ordinaires** : conversion d'un littéral entier universel vers un fixe (non mise à l'échelle) ; bornes dynamiques d'un sous-type fixe ; conversion pliée vers un fixe ; constante non statique d'un paquetage par nom développé ; constante non statique (énumération, réel, accès) en actuel ; renommage : sous-type de l'objet renommé pour le contrôle (8.5), info de l'objet pour un tableau à marque non contrainte, chemins absolus (`MANAGE_RENAMING`, `X__u`, `CODE_OBJECT`).

## 10.3 Mesures

T1 et T2 : 1 214 → **1 243** (+29), 0 perdu ; 120 témoins ; point fixe 10 176 392 octets ; `T_b` = T2t, `T_a` ≠ T2t (408 octets : chemins absolus, contrôles ajoutés à trois affectations d'`IDL.PAGE_MAN`) ; fasmg assemble TLALOC entier.

## 10.4 Restes (hors lot)

- **Type dérivé d'un formel** (`TYPE D IS NEW FORM`, cc1227a, c35003b, c38102e) : dans DIANA, le parent de la base dérivée est la base prédéfinie (`SM_DERIVED` → INTEGER de STANDARD), pas le formel ; la base n'est donc pas recopiée par instance et n'a ni intervalle ni taille de l'actuel. Remède : re-dériver dans la copie à partir de l'indication de sous-type du `derived_def` (frontal).
- **Renommage de `XD_SOURCE_NAME` d'un nœud partagé** par `NOD_WALK` (lot 33, tout sauf les records) : `SUBTYPE INT IS STANDARD.INTEGER` dans un générique renomme le nœud d'INTEGER ; les formels tableaux d'une instance sont nommés `_FARR1` sans patron (cc1301a, cc1224a). Le remède (ne plus renommer un nœud partagé) touche le modèle partagé encore utilisé par TEXT_IO : à faire avec le temps 2.
- Paramètres d'un sous-programme formel : contrôles selon les sous-types de l'actuel (cc3606b) ; les sites de contrôle d'appel lisent les paramètres de la déclaration renommante.
- Instanciation en attente dans un corps générique (cc1305b), `I.NG` : inchangé.
