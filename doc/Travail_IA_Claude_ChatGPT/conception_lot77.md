# Lot 77 : génériques imbriqués (note de conception et de réalisation)

*3 décembre 2026. Suite du § 9.6 de `conception_generiques_temps2.md` et du § 6, direction 1, de la passation. Prototype mesuré, à valider : le code est écrit et passe tous les contrôles d'un lot (§ 6).*

## 1. Le constat (campagne T1 du lot 76, 1 383 PASSED)

| Test | Verdict | Cause |
|---|---|---|
| cc3019a | refus LRM 10.3 (`ITERATOR`) | générique déclaré dans la spécification d'un paquetage générique, instancié depuis une instance (`STR6_QUEUE.ITERATOR`) |
| c83051a | refus LRM 10.3 (`DO_NOTHING`) | même cas, trois paquetages plus bas (`MYPACK.APACK.BPACK.DO_NOTHING`) ; plus deux défauts hors génériques (§ 4) |
| cc1305b | TROU « instance sans corps copié » | instanciation dans un corps générique d'un générique dont le corps vient plus loin |
| cd5003i | plantage de l'expanseur | sous-unité corps d'un générique (`PROCEDURE PROC2 IS SEPARATE`) codée comme du code ordinaire |
| ca2009f | refus LRM 10.3 (`PROC1`) | corps de génériques en sous-unités compilées dans d'autres fichiers, **après** l'unité qui instancie (§ 7) |

## 2. Générique déclaré dans une instance : la table parente

**Le cas.** Un paquetage générique `G` déclare un générique `H` dans sa spécification. L'instance `I` de `G` copie la spécification : `H` y devient `H'`, une copie sans fiche. Le corps de `H'` existe dans la copie du corps de `G`, mais rien ne délimite ses nœuds.

**La règle.** On copie le corps **original** de `H`, avec sa fiche, à travers deux tables :

- la table propre de la nouvelle instance : formels de `H'` → actuels, `H'` → l'instance ;
- la table de `I` (original de `G` → copie dans `I`), devenue **parente** de la première.

L'image d'un nœud non propre au corps de `H` est cherchée dans la table propre. Sinon, on prend son image par la table parente, que la table propre reprend à son tour. Un formel de `H` a ainsi pour image celui de `H'`, puis l'actuel. Une variable du corps de `G` a pour image sa copie dans `I`. La règle s'applique de proche en proche : la table de `I` a elle-même un parent quand `G` est déjà une copie (`TRADUIRE`, récursive).

**Ce que cela demande.**

- `FAIRE_COPIE` garde la table de chaque instance copiée (`INSTANCES`).
- `CHERCHER_FICHE` remonte de `H'` à l'original par ces tables (entrée `H → H'`), jusqu'à une fiche. Le parent est la table de l'instance qui a créé `H'`.
- `SUBSTITUTE` consulte le parent **après** le test de propriété. Les nœuds du corps de `H` sont recopiés à neuf, et non repris de la copie que `I` en a déjà faite.

**Essai `genimb1`.** Il couvre deux niveaux. `PILES` déclare le paquetage générique `SOUS_PILES`, qui déclare la fonction générique `PREMIER`. On instancie `PI` (copie de `PILES`), puis `SPI` (instance de `PI.SOUS_PILES`), puis `PREM` (instance de `SPI.PREMIER`). L'essai lit aussi une variable du corps de `PILES` depuis la copie d'un générique interne.

## 3. Instanciation modèle dont le générique a son corps plus loin

**Le cas (cc1305b).** Le corps générique `GP1` contient `F IS NEW GF1 (T)`, et le corps de `GF1` vient après celui de `GP1`. Aujourd'hui, l'instanciation modèle attend, puis n'est jamais copiée. Les copies de `GP1` emportent un `F` sans corps.

**Règle 1 (`COPIER_MODELE`).** Quand le corps de `GF1` arrive, le modèle est copié comme une instance ordinaire. L'intervalle d'allocation de cette copie est ajouté aux nœuds propres de chaque corps générique qui contient le modèle (`AUTRES` dans la fiche, lu par `EST_PROPRE`). Les copies ultérieures de `GP1` emportent alors celle de `F`, comme si le corps de `GF1` avait précédé.

**Règle 2 (`SUIVRE_MODELES_EN_ATTENTE`).** Une copie de `GP1` peut être faite **avant** l'arrivée du corps de `GF1`. Elle contient alors une copie `F'` du modèle, qui doit attendre aussi. `FAIRE_COPIE` inscrit `F'` dans la liste d'attente avec la table du modèle, dont chaque image est reprise par la table de la copie.

- Si `F'` est dans un corps générique, la règle 1 s'y applique à son tour.
- Sinon, c'est une instance ordinaire, copiée à l'arrivée du corps.

Les nouvelles attentes sont versées à la liste après le parcours en cours (`VERSER_NOUVELLES`).

**Essai `genmod1`.** Il couvre :

- une procédure, un paquetage et un générique imbriqué (`EXTERNE.SAUTER`, dont le corps instancie `AVANCER`, qui instancie `SUIVANT`) ;
- une vraie instance faite avant le corps du générique interne (`AVB`).

## 4. Sous-unité corps d'un générique

**Même compilation (cd5003i, `gensep1`).** La fiche existait déjà : le corps de la sous-unité est analysé par `NOD_WALK`. Il fallait seulement que l'expanseur ne code pas la sous-unité, comme tout corps générique (`CODE_COMPILATION_UNIT`).

**Compilation antérieure (`gensep2`).** Le paquetage, ses souches et ses sous-unités sont compilés à part.

- `LIB_PHASE.CHARGER_SOUS_UNITES` charge le `.SUB` de chaque souche de corps générique du `.BDY` chargé (lot 69) et l'intègre à la fermeture des `with`.
- `NOTER_CORPS_CHARGES` prend le corps propre de la sous-unité, toutes ses pages, au lieu de la souche (aujourd'hui, la copie d'une souche produisait l'inclusion d'un `.FINC` inexistant).
- Deux sites traitaient toute unité de la fermeture comme une unité de bibliothèque :
  - `FIX_WITH_CLAUSES` effaçait la région du générique (« NO DIRECTLY VISIBLE DECLARATION ») ;
  - `CODE_TRANS_WITH_INCLUDES` lisait `AS_SOURCE_NAME` d'un `DN_SUBUNIT`.

  Une sous-unité corps de générique y est exclue.

**Hors du lot.** Un corps générique qui a **lui-même** des sous-unités (ca3011a : `PROCEDURE CA3011A0 … IS … FUNCTION CA3011A1 … IS SEPARATE`). La copie devrait remplacer chaque souche par le corps de sa sous-unité ; c'est un modèle à écrire (§ 7).

## 5. Défauts hors génériques révélés, corrigés

| Défaut | Correction | Tests |
|---|---|---|
| Opérateur prédéfini par nom développé, `P.">" (X, Y)` : **aucun code émis** (commentaire « PAS FAIT », pas de TROU) | `CODE_FUNCTION_CALL` : le préfixe d'un `DN_USED_OP` ne désigne qu'une unité, on le retire | c41321a…c41328a, c45262d, c49024a, c84008a, c86006a/b/c/d/g |
| `X.COMP'FIRST`, `X` d'un type privé à vue complète record | `CODE_FIRST_LAST` : `FULL_TYPE_VIEW` de la région du composant | cc3019a |
| `P.ACC (I)`, accès à un tableau contraint désigné par nom développé : symbole `P1__u` inexistant | `CODE_INDEXED` : branche du lot 59 (`F (X) (I)`) étendue aux `DN_SELECTED` | c83051a |
| `T'FIRST` d'un paramètre tableau, `P."&"` à composants de plus d'un octet : nom de type **sans chemin**, résolu seulement dans l'espace de noms du type | `REGIONS_PATH` devant le nom (attributs, `CHAMP_TYPE` de la concaténation) | c41325a, `genimb1` |
| Valeur par défaut d'un paramètre qui lit un formel objet de l'instance (`Z : ENUM := Y`), évaluée à l'appel | `LOAD_MEM` : chemin complet pour un objet déclaré dans `<instance>__A` | c83025c |

## 6. Amorçage et mesures

**Règle d'amorçage.** Le T2 du lot 76 compile ces sources sans écart (`T_a` = `T_b` = T2t). Deux formes, que l'expanseur code mal, sont évitées dans `GEN_SUBS` ; le T2 des premiers essais plantait à cause d'elles :

- `INST.HASH.A (I)`, un tableau dans l'objet désigné par un **composant accès** (§ 7). `CHERCHER_FICHE` passe par une variable locale.
- un type record **déclaré d'abord incomplet** passé en paramètre. Pour son champ `PARENT`, `NODE_HASH_TYPE` avait d'abord été déclaré incomplet. L'expanseur ne fabriquait alors plus le doublet de l'actuel `COUR.NODE_HASH` et passait l'adresse nue : `geninst8` plantait avec T2, pas avec T1. C'est la famille du défaut connu « type d'abord incomplet » (passation § 7). `NODE_HASH_TYPE` reste complet ; la table gardée d'une instance est enveloppée dans `CELLULE_HASH`, déclaré d'abord incomplet mais jamais passé en paramètre.

**Mesures.**

| Contrôle | Résultat |
|---|---|
| Campagne T1 (`camp_77h`) | 1 383 → **1 406** (+23), 0 perdu |
| Campagne T2 (`camp_77g2`) | voir `temoins_lot77.md` |
| Point fixe T2 = T3 | 10 045 424 octets (+27 400) |
| Mêmes sources, deux compilateurs (T2 du lot 76) | `T_a` = `T_b` = T2t |
| fasmg `-p50` | 10 054 808 octets, 21 passes |
| Témoins | les 137 anciens et 6 nouveaux passent (`genimb1`, `genmod1`, `gensep1`, `gensep2`, `gendef1`, `opnom1`) ; les 6 nouveaux échouent avec le lot 76 |

Gagnés : c41321a, c41322a, c41323a, c41324a, c41325a, c41326a, c41327a, c41328a, c45262d, c49024a, c83025c, c83030c, c83051a, c84008a, c86006a, c86006b, c86006c, c86006d, c86006g, ca2009d, cc1305b, cc3019a, cd5003i.

## 7. Restes et questions

1. **ca2009f est-il non applicable ?** Ses sous-unités `PROC1` et `FUNC1` sont compilées dans d'autres fichiers, après l'unité qui instancie. Le test le dit lui-même : « THIS TEST MUST NOT EXECUTE IF … REQUIRED TO BE IN THE SAME FILE ». Notre refus (LRM 10.3) est le comportement attendu d'une implémentation qui copie les corps. Je propose une règle du harnais : ce refus, sur un test dont l'en-tête porte « APPLICABILITY CRITERIA », vaut `NA_REJET`. ca3011a relève de la même question, une fois traités ses corps à sous-unités.
2. **Défaut de l'expanseur, à traiter avec les contrôles** (essai `accsel2`). `X.H.A (I)`, où `H` est un composant accès, indexe à partir de l'**adresse du champ** `H` au lieu de sa valeur (`LIVA … , _INST.H` suivi de `LVA , _TABLE.A`, sans chargement). `X.H.LIMIT` est juste. `X.H.A (5)` lu par une constante tombe juste par hasard. Les sources de TLALOC ne doivent pas employer cette forme tant qu'il n'est pas corrigé.
3. **Corps générique à sous-unités** (ca3011a) : remplacer, dans la copie, chaque souche par le corps de sa sous-unité (même compilation ou `.SUB`). Je propose une note à part.
4. **Instance d'un générique déclaré dans une instance dont le corps n'est pas encore copié** (corps du générique englobant plus loin) : encore refusée. Aucun test ne l'exerce.
