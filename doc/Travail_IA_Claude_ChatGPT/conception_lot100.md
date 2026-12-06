# Lot 100 : série B, accès et incomplets, dérivés ; défauts d'instance de l'expanseur

*6 décembre 2026. Après le lot 99 (`camp_99l`) : 870 + 13 tests B justes, 274 B_MANQUE, 1 030 lignes `ERROR` manquées. Périmètre : le plan de `conception_lot99.md` § 9, validé (« d'accord pour le lot 100 ») : accès et incomplets (3.8, 3.8.1), dérivés (3.4), puis les défauts d'instance de l'expanseur relevés au lot 99.*

## 1. Bilan

| Verdict B (T1) | Lot 99 | Lot 100 |
|---|---|---|
| B_PASSED + B_PASSED_PLUS | 870 + 13 | **893 + 13** |
| B_MANQUE | 274 | 251 |
| B_ARRET_SYNTAXE | 61 | 61 |
| B_REFUS_OK | 0 | 0 |
| COMPIL_PLANTE, COMPIL_DELAI | 0 | 0 |
| Lignes `ERROR` manquées | 1 030 | **857** (−173) |

Transitions : 23 B_MANQUE deviennent B_PASSED, aucune autre. `compare_b.py` : critère tenu. Les 23 tests gagnés :
b33204a, b33205a, b34005q, b34005t, b34007e, b34007h, b34009b, b34009e, b34009h, b34009k, b34017a, b34017b, b35004a, b37202a, b38008a, b38008b, b38101a, b38105b, b38203a, b48002b, b48002c, b48002e, b48002f.

## 2. Contraintes sur une marque (LRM 3.3.2, 3.8)

`EXPRESO.RESOLVE_SUBTYPE_INDICATION`, contrainte d'indice ou de discriminant :
- une marque déjà contrainte (tableau, article ou accès contraint, nommé ou sous-type) ne se contraint pas une seconde fois, même avec les mêmes valeurs : `TYPE MARK IS ALREADY CONSTRAINED` (b38008a, b38008b) ;
- un accès dont le désigné est déjà contraint (`TYPE ARR_NAME IS ACCESS ARR (1 .. 5)`) : `DESIGNATED SUBTYPE IS ALREADY CONSTRAINED` ;
- un accès à un accès : `INDEX OR DISCRIMINANT CONSTRAINT NOT ALLOWED ON AN ACCESS TO ACCESS TYPE`.

Ces règles font aussi passer b33204a, b33205a, b37202a (contraintes interdites) et b48002b/c/e/f (allocateurs `NEW T (…)` sur une marque déjà contrainte). Les tests de ces deux dernières règles (b38003a/b, b38009a/b) restent manqués : chacun contient plus loin une erreur de syntaxe attendue (`FUNCTION F RETURN A1 (1 .. 5)`), et TLALOC s'arrête à la première erreur de syntaxe sans analyse sémantique. Les lignes antérieures sont comptées manquées. Le harnais les classe B_MANQUE et non B_ARRET_SYNTAXE, parce que des lignes `ERROR` précèdent l'erreur de syntaxe.

**Attributs de tableau.** Le préfixe de `FIRST`, `LAST`, `LENGTH`, `RANGE` ne peut être un type accès ; un objet accès reste permis (déréférencement implicite) : `PREFIX OF AN ARRAY ATTRIBUTE CANNOT BE AN ACCESS TYPE` (b38203a, b35004a avec la vue privée du § 4).

## 3. Types incomplets (LRM 3.8.1)

`REQ_UTIL.VERIFIER_INCOMPLETS (DECL_S, SITE)` signale les déclarations incomplètes d'une partie déclarative restées sans type complet (`XD_FULL_TYPE_SPEC` vide). Il est appelé à la fin de :
- la partie visible d'un paquetage ou d'un paquetage générique (une complétion dans la partie privée ou dans un paquetage interne ne compte pas) ;
- la partie déclarative d'un corps (sous-programme, paquetage, tâche), par `DN_BLOCK_BODY` ;
- celle d'une instruction bloc.

Les incomplets de la partie privée peuvent être complétés dans le corps du paquetage : ils sont jugés à la fin du corps, et l'erreur est placée sur le corps (`INCOMPLETE TYPE … NOT COMPLETED`). b38101a passe.

Restent :
- b38101b, qui attend l'erreur sur la dernière déclaration de la partie et non sur l'incomplet ;
- b38101c, dont le paquetage générique a une partie privée incomplète et aucun corps.

**Actuel générique.** Un type incomplet non encore complété n'est pas un actuel de type formel (b38105b).

**Opérations d'un accès à un incomplet** (b38106a/b) : leur disponibilité dépend du lieu de la déclaration complète (LRM 3.8.1, 7.4.2), modèle non fait.

## 4. Types dérivés et vues privées (LRM 3.4, 7.4.2)

**Parent dérivé dans la même partie visible (3.4).** Un type dérivé, ou un type numérique (dérivé d'un type prédéfini), déclaré dans la partie visible d'un paquetage ne peut être le parent d'un autre type dérivé dans cette partie visible, paquetages internes compris (`DERIVED TYPE DECLARED IN THIS VISIBLE PART CANNOT BE A PARENT TYPE HERE`, b34017a/b). `NOD_WALK` empile le paquetage dont il parcourt la partie visible (`PARTIES_VISIBLES`, dans `WALK_HEADER`). `VERIFIER_PARENT_DERIVE` compare la région du parent à la pile. Un type formel générique, déclaré dans la partie formelle, est exclu (bc3302b, refusé à tort par un premier essai).

**Attributs sur une vue privée.** `FIRST`, `LAST`, `LENGTH`, `RANGE` d'un préfixe dont la structure vue d'ici (`GET_BASE_STRUCT`, qui suit la visibilité du type complet) est privée : `ATTRIBUTE NOT AVAILABLE FOR A PRIVATE TYPE` (b34009b/e/h/k : type dérivé d'un privé, vu hors de son paquetage).

**`T'CONSTRAINED`.** Le préfixe type doit désigner un type privé : un type déclaré privé, un formel privé, ou un type qui en dérive (`ATT_WALK.TYPE_PRIVE`). `IS_PRIVATE_TYPE` répondait aussi pour une tâche ou un tableau de privés limités (b34005q/t, b34007e/h).

## 5. Défauts d'instance de l'expanseur (relevés au lot 99)

- **Agrégat d'article à composant d'un type formel** (`(C => X)`, `C : T`). Dans le générique, l'expression n'était pas résolue : `AGGRESO.GET_SUBTYPE_OF_ID` remplaçait le sous-type privé du composant par son type complet, vide pour un formel. L'instance héritait d'un `SM_DEFN` vide (`CODE_USED_OBJECT_ID : DN_VOID`). Le type complet n'est pris que s'il existe. Essais `genrec`, `genv`, `genw`.
- **`NEW T'(X)`, `T` sous-type article contraint** (actuel `CREC`) : TROU `CODE_QUALIFIED_ALLOCATOR`. La copie de bloc (`BLKMOV`) traite le sous-type contraint d'un article statique, longueur `.size` du record de base ; l'article dynamique avait déjà sa voie. Essai `genr`.
- **`RETURN A (1)`, `RETURN E.C` d'un composant de sous-type tableau contraint nommé** : TROU `CODE_RETURN` (« source référence de composant »). La référence laisse l'adresse des données ; un doublet anonyme `{ @données, use__info du sous-type }` est formé comme dans `WRAP_COMPOSITE_ACTUAL_DOUBLET`. Essai `retc` (fonctions non génériques ; il échouait au lot 99).

Reste : dans une instance, `RETURN A (1)` où `A` est d'un formel tableau contraint dont le composant est un type formel. La copie du sous-type formel n'est pas élaborée (`CD_LEVEL` absent, `CODE_INDEXED` ; essai `genq`).

## 6. Témoin

`legal100.ada` (nouveau) : formes légales voisines (`temoins_lot100.md`). Il échoue avec le lot 99 (deux des défauts du § 5), et passe avec le lot 100.

En chemin, il a révélé un défaut ancien : `PT'CONSTRAINED`, `PT` formel privé instancié par `DREC` (article à discriminant par défaut, non contraint), vaut TRUE au lieu de FALSE (LRM 7.4.2). Le témoin ne garde que le cas contraint (`CREC`).

## 7. Validation

Critère d'acceptation, avec T1 `T1_100i` (gnat) et T2 `T2_100i`, contre le lot 99 (`camp_99m`, `camp_99mt2`, `camp_99m_a`, `resultats_b_lot99.tsv`, point fixe 11 748 624).

| Contrôle | Résultat |
|---|---|
| Série C, T1 (`camp_100i`) | 1 614 / 1 614, 0 perdu |
| Série C, T2 (`camp_100it2`) | 1 614 / 1 614, 0 perdu |
| Série A (`camp_100i_a`) | 92 / 99, 0 perdu |
| Série B (`camp_100i`, `--jobs 2`) | 893 + 13 justes, 0 plantage, 0 refus à tort ; `compare_b.py` : critère tenu |
| Témoins | 190 / 200 avec T1 et avec T2 (+ `legal100`) |
| Point fixe T2 = T3 | 11 786 776 octets (+38 152, code ajouté) |
| Deux compilateurs | `T_a` = T2t, `T_b` = T2t |
| fasmg `-p50` | 11 796 584 octets, 23 passes |

Les sources de TLALOC et du runtime passent les contrôles neufs sans retouche : la règle 3.4, que l'Ada 95 a levée, n'y est pas violée.

**Mise au point.**
- La première forme de `VERIFIER_PARENT_DERIVE` lisait `SM_DERIVED` sur le premier sous-type nommé ; il est porté par le type de base, d'où b34017a/b encore manqués. On passe par `GET_BASE_TYPE`.
- bc3302b passait de B_PASSED à B_PASSED_PLUS : un type formel (`TYPE INT IS RANGE <>`) était pris pour un type de la partie visible du générique.

## 8. Suite

Lignes `ERROR` encore manquées (251 B_MANQUE, 857 lignes). Pistes :
- 8.3 (visibilité, 51 lignes, 15 tests) ;
- 12.1 (formels génériques, 40, 11) ;
- 9.5 (entrées, 39, 11) ;
- 4.8 (allocateurs, une partie gagnée ici) ;
- 7.4 ;
- reprise après erreur de syntaxe : elle débloquerait b38003a/b, b38009a/b et d'autres, mais touche l'analyseur syntaxique.

Défauts de l'expanseur à reprendre : `PT'CONSTRAINED` d'un formel (§ 6), retour d'un composant de formel tableau dans une instance (§ 5).
