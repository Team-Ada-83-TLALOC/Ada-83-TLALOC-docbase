# Deux morceaux à concevoir : `'CONSTRAINED` des formels (c37208a), tableau de records dynamiques en composant (c52008b)

*27 novembre 2026, après le lot 50 (en mesure). Sur les quatre petits morceaux de records dynamiques, deux sont faits au lot 50 : c61010a et c48009b. Les deux autres touchent une zone nouvelle : note à valider avant de coder.*

## A. c37208a : formel `out` / `in out` d'un record statique à discriminants par défaut

### Ce que le lot 50 a déjà réglé

L'agrégat opérande `(1 .. 2 | 4 .. 10 => (DISC => 7), 3 => (DISC => 5))` prenait ses bornes sur le **premier** intervalle (1 .. 2) : comparaison toujours fausse (« MODIFIED WRONG COMPONENTS »). Le lot 50 prend le minimum et le maximum de tous les choix (LRM 4.3.2), comme pour des choix valeurs.

### Ce qui reste

LRM 3.7.4 et 6.2 : pour un formel `out` ou `in out` d'un type record à discriminants par défaut, `P'CONSTRAINED` est celui de l'**actuel**. Si l'actuel est contraint, une affectation au formel qui change un discriminant lève CONSTRAINT_ERROR (LRM 5.2).

Aujourd'hui :
- `P'CONSTRAINED` d'un tel formel rend toujours FALSE, une approximation statique commentée dans le `.FINC` ;
- l'affectation au formel n'est jamais contrôlée ;
- le record **dynamique** a déjà la valeur exacte, par `__MUTABLE` dans l'objet (lot 32).

Le record statique n'a pas `__MUTABLE`. L'ajouter changerait la disposition de tous les records statiques à défauts et casserait leur égalité par `BLKCMP`, car le champ diffère entre un objet contraint et un objet non contraint.

### Proposition : la marque dans le doublet

Un record passe en paramètre par son @doublet `{ @données, @info }`.
- **Marque.** Pour un type record statique à discriminants par défaut, `TYPES_DECLS` émet une seconde cellule d'info, `SIZ_C__` (même valeur que `SIZ__`). Elle sert de marque « contraint ».
- **Objets.** Un objet contraint d'un tel type (`C1 : REC1 (3)`, `ARR2 (I)` d'un tableau de `REC1 (4)`, `P.ALL`, une constante) a `__u = @SIZ_C__`. Un objet non contraint garde `__u = @SIZ__`.
- **Doublets temporaires.** Ceux des actuels composants (`WRAP_COMPOSITE_ACTUAL_DOUBLET`) suivent la même règle.
- **`'CONSTRAINED` du formel :** `@info /= @SIZ__`.
- **Affectation au formel :** si `@info /= @SIZ__`, les discriminants de la valeur doivent être égaux à ceux du formel, avant toute écriture ; sinon CONSTRAINT_ERROR.
- **Repli sûr.** Un site qui n'est pas encore traité garde `__u = @SIZ__`, donc le comportement actuel (non contraint). Rien de ce qui marche ne change.

La convention d'appel est inchangée et le frontal n'est pas touché. Tout lecteur de `SIZ__` par `__u` lit la même valeur dans `SIZ_C__`.

Question : les génériques (formel d'un type formel) restent hors champ, comme pour la copie des paramètres (lot 17). D'accord ?

## B. c52008b : tableau de records dynamiques en composant dynamique

```ada
TYPE REC1 (D1, D2 : INTEGER) IS RECORD COMP1 : STRING (D1 .. D2); END RECORD;
TYPE AR_REC1 IS ARRAY (NATURAL RANGE <>) OF REC1 (IDENT_INT (3), IDENT_INT (5));
TYPE REC2 (D1, D2, D3, D4 : INTEGER := 0) IS RECORD ... COMP5 : AR_REC1 (1 .. D4); ... END RECORD;
```

Les lots 27 et 28 traitent les tableaux de records dynamiques pour un **type tableau contraint** et ses objets : gabarit fabriqué avec le type, pas égal à sa taille. Ici :
- le type tableau est **non contraint** ;
- son composant est un composant **dynamique** d'un record (descripteur `OFS | TAILLE`, bornes dépendant de `D4`).

Aujourd'hui, le descripteur de `COMP5` reçoit `COMP_SIZ = 0`, donc la taille du composant est nulle. L'agrégat imbriqué lit des bornes de type qui n'existent pas (« symbole introuvable : `_AR_REC1._FST_1` »).

Il y a cinq étapes, toutes nécessaires au test :
1. **Élaboration de `AR_REC1`** (`CODE_UNCONSTRAINED_ARRAY_DECL`). Si le composant est un record dynamique contraint, le gabarit et le pas sont fabriqués une fois, comme au lot 27, dans des cellules du type (`_GABARIT`, `_PAS`).
2. **Descripteur du composant** (`CODE_INIT_DESCRIPTEURS`) : `COMP_SIZ = _PAS` du type ; taille = nombre × pas.
3. **Pose du composant** après l'allocation : chaque élément est une copie du gabarit, comme pour les objets du lot 27.
4. **Agrégat imbriqué** (`(1 .. 6 => R1A)`) : bornes et pas lus dans le **descripteur de la destination** (`DESC_AGG`), comme le fait déjà la voie non dynamique ; on remplace la lecture des bornes du type.
5. **Affectation et égalité de `REC2`** (`TEMP := R`, `W := R` qui doit lever, `Q /= TEMP`). Il faut vérifier que les voies du lot 34 (affectation contrôlée) et du lot 28 (égalité composant par composant) acceptent un tableau de records dynamiques comme composant dynamique ; sinon, on les étend.

C'est un lot à part entière, du même ordre que le lot 31. Il ne touche ni le frontal ni la LLIR.

## Ordre proposé

A d'abord (plus petit, repli sûr), puis B. Ou bien les deux en fin de chantier, après D6, si l'on préfère avancer sur D6 maintenant.
