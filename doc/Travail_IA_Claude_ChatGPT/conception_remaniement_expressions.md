# Remaniement de `EXPANDER.EXPRESSIONS` — note de découpage

*29 novembre 2026, sur l'état du lot 55 (`expander-expressions.adb` : 9 468 lignes). À valider avant de toucher au code.*

## But et règle

Rendre le paquetage lisible par un humain avec les moyens de l'Ada 83 : paquetages internes à spécification courte, corps `separate`, état encapsulé dans le corps qui s'en sert. Le remaniement est **purement mécanique** :
- les corps déplacés ne changent pas d'un caractère, à la qualification près de quelques appels entre catégories (par exemple `AGREGATS.CODE_ARRAY_AGGREGATE_OPERAND`) ;
- aucune ligne de code généré ne doit changer.

## Constat

Analyse des 72 sous-programmes de premier niveau et de leurs appels :

| Catégorie | Contenu | Lignes |
|---|---|---|
| noyau | `CODE_EXP`, `CODE_NAME`, `CODE_EXP_EXP`, `CODE_USED_*`, `CODE_VC_ID`, `CODE_ALL`, `CODE_SELECTED`, `CODE_SLICE`, adresses (`CODE_OBJECT_ADDRESS`, `CODE_COMPOSITE_DATA_ADDRESS`), littéraux, court-circuit, parenthèses, `IS_GENERIC_FORMAL_*`, outils de tableaux (`PREFIXE_ACCES_TABLEAU`, `CODE_INFO_ACCES`, `CHAMP_EN_TETE`, `COMP_SIZE_BITS`) | 1 588 |
| agrégats | `CODE_AGGREGATE`, `CODE_ARRAY_AGGREGATE` (1 344), `CODE_ARRAY_AGGREGATE_OPERAND` (748), `CODE_AGREGAT_TABLEAU_DYNAMIQUE`, `CODE_ARRAY_AGGREGATE_DYNAMIC`, `CODE_VALEUR_COMPOSANT_DYNAMIQUE`, `NB_DIMENSIONS_DE`, `BORNES_CHOIX` | 3 287 |
| conversions et appartenance | `CODE_CONVERSION`, `CONTROLE_CONVERSION_TABLEAU`, `CODE_QUALIFIED`, `CODE_RANGE_MEMBERSHIP`, `CODE_TYPE_MEMBERSHIP`, `TEST_BORNES`, `TEST_DISCRIMINANTS`, `CODE_SCALAR_SUBTYPE_BOUND` | 1 059 |
| opérandes composites | `CODE_ARRAY_OPERAND`, `CODE_COMPOSITE_OPERATOR`, `CODE_DOUBLET_DYNAMIQUE`, `CODE_COPIE_RECORD_DYNAMIQUE`, `CODE_COPIE_TABLEAU`, `CODE_AFFECTATION_EN_TETE` | 830 |
| appels de fonctions | `CODE_FUNCTION_CALL`, `PREPARE_FUNCTION_RESULT_PLACE`, `PREPARE_ARRAY_RESULT_PLACE` | 737 |
| contrôles et contraintes | `CODE_RANGE_CHECK`, `CODE_ACCESS_CONSTRAINT_CHECK`, `CODE_ZERO_DIVIDE_CHECK`, `CODE_CONTROLE_TYPE_DE_BASE`, `CODE_DISCRETE_RANGE_BOUND`, `ELABORER_DISCRIMINANTS`, `CODE_VALEUR_DISCRIMINANT`, `EST_STATIQUE`, `PROPRIETAIRE` | 716 |
| allocateurs | `CODE_QUALIFIED_ALLOCATOR`, `CODE_SUBTYPE_ALLOCATOR`, `ALLOUER_*`, `ECRIRE_EN_TETE`, `COMPATIBILITE_INDICES` | 594 |
| fixes | `CODE_STATIC_FIXED_VALUE`, `VALEUR_FIXE_STATIQUE`, `CODE_FIXED_MUL_DIV_CONVERSION`, `EMIT_FIXED_RESCALE`, `EMIT_DIVISEUR_EXACT`, `TERME_SMALL` | 282 |

Les **variables globales** du corps ne servent qu'aux agrégats : le contexte d'écriture dans un composant dynamique (`DESC_AGG_VAR`, `DESC_AGG_LEN`, `AGG_APPARTENANCE`) et le bloc info d'un opérande multidimensionnel (`INFO_AGG_VAR`, `INFO_AGG_LEN`, `INFO_AGG_CTX`, `CHOIX_EVALUE`). La seule exception est `DEUX_PUISSANCE_62`, qui ne sert qu'aux fixes.

Entre catégories, les appels passent presque tous par des sous-programmes déjà déclarés dans la spécification d'`EXPRESSIONS` (`CODE_EXP`, `CODE_RANGE_CHECK`, `CODE_ARRAY_OPERAND`, …), donc visibles de toute sous-unité. Seules **sept** références locales traversent une frontière :
- `CODE_ARRAY_AGGREGATE_OPERAND` et `NB_DIMENSIONS_DE` (agrégats), utilisés par les opérandes et les conversions ;
- `CODE_COMPOSITE_OPERATOR` (opérandes), utilisé par les appels ;
- `PREPARE_FUNCTION_RESULT_PLACE` (appels), utilisé par `CODE_SELECTED` ;
- `CODE_FIXED_MUL_DIV_CONVERSION`, `EMIT_FIXED_RESCALE` et `TERME_SMALL` (fixes), utilisés par les conversions.

S'y ajoutent les quatre outils du noyau déjà déclarés d'avance en tête du corps.

## Proposition

1. **Sept paquetages internes**, chacun avec une spécification courte dans le corps d'`EXPRESSIONS` et un corps `separate`, comme `ATTRIBUTS` aujourd'hui :

| Paquetage | Fichier | Spécification (ce que les autres voient) | Lignes |
|---|---|---|---|
| `AGREGATS` | `expander-expressions-agregats.adb` | `CODE_AGGREGATE`, `CODE_AGREGAT_TABLEAU_DYNAMIQUE`, `CODE_VALEUR_COMPOSANT_DYNAMIQUE`, `BORNES_CHOIX`, `CODE_ARRAY_AGGREGATE_OPERAND`, `NB_DIMENSIONS_DE` | ≈ 1 200 |
| ↳ sous-unité de `AGREGATS` | `expander-expressions-agregats-code_array_aggregate.adb` | (interne) | 1 344 |
| ↳ sous-unité de `AGREGATS` | `expander-expressions-agregats-code_array_aggregate_operand.adb` | (déjà dans la spécification) | 748 |
| `CONVERSIONS` | `expander-expressions-conversions.adb` | `CONTROLE_CONVERSION_TABLEAU`, `CODE_CONVERSION`, `CODE_QUALIFIED`, `CODE_RANGE_MEMBERSHIP`, `CODE_TYPE_MEMBERSHIP` | ≈ 1 070 |
| `COMPOSITES` | `expander-expressions-composites.adb` | `CODE_ARRAY_OPERAND`, `CODE_COMPOSITE_OPERATOR`, `CODE_DOUBLET_DYNAMIQUE`, `CODE_COPIE_RECORD_DYNAMIQUE`, `CODE_COPIE_TABLEAU`, `CODE_AFFECTATION_EN_TETE` | ≈ 840 |
| `APPELS` | `expander-expressions-appels.adb` | `CODE_FUNCTION_CALL`, `PREPARE_FUNCTION_RESULT_PLACE` | ≈ 750 |
| `CONTROLES` | `expander-expressions-controles.adb` | `CODE_RANGE_CHECK`, `CODE_ZERO_DIVIDE_CHECK`, `CODE_CONTROLE_TYPE_DE_BASE`, `CODE_DISCRETE_RANGE_BOUND`, `ELABORER_DISCRIMINANTS`, `CODE_VALEUR_DISCRIMINANT` | ≈ 730 |
| `ALLOCATEURS` | `expander-expressions-allocateurs.adb` | `CODE_QUALIFIED_ALLOCATOR`, `CODE_SUBTYPE_ALLOCATOR` | ≈ 600 |
| `FIXES` | `expander-expressions-fixes.adb` | `CODE_STATIC_FIXED_VALUE`, `VALEUR_FIXE_STATIQUE`, `CODE_FIXED_MUL_DIV_CONVERSION`, `EMIT_FIXED_RESCALE`, `TERME_SMALL` | ≈ 290 |

   Le corps d'`EXPRESSIONS` garde le noyau : environ **1 800 lignes**, spécifications et points d'entrée compris. Toutes les spécifications internes sont placées en tête, avant les souches : chaque sous-unité voit toutes les autres (appels mutuels permis, comme aujourd'hui).

2. **État encapsulé.**
   - Les sept variables des agrégats passent dans le corps d'`AGREGATS`, invisibles ailleurs. Ses deux sous-unités les voient, car elles sont déclarées avant leurs souches. Le protocole « posé par `EMIT_ONE_COMPONENT` ou `CODE_VALEUR_COMPOSANT_DYNAMIQUE`, consommé par `CODE_ARRAY_AGGREGATE` » devient interne au paquetage.
   - `DEUX_PUISSANCE_62` passe dans `FIXES`.
   - Le corps d'`EXPRESSIONS` n'a plus de variable.

3. **Points d'entrée publics.** Un sous-programme de la spécification d'`EXPRESSIONS` (dans `expander.adb`) doit avoir son corps dans le corps d'`EXPRESSIONS` : l'Ada 83 n'a pas de renommage tenant lieu de corps. Les 18 sous-programmes publics déplacés y gardent donc un corps d'une instruction, qui appelle le paquetage interne :

   ```ada
   procedure CODE_AGGREGATE ( AGGREGATE, TYPE_SPEC :TREE; DST_SLICE_RANGE :TREE := TREE_VOID ) is
   begin
     AGREGATS.CODE_AGGREGATE( AGGREGATE, TYPE_SPEC, DST_SLICE_RANGE );		--| voir AGREGATS
   end CODE_AGGREGATE;
   ```

   À l'intérieur d'un paquetage, le nom interne cache l'homographe externe : les appels récursifs (`CODE_AGGREGATE` dans `AGREGATS`) restent directs, sans changer le texte.

4. **Partie privée de la spécification.** Sept sous-programmes de la partie privée ne servent qu'à l'intérieur d'`EXPRESSIONS` : `CODE_FUNCTION_CALL`, les deux allocateurs, `CODE_CONVERSION`, `CODE_QUALIFIED` et les deux appartenances. Ils passent dans leur paquetage interne et sortent de la partie privée (`expander.adb`). `CODE_EXP_EXP` et `CODE_NAME` les appellent alors qualifiés (`APPELS.CODE_FUNCTION_CALL`) : on lit au site d'appel où se trouve le code.

5. **`comp_TLALOC`** : les nouveaux fichiers, dans l'ordre parent puis sous-unités (après `expander-expressions.adb`). Pour T1, gnatmake les trouve par leur nom.

6. **Hors de cette étape** (à décider ensuite) :
   - `CODE_RECORD_EQUALITY`, sous-unité directe d'`EXPRESSIONS` aujourd'hui, irait logiquement sous `COMPOSITES`. Je ne la déplace pas sans ton accord : c'est ton découpage ;
   - remplacer le contexte des agrégats (variables posées puis consommées) par un paramètre explicite de `CODE_AGGREGATE` : plus clair encore, mais cela change des signatures, donc ce n'est plus mécanique.

## Méthode

- Un script découpe le fichier selon la table : bornes de chaque corps, ordre d'origine conservé dans chaque paquetage, commentaires d'en-tête et cartouches de séparation emportés avec le corps.
- J'écris à la main les spécifications internes, les points d'entrée et les en-têtes de fichiers (cartouche SPDX, `separate ( EXPANDER.EXPRESSIONS )`, `package CODI renames EXPANDER.UTILS; use CODI;`), dans le style des fichiers existants, tabulations à 10.
- Puis on compile T1 (gnat) et T1 compilé par TLALOC, et on corrige les qualifications que le compilateur réclame.

## Critère d'acceptation

1. **Aucun code généré changé**, vérifié de trois façons :
   - les nouvelles sources de TLALOC, compilées par le T1 du lot 55 et par le nouveau T1, donnent le même T2 octet pour octet ;
   - les `.FINC` de tous les tests ACVC lancés sont identiques entre l'ancien et le nouveau compilateur (script de comparaison) ;
   - mêmes verdicts ACVC, à la perte près de cc1304b, qui alterne d'une campagne à l'autre.
2. Point fixe T2 = T3 avec les nouvelles sources.
3. Les 96 témoins passent avec T1 et T2.

## Livraison

Le format habituel, ancre et blocs, ne convient pas ici : il s'agit de déplacer 7 600 lignes sans les modifier. Je propose :
- les **nouveaux fichiers entiers** ;
- pour `expander-expressions.adb`, `expander.adb` et `comp_TLALOC`, un document ancre/blocs limité aux parties écrites à la main (spécifications internes, souches, points d'entrée, partie privée). Les blocs retirés y sont seulement désignés (« du cartouche de `CODE_ARRAY_AGGREGATE` jusqu'à `end CODE_ARRAY_AGGREGATE;` »), pas recopiés ;
- le `.patch` complet ;
- une table d'origine : pour chaque sous-programme déplacé, ses lignes dans l'ancien fichier et son nouveau fichier.

## Questions de validation

- (a) Le découpage en sept paquetages internes (noms et contenu de la table) te convient-il ? `AGREGATS` avec deux sous-unités pour ses deux grosses procédures ?
- (b) Points d'entrée d'une instruction pour les 18 publics, et retrait de la partie privée des 7 sous-programmes devenus internes : d'accord ?
- (c) On déplace `CODE_RECORD_EQUALITY` sous `COMPOSITES`, ou on la laisse où elle est ?
- (d) Livraison en fichiers entiers pour les parties déplacées : d'accord pour cette fois ?
- (e) Remplacer le contexte des agrégats par un paramètre explicite : plus tard, comme étape à part, ou pas du tout ?
