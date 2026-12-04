# Lot 78 : fin des génériques (note de conception et de réalisation)

*3 décembre 2026. Suite de `conception_lot77.md`, § 7. Règle du harnais validée par l'utilisateur (« oui pour la règle de rejet si non applicable »). Le reste est un prototype mesuré, à valider.*

## 1. Le périmètre

Restes du lot 77, puis les échecs cc* et ca* de la campagne du lot 77, triés :

| Test | Cause | Lot 78 |
|---|---|---|
| ca3011a | corps générique à sous-unités : la copie garde les souches | **greffe** (§ 2) |
| ca2009c | corps facultatif d'un paquetage générique déclaré en souche, compilé plus tard : instance sans corps | **refus** (§ 3) |
| ca2009c, ca2009f | refus LRM 10.3 d'un test qui le déclare non applicable | **règle du harnais** (§ 3) |
| cc1204a | discriminants d'un type formel privé non associés à ceux de l'actuel | § 4 |
| cc1111a | contraintes d'un formel objet `in out` prises au formel, pas à l'actuel | § 4 |
| cc3606b | actuel `in out` renommant passé sans copie ni contrôle | § 4 |
| cc3123b | défauts des formels évalués avant les actuels explicites | § 4 |
| cc1307a | `P.S`, chaîne d'un paquetage par nom développé, en opérande | § 4 |
| cc3407d | taille d'un composant de sous-type contraint d'un type privé | § 4 |
| cc1224a, cc1301a, cc3605a, cc3240a | `SUBTYPE S IS T` sans contrainte renomme le nœud partagé (`XD_SOURCE_NAME`) | hors lot (passation) |
| cc1227a | type dérivé d'un formel : ni intervalle ni taille dans la copie | hors lot (re-dérivation au frontal) |
| cc3127a, cc3128a | contrôle des discriminants à l'initialisation, et d'une valeur d'accès contre le sous-type désigné : aussi faux hors générique (essai `gin1`) | hors lot (contrôles) |
| cc1221b | `'WIDTH` à bornes dynamiques (c35503b) | hors lot |
| ca1022a, ca3006c/d, ca3009a | recompilation et bibliothèque, pas les génériques | hors lot |

## 2. Corps générique à sous-unités : la greffe

**Le cas (ca3011a).** Le corps de la procédure générique `CA3011A0` déclare `FUNCTION CA3011A1 RETURN T IS SEPARATE`, et deux autres souches. Les sous-unités sont compilées à part, puis instanciées. Aujourd'hui, la copie du corps garde les souches. L'instance inclut alors le `.FINC` d'une sous-unité de l'instance, qui n'existe pas. De plus, l'expanseur plantait en compilant une sous-unité d'un corps générique.

**Règle.** Une sous-unité d'un corps générique est **greffée** à la place de sa souche dans les copies (`GEN_SUBS.GREFFES`, clé : `SM_FIRST` du nom).

- La souche est copiée normalement, nom et en-tête compris. Son `AS_BODY` (`DN_STUB`) est ensuite remplacé par la copie du bloc de la sous-unité.
- Le nom et les paramètres de la sous-unité ont d'abord pour images ceux de la copie de la souche (`GREFFER`). L'expanseur code donc un corps ordinaire, déclaré par la souche, avec ses étiquettes.
- Les nœuds de la sous-unité deviennent propres aux corps des génériques qui l'englobent : intervalles `AUTRES` de leurs fiches (lot 77), avec un drapeau `SEM` pour les clés de pages sémantiques.

**Même compilation** (`gensep3`, `gensep5`). `SEM_PHASE` appelle `GEN_SUBS.NOTER_SOUS_UNITE` après l'analyse de chaque sous-unité : intervalle syntaxique, intervalle sémantique, greffe.

**Compilation antérieure** (ca3011a, `gensep4`).

- `LIB_PHASE.CHARGER_SOUS_UNITES` charge maintenant **toutes** les souches du corps d'une unité générique. Pour un paquetage non générique, il ne charge que les souches de génériques (lot 77). Les souches d'une sous-unité chargée sont chargées de proche en proche, sous-sous-unités comprises.
- `NOTER_CORPS_CHARGES` greffe chaque `.SUB` non générique contenu dans un générique, sur toutes ses pages.

**Corps complet.** Une instanciation ne copie un corps que s'il n'a plus de souche sans greffe (`SOUCHES_MANQUANTES`, de proche en proche). Sinon, elle attend la sous-unité, comme un corps à venir. La copie se fait à l'arrivée de la dernière sous-unité (`TRAITER_ATTENTES`, tiré de `NOTER_CORPS_GENERIQUE`).

**Ce qui va avec.**

- L'expanseur ne code aucune sous-unité contenue dans un corps générique : la région de sa déclaration remonte à un générique.
- `FIX_WITH_CLAUSES` et `CANCEL_TRANS_WITHS` sautent les sous-unités chargées seulement pour la copie (`GEN_SUBS.CHARGEE_POUR_COPIE` : présentes dans `CORPS_GENERIQUES_CHARGES`). Elles cherchaient la définition d'une souche dans un corps générique qui n'en a pas. Ce critère remplace l'exception du lot 77, qui ne visait que la sous-unité corps d'un générique.

## 3. Corps facultatif en souche ; règle du harnais

**ca2009c.** `PACKAGE BODY PKG1 IS SEPARATE`, la sous-unité étant compilée dans un autre fichier, après l'unité qui instancie. Le paquetage générique n'exige pas de corps (LRM 7.1), donc l'instance prenait la spécification seule et les initialisations du corps manquaient. Un corps déclaré, même facultatif, doit maintenant être attendu (`NOTER_SOUCHE_GENERIQUE`, lu par `EXIGE_UN_CORPS`). À la fin de la compilation, c'est le refus LRM 10.3, comme pour ca2009f.

**Règle du harnais** (`campagne_acvc.py`, `compile_serie`). Elle s'applique quand toutes les erreurs d'une compilation sont le refus « CORPS DU GENERIQUE … NON DISPONIBLE POUR L'INSTANCIER (LRM 10.3) », et qu'un fichier du test porte une ligne `-- APPLICABILITY CRITERIA`. Le verdict est alors `NA_REJET` (« critère d'applicabilité »).

## 4. Correspondances formel / actuel

- **Discriminants d'un type formel privé** (cc1204a). `FORMELS_TYPES_A_L_ACTUEL` associe, par position, les discriminants du formel à ceux de l'actuel (LRM 12.3.2). `P1.C` désignait le discriminant du formel, dans un corps générique jamais codé.
- **Formel objet `in out`** (cc1111a). Le renommant de l'instance prend le sous-type de l'actuel (LRM 12.1.1), dans `INSTANT.CONSTRUCT_INSTANCE_DECL`. Il fallait, avec cela, que le renommage d'un tableau **contraint** prenne l'info de l'objet renommé, comme le lot 67 le faisait pour un tableau non contraint (`CODE_RENAMES_OBJ_DECL`). Sinon, un formel `in out STRING` prenait le patron de `STRING` (essais `gio1`, `gio2`).
- **Actuel `in out` renommant** (cc3606b, et c32107c, c64104n, c64104o hors génériques). Un actuel scalaire qui renomme un objet, ou a une clause d'adresse, est copié et contrôlé comme les autres (`COPIE_PAR_VALEUR`). Le lot 72 l'excluait ; l'adresse empilée est bien celle de l'objet.
- **Ordre d'évaluation** (cc3123b, LRM 12.3). Les actuels explicites sont évalués d'abord, puis les défauts des formels objets dans l'ordre des formels. `CODE_DECLARATIONS_D_INSTANCE` fait deux passes. Une constante prise au défaut se reconnaît à la position source de son expression, la même que celle du défaut du formel apparié. L'appariement suit l'ordre de `CODE_CONTROLES_D_INSTANCIATION`.
- **`P.S` en opérande tableau** (cc1307a). Une chaîne d'un paquetage désignée par nom développé était lue comme une valeur, et non comme l'adresse de son doublet. Le préfixe ne désigne qu'une unité : on le retire, comme pour les opérateurs au lot 77. La règle est limitée aux objets non scalaires.
- **Taille d'un composant de type privé contraint** (cc3407d). Dans `TYPE_SIZE_BITS`, la vue complète est prise après la base d'un sous-type record contraint.

## 5. Amorçage et mesures

| Contrôle | Résultat |
|---|---|
| Campagne T1 (`camp_78f`) | 1 406 → **1 416** (+10), 0 perdu ; ca2009c et ca2009f : `NA_REJET` |
| Campagne T2 (`camp_78ft2`) | 1 406 → **1 416** (+10), 0 perdu ; divergence T1/T2 : c36202c seul |
| Point fixe T2 = T3 | 10 088 624 octets |
| Mêmes sources, deux compilateurs (T2 du lot 77) | `T_b` = T2t ; `T_a` ≠ T2t, une seule unité diffère (`TLALOC.FINC`) : `IDL.DEFAULT_LIB_PATH`, lu par nom développé, passe par son doublet (§ 4), sens identique |
| fasmg `-p50` | 10 097 944 octets, 21 passes |
| Témoins | 148, dont 5 nouveaux (`gensep3`, `gensep4`, `gensep5`, `genord1`, `genact1`), tous passent avec T1 et T2 ; les 5 nouveaux échouent avec le lot 77 |

Gagnés : c32107c, c64104n, c64104o, ca3011a, cc1111a, cc1204a, cc1307a, cc3123b, cc3407d, cc3606b.

Le code nouveau évite les deux formes que l'expanseur code mal (passation § 0.4). Les types neufs déclarés d'abord incomplets (`GREFFE`, `SOUCHE_GENERIQUE`) ne sont jamais passés en paramètre.

## 6. Restes du côté des génériques

1. **`SUBTYPE S IS T` sans contrainte** (cc1224a, cc1301a, cc3605a, cc3240a). Le frontal renomme `XD_SOURCE_NAME` du nœud partagé. Le patron d'un sous-type nommé à partir de `T` prend ensuite le nom de `S`, dans une autre unité ou région. Le lot 70 avait mesuré une perte (cc3224a) en ne renommant que les nœuds neufs. Une note à part s'impose.
2. **Type dérivé d'un formel** (cc1227a, c35003b, c38102e) : re-dériver dans la copie, au frontal (intervalle, taille, opérations).
3. **Contrôles** révélés par cc3127a et cc3128a, à traiter avec les « NOT RAISED » :
   - discriminants d'un record affecté à l'initialisation d'un objet contraint (essai `gin1`) ;
   - valeur d'accès contre le sous-type désigné contraint.
