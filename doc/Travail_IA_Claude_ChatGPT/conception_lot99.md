# Lot 99 : série B, types formels, `others`, renommage d'un formel tableau

*5 décembre 2026. Après le lot 98 (`camp_98f`) : 845 + 13 tests B justes, 298 B_MANQUE, 1 B_REFUS_OK, 1 241 lignes `ERROR` manquées. Périmètre : le plan de `conception_lot98.md` § 10, validé (« on poursuit sur le lot 99 suivant ton plan ») : correspondance des types formels (12.3.2), `others` hors d'un contexte contraint (4.3.2), correction de l'expanseur pour le renommage d'un formel tableau non contraint.*

## 1. Bilan

| Verdict B (T1) | Lot 98 | Lot 99 |
|---|---|---|
| B_PASSED + B_PASSED_PLUS | 845 + 13 | **870 + 13** |
| B_MANQUE | 298 | 274 |
| B_ARRET_SYNTAXE | 61 | 61 |
| B_REFUS_OK | 1 | **0** |
| COMPIL_PLANTE, COMPIL_DELAI | 0 | 0 |
| Lignes `ERROR` manquées | 1 241 | **1 030** (−211) |

Transitions : 24 B_MANQUE et le seul B_REFUS_OK (b43202b) deviennent B_PASSED, aucune autre. `compare_b.py` : critère tenu. Les 25 tests gagnés :
b43201b, b43202a, b43202b, b43202c, b43203a, b43203b, b48003d, bc3204a, bc3204b, bc3204d, bc3204e, bc3205a, bc3205b, bc3205c, bc3205e, bc3205f, bc3220b, bc3405b, bc3405e, bc3503a…f.

## 2. Usage d'un type privé formel sans discriminants (LRM 12.3.2, AI-00037)

Un actuel non contraint — tableau non contraint, ou type à discriminants sans valeur par défaut — est illégal pour un formel privé sans discriminants si l'unité générique (spécification ou corps) emploie le formel :
- pour une déclaration de variable ;
- pour un composant d'article ou de tableau ;
- dans un allocateur sans valeur initiale ;
- comme parent de la déclaration complète d'un type privé (AI-00037).

Un actuel à discriminants par défaut reste permis (AI-00037). Un formel qui ne sert qu'à des constantes ou à des paramètres admet un actuel non contraint.

**Marquage.** `REQ_UTIL.MARQUER_USAGE_FORMEL (T)` remonte les sous-types et les dérivations (`SM_DERIVED`) jusqu'à une spec `DN_PRIVATE` ou `DN_L_PRIVATE` sans type complet ni discriminants, et la marque. Ainsi `SUBTYPE SP IS P; TYPE DP IS NEW SP; … TYPE PP IS NEW DP;` marque `P` (bc3204b). Les sites d'appel sont :
- la déclaration de variable (`NOD_WALK`, `DN_VARIABLE_DECL`, qui couvre aussi les composants d'article) ;
- le composant d'une définition de tableau, contraint ou non (`DEF_WALK`) ;
- l'allocateur sans valeur initiale (`EXPRESO`, `DN_SUBTYPE_ALLOCATOR`) ;
- la déclaration complète d'un type privé par dérivation (`NOD_WALK`, à côté de `VERIFIER_COMPLETION`).

**Contrôle à l'instanciation.** `INSTANT.VERIFIER_PRIVE` appelle `REQ_UTIL.CONTROLER_ACTUEL_NON_CONTRAINT (FS, ACT, ACTUEL)` pour tout formel privé sans discriminants. Si le formel est déjà marqué, l'actuel non contraint est refusé (`UNCONSTRAINED ACTUAL FOR A FORMAL TYPE USED FOR A VARIABLE, COMPONENT OR ALLOCATOR`). Sinon, le triplet (formel, actuel, type actuel) est mis en attente : le corps générique peut venir après l'instanciation dans la même compilation (bc3204b, bc3205b). Quand le formel est marqué plus tard, chaque instanciation en attente est jugée, et l'erreur est signalée à la position de son actuel (les erreurs sont rangées par ligne).

**Propagation.**
- Le type actuel d'un formel marqué est marqué à son tour. Un formel `TO` d'un générique englobant, passé à un générique interne dont le formel `TI` sert à une variable, devient ainsi marqué (bc3205f).
- La copie d'instance d'un formel marqué est marquée (`GEN_SUBS.REPLACE_NODE` et `SUBSTITUTE_ATTRIBUTES_ON_NODE_COPY` appellent `REQ_UTIL.RECOPIER_MARQUE`). Le générique interne d'une instance (`PACKAGE P4 IS NEW OK_OBJ.GPI_OBJ (REC)`) garde donc la marque (bc3205f).

**Limite.** Les tables valent pour la compilation en cours. Un corps générique compilé à part n'est pas vu (bc3204c, bc3205d : tests à plusieurs unités, qui admettent l'erreur sur l'une ou l'autre).

**Paquetage générique sans corps exigé.** `GEN_SUBS.EXIGE_UN_CORPS` tenait toute déclaration générique interne pour une demande de corps. Une instanciation de `GPO_OBJ`, paquetage générique dont la spécification ne contient qu'un paquetage générique interne, était refusée (« CORPS DU GENERIQUE … NON DISPONIBLE », bc3205f). Un paquetage générique interne n'exige plus de corps que si sa spécification en exige un (LRM 7.1).

## 3. Correspondance au niveau du sous-type (LRM 12.3.4, 12.3.5)

`INSTANT.MEME_SOUS_TYPE` comparait le caractère contraint du formel et de l'actuel, mais renonçait quand le formel était lui-même un type formel déjà associé : la table `NODE_HASH` ne garde que la base de l'actuel. Le sous-type actuel de chaque formel type est désormais retenu (`SOUS_TYPES_ACTUELS`, couples formel, sous-type actuel) et relu par `SOUS_TYPE_ACTUEL`. Deux cas en profitent :
- **12.3.4.** Le composant d'un formel tableau `ARRAY (…) OF T` et celui de l'actuel sont tous deux contraints ou tous deux non contraints, `T` valant son sous-type actuel (bc3405b, bc3405e).
- **12.3.5.** Le désigné d'un formel accès et celui de l'actuel sont tous deux contraints ou tous deux non contraints (`DESIGNATED SUBTYPES MUST BE BOTH CONSTRAINED OR BOTH UNCONSTRAINED`). Un sous-type d'accès contraint (`SUBTYPE CAS IS AS (1 .. 3)`, `DN_CONSTRAINED_ACCESS`) a un désigné contraint (bc3503a…f).

## 4. Choix `others` d'un agrégat tableau (LRM 4.3.2)

Ada 83 ne permet `others` que si le contexte donne les bornes :
- actuel d'un paramètre ou d'un objet générique, résultat d'une fonction, expression après `:=` (objet, affectation, défaut), dont le sous-type est un tableau contraint ;
- opérande d'une expression qualifiée à marque contrainte ;
- composant d'un agrégat englobant, lui-même dans un tel contexte s'il est multidimensionnel.

Des associations nommées n'y sont permises avec `others` que pour un paramètre et un résultat.

`REQ_UTIL.CONTROLER_OTHERS (EXP, CONTEXTE, SANS_CONTEXTE)` s'applique à une expression résolue :
- un agrégat tableau avec `others` dont le sous-type contexte est un tableau non contraint (`DN_ARRAY`) est refusé (`OTHERS CHOICE REQUIRES A CONSTRAINED ARRAY CONTEXT`) ; un contexte inconnu (vide) est admis ;
- un agrégat entre parenthèses perd son contexte (b43203a/b), y compris comme composant d'un agrégat (`(C1 => ((…, OTHERS => …)))`) ;
- les sous-agrégats d'un agrégat multidimensionnel hors contexte sont jugés aussi ;
- dans un contexte contraint, `others` avec d'autres choix exige une contrainte d'indice statique pour sa dimension (`INDEX CONSTRAINT MUST BE STATIC FOR OTHERS WITH OTHER CHOICES`, `SM_INDEX_SUBTYPE_S`, b43201b C) ;
- un agrégat d'article n'est jamais jugé.

Points d'appel :
- déclarations de variable, de constante, de paramètre (défaut) : le sous-type déclaré ;
- affectation : le sous-type de l'objet cible s'il est nommé simplement, sinon un contexte inconnu (seules les parenthèses sont alors jugées) ;
- actuel d'un paramètre (`RED_SUBP.VERIFIER_MODE`) et d'un objet générique `in` (`INSTANT`) : le sous-type du formel ; les opérandes d'un opérateur prédéfini ont un formel non contraint (`NOT (OTHERS => TRUE)`, b43202c) ;
- expression qualifiée : la marque ;
- tests d'appartenance : sans contexte ;
- `return` : le sous-type du résultat.

**Résultat d'une fonction.** `H_TYPE` reçoit le champ `RETURN_SUBTYPE`. Il est posé avec `RETURN_TYPE` à l'entrée d'un corps de fonction (`SOUS_TYPE_DE_MARQUE`), remis à vide par `ENTER_REGION`, hérité par les boucles et les blocs. Un agrégat retourné est résolu au sous-type du résultat (`RESOLVE_EXP_OR_AGGREGATE`, `NAMED_OTHERS_OK`). Cela corrige un refus à tort ancien : `RETURN (GREEN => 1, OTHERS => -1)` recevait `NAMED ASSOCIATIONS NOT ALLOWED WITH OTHERS` (b43202b, seul B_REFUS_OK du lot 98, et b43203b).

**Choix nul.** Un choix intervalle statique nul n'est permis que s'il est le seul choix (`NULL RANGE CHOICE IN AN AGGREGATE WITH SEVERAL CHOICES`, `AGGRESO.CONTROLER_CHOIX`, b43201b B).

## 5. Expanseur : renommage d'un formel tableau non contraint

`EXPANDER.DECLARATIONS.CODE_RENAMES_OBJ_DECL` prenait l'information de bornes (`__u`) du type pour un formel (défaut du `conception_lot98.md` § 8). Pour un formel tableau, elle est maintenant lue dans la seconde moitié de son doublet, comme `CODE_INDEXED` et `CODE_SLICE` le font :

```
VAR R__u, Q
	LVA	lvl, -T_ofs
	LIA	, , 8
	SA	lvl', R__u
```

Essais `renout`, `renout2` (formels `out` et `in out`, `R'FIRST`, `R'LAST`, écriture par `R`), et témoin `legal99` (`MARQUE`).

## 6. Témoins

- `legal99.ada` (nouveau) : formes légales voisines de chaque contrôle (`temoins_lot99.md`).
- `aggoth1.ada` récrit : deux agrégats `AD'(5 => 5, 7 => 7, OTHERS => 0)` sur un sous-type à bornes dynamiques étaient illégaux en Ada 83 (4.3.2). Le sous-type devient statique, `ARR (4 .. 7)` et `ARR (1 .. 3)` ; le choix hors des bornes lève toujours CONSTRAINT_ERROR.

Les sources de TLALOC et du runtime passent les contrôles neufs sans retouche.

## 7. Validation

Critère d'acceptation, avec T1 `T1_99m` (gnat) et T2 `T2_99m`, contre le lot 98 (`camp_98g`, `camp_98ht2`, `camp_98h_a`, `resultats_b_lot98.tsv`, point fixe 11 690 240).

| Contrôle | Résultat |
|---|---|
| Série C, T1 (`camp_99m`) | 1 614 / 1 614, 0 perdu |
| Série C, T2 (`camp_99mt2`) | 1 614 / 1 614, 0 perdu |
| Série A (`camp_99m_a`) | 92 / 99, 0 perdu |
| Série B (`camp_99l`, `--jobs 2`) | 870 + 13 justes, 0 plantage, 0 refus à tort ; `compare_b.py` : critère tenu |
| Témoins | 189 / 199 avec T1 et avec T2 (+ `legal99`) |
| Point fixe T2 = T3 | 11 748 624 octets (+58 384, code ajouté) |
| Deux compilateurs | `T_a` = T2t, `T_b` = T2t |
| fasmg `-p50` | 11 758 416 octets, 23 passes |

Seul le commentaire d'en-tête de `REQ_UTIL` (propagation des marques) a changé après la construction de `T1_99m`.

**Mise au point.**
- Un premier essai rangeait la position (`LX_SRCPOS`) dans une liste `SEQ_TYPE` : `APPEND` n'accepte que des nœuds. On range le nœud de l'actuel.
- bc3205f passait de B_MANQUE à B_REFUS_OK (paquetage générique sans corps exigé, § 2) ; b43203b aussi (`return` à choix nommés, § 4) : les deux refus à tort ont été corrigés.
- bc3404b et bc3502g recevaient une erreur à tort tant que le formel associé valait sa base dans `NODE_HASH` : d'où `SOUS_TYPES_ACTUELS` (§ 3).

## 8. Défauts anciens révélés par le témoin (expanseur, hors périmètre)

Ils existent au lot 98, et le témoin les évite.
- Dans la spécification d'un paquetage générique, un agrégat d'article ou un allocateur qualifié qui nomme l'objet générique formel (`E : ENR := (C => V0)`) : l'instance trouve un `SM_DEFN` vide (`CODE_USED_OBJECT_ID : DN_VOID`). L'essai `genrec` le reproduit.
- `NEW T'(X)`, `T` formel instancié par un type composite : TROU `CODE_QUALIFIED_ALLOCATOR`.
- Une fonction générique `RETURN A (1)`, avec `A` d'un formel tableau de composants composites : plantage de `CODE_INDEXED` (attribut non entier).
- Une variable d'un type article mutable dont le discriminant est un `INTEGER` lève STORAGE_ERROR (taille maximale ; défaut connu).

## 9. Restes et suite

- bc3204c, bc3205d : corps générique dans une autre unité.
- b43102a, b49004a, b53009b.

Lignes `ERROR` encore manquées (274 B_MANQUE, 1 030 lignes), par section : 3.8 et 3.8.1 (accès, incomplets, 105 lignes, 12 tests), 3.4 (dérivés, 87, 13), 8.3 (visibilité, 51, 15), 12.1 (40, 11), 9.5 (39, 11), 4.8 (allocateurs, 38, 10), 7.4 (31, 3), 3.7.1 (30, 2). Proposition pour le lot 100 : dérivés (3.4) et accès (3.8), puis les défauts d'instance du § 8.
