# Lot 85 : accès avant élaboration (note de conception et de réalisation)

*3 décembre 2026. Étape 2 du plan, contrôles absents : la grappe c39006*, annoncée dans `conception_lot84.md` § 9. Comme aux lots 83 et 84, le modèle a été prototypé et mesuré avant validation : **à valider**.*

## 1. Le problème

LRM 3.9 : appeler un sous-programme dont le corps n'est pas encore élaboré lève `PROGRAM_ERROR`. Cela arrive dans trois cas :

- **objet initialisé par un appel** : `FUNCTION F … ; V : INTEGER := F (1);` avant le corps de `F`, y compris par la valeur par défaut d'un composant ;
- **corps de paquetage intérieur** : il appelle, pendant l'élaboration, une procédure qui appelle une fonction dont le corps vient plus loin (c39006b) ;
- **valeur par défaut d'un paramètre** qui appelle une telle fonction (c39006d).

TLALOC n'en contrôlait aucun. Cinq tests échouaient : c39006a, c39006b, c39006c, c39006d, c39006g.

## 2. Le modèle : un drapeau par corps, testé à l'entrée du corps

- **Qui a un drapeau.** Un sous-programme dont la déclaration précède le corps (`SM_FIRST` ≠ l'ID du corps). Sont exclus :
  - les sous-programmes de bibliothèque ;
  - les instances, dont le corps est copié sans déclaration codée ;
  - les renommages, qui n'ont pas de corps.

  Une seule règle, `CODI.DRAPEAU_ELABORATION`, rend son nom `<SP>_Ln__elab`. Elle sert aux trois sites ci-dessous.
- **Déclaration** (`CODE_SUBPROG_ENTRY_DECL`). On émet `VAR <SP>_Ln__elab, D`, puis la cellule est mise à 0. Une spécification de bibliothèque est recodée par l'unité de son corps : le drapeau est émis aussi sur ce chemin.
- **Élaboration du corps** (`CODE_SUBPROGRAM_BODY`). Le drapeau passe à 1 dans le flot de la région, juste avant `PRO`. Pour un corps en souche, il passe à 1 au point de la souche (LRM 10.2).
- **Entrée du corps** (`CODE_BLOCK_BODY`, après `ELB`). On émet `LD` du drapeau, puis `BF STANDARD.pe_raise_`. Le test se fait avant le contexte des handlers du corps, donc l'exception se propage à l'appelant, comme si elle était levée au point d'appel.

**Pourquoi tester dans l'appelé.** Un test par corps coûte bien moins cher qu'un test à chaque appel, et couvre toutes les formes d'appel. Cela inclut les valeurs par défaut des paramètres, évaluées chez l'appelant mais qui appellent la fonction.

**Trampoline `pe_raise_`.** Il est ajouté à côté de `ce_raise_` et `ne_raise_`, dans le fichier principal produit par `BIND`. Il sert aussi à la levée de fin de fonction du lot 84, qui passe de trois instructions à un `BRA`.

**Niveau du drapeau.** C'est le niveau de la région, pris dans `CUR_LEVEL` (celui de la région au corps, celui de la région moins un à l'entrée). On ne prend pas `CD_LEVEL` de la déclaration : dans la copie d'une instance de générique de bibliothèque (`SEQUENTIAL_IO`), il est resté celui du générique. Le premier prototype écrivait ainsi au niveau 0 et cassait ce2107b, ce2107d, ce2201c.

**Respect de `CHECKS_ENABLED`.** Le test d'entrée n'est émis que si les contrôles sont actifs. Le drapeau, lui, est toujours tenu à jour.

## 3. Limites

- **Corps propre d'une sous-unité** : il n'a pas de test d'entrée. La souche pose le drapeau, mais le corps compilé à part ne le teste pas.
- **Sous-programme de bibliothèque appelé pendant l'élaboration** d'une autre unité, avant son corps : pas de drapeau. L'ordre d'élaboration de `BIND` le rend rare.
- **Instanciation d'un générique dont le corps n'est pas encore élaboré** (LRM 3.9) : pas de contrôle propre. Les parties génériques de c39006b et c39006d passent par les appels contenus dans l'instance.
- **Tâches** : hors périmètre.

## 4. Témoins faux, corrigés

Six témoins du dépôt appelaient une fonction **avant l'élaboration de son corps**. C'est de l'Ada erroné, que le lot fait maintenant lever. On les a réécrits pour appeler après l'élaboration, sans changer ce qu'ils vérifient (homographes, privés, agrégats), et ils passent avec les lots 84 et 85 :

- `hom1`, `hom2`, `hom3` : objets du paquetage `Q` initialisés par `F` (ou `+`, renommage de `G`) avant le corps de `Q`. Ils sont maintenant affectés dans le corps de `Q`, ou déclarés dans un bloc après lui.
- `priv1`, `privpar1` : objets initialisés par `P.MK` avant le corps de `P`. Ils sont déplacés dans un bloc des instructions.
- `aggoth1` : `Y : A15 := A15'(…, OTHERS => F)` avant le corps de `F`. Il est déplacé dans un bloc.

## 5. Mesures

| Contrôle | Résultat |
|---|---|
| Campagne T1 (`camp_85g`, référence `camp_84h`) | 1 466 → **1 471** (+5), 0 perdu |
| Campagne T2 (`camp_85gt2`, référence `camp_84ht2`) | 1 466 → **1 471** (+5), 0 perdu |
| Divergence T1/T2 | c36202c seule |
| « NOT RAISED » | 49 → 44 |
| Point fixe T2 = T3 | 10 362 896 octets |
| Mêmes sources, deux compilateurs (T2 du lot 84) | `T_b` = T2t ; `T_a` (10 276 536) ≠ T2t : sans drapeaux ni tests d'entrée |
| fasmg `-p50` | 10 372 256 octets, 22 passes |
| Témoins | 156 (+ `abe1`), tous passent avec T1 et T2 ; `abe1` échoue avec le lot 84 |

Gagnés : c39006a, c39006b, c39006c, c39006d, c39006g.

**Coût dans TLALOC.** T2 grossit de 107 Ko (+1,0 %, 10 255 712 → 10 362 896). Le code de TLALOC compte :

- 1 165 drapeaux ;
- 1 156 tests d'entrée ;
- 979 levées de fin de fonction, devenues des `BRA STANDARD.pe_raise_`.

Chaque drapeau coûte environ 90 octets : sa déclaration, sa mise à 0, sa mise à 1 et le test d'entrée par le display. Le temps d'exécution n'est pas mesuré ici. Le test est un chargement et un branchement par appel.

## 6. Question pour la validation

Garde-t-on ce modèle, un drapeau par corps testé à l'entrée, et son coût ?

Une réduction est possible ensuite. Le test peut être omis quand aucun appel ne peut précéder le corps : le corps suit immédiatement sa déclaration, ou bien la région ne contient ni appel dans ses déclarations ni corps de paquetage ou de tâche intérieur. Le gain serait de l'ordre de la moitié.
