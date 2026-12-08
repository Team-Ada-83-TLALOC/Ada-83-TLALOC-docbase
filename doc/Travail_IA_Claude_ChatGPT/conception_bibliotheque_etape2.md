# Bibliothèque, étape 2 — la cohérence : note de conception

*7 décembre 2026, après le lot 109 (appliqué par l'utilisateur : T1, T2, T3 recompilés, `ADA__LIB.CAT` présent). Suite de `claude/etude_bibliotheque.md`, `claude/conception_bibliotheque_etape1.md` et `claude/conception_lot109.md`. Note à valider avant de coder. Lecture et mesures faites sur le commit local `7908421` (lot 109).*

## 1. But, et découpage proposé

L'étape 2 remplace l'ordre des estampilles par l'égalité des empreintes, et fait du catalogue l'autorité de la bibliothèque. En l'étudiant, deux sujets se séparent nettement :

- **2a — cohérence à la compilation et contrôle au BIND** (cette note, lot 110) : tout se décide dans le catalogue ; le code généré ne change pas.
- **2b — ordre d'élaboration et corps séparés** (note à part, après 2a) : demande que la spécification et le corps d'une unité aient chacun leur `.FINC`. C'est un changement de l'expanseur, de BIND et de l'assemblage, à mesurer par un prototype avant de s'engager (§ 9).

## 2. Constats

**L'estampille sert à trois choses** (`idl-lib_phase.adb`) :

1. dans `LOAD_UNIT`, le contrôle `estampille de la dépendance >= estampille de l'unité` → « ANOMALIE », `NAME_ERROR` ;
2. dans `PROCESS_WITH_CLAUSES`, reconnaître un `with` de l'unité en cours (`= CUR_TIMESTAMP`) ;
3. depuis le lot 109, valeur de la ligne `E` du catalogue.

**Pourquoi le contrôle existe.** Le fichier DIANA d'une unité contient des pointeurs vers les pages des unités de sa fermeture, translatés au chargement d'après la disposition qu'elles avaient quand l'unité a été compilée. Si une dépendance a changé, ces pointeurs sont faux. Ce qu'il faut garantir est donc exactement : *chaque dépendance est encore, à l'octet, celle que l'unité a vue*. L'ordre des estampilles n'en est qu'une approximation.

**Les fichiers DIANA sont reproductibles** (mesuré) :

| Comparaison | Fichiers `.DCL`, `.BDY`, `.SUB` | Différents |
|---|---:|---:|
| T2 et `T_a`, mêmes sources de TLALOC | 102 | 0 |
| T1 (gnat) et T2, runtime | 27 | 0 |
| lot 108 et lot 109, T2 | 100 | 83 |

La dernière ligne ne tient qu'aux estampilles : le lot 109 compile deux unités de plus avant `IDL`, et tous les compteurs suivants sont décalés.

**Un seul `.FINC` par unité.** Le corps réélabore sa spécification en ligne (`elab_spec:`) et écrit le même `<UNITE>.FINC` que la spécification. Recompiler la spécification seule efface donc le code du corps. Les sous-unités ont leur propre `.FINC`.

**Tests ACVC en cause.**

| Test | Aujourd'hui | Cause | Étape |
|---|---|---|---|
| ca1022a, ca3006c | « ANOMALIE » | un sous-programme sans spécification, recompilé après une unité qu'il nomme, relit son ancien `.DCL` comme spécification | 2a |
| ba3006a/b, ba3007a/b, ba3008a/b, ba3013a | manqués | unité obsolète non signalée sur le `with` ou le `separate` | 2a |
| ca3006d | FAILED | corps facultatif obsolète encore lié | 2a le refuse au BIND ; 2b l'écarte comme le test le veut |
| ca5006a | CODE échoue | corps qui se nomment l'un l'autre : inclusion récursive des `.FINC` | 2b |
| ca1105b | CODE échoue | sous-unité qui nomme son ancêtre par `with` : inclusion récursive | 2b (petit) |
| ca3009a, c86002a/b, ba1020*, ba1101b/e/f, ba2001a/c/e | divers | hors cohérence (erreurs attendues par le test, unité nommée `STANDARD`, règles du chapitre 10) | plus tard |

## 3. L'empreinte d'une unité

**`E` = hachage du contenu du fichier DIANA écrit**, calculé par `WRITE_LIB` sur les pages au moment où il les écrit (deux hachages de 25 bits, dix chiffres de base 32, comme l'empreinte du source). `XD_TIMESTAMP` reste dans le DIANA, toujours à 0 : pas de changement du schéma.

Pourquoi le contenu écrit plutôt qu'une formule (« source + empreintes des dépendances ») :

- c'est exactement la propriété physique à garantir (§ 2) ; aucune hypothèse sur le compilateur ;
- une recompilation à l'identique rend la même empreinte : **les dépendants restent à jour** (c'est le comportement de gnatmake, à la finesse du fichier) ;
- si un jour le DIANA n'était plus reproductible, l'empreinte changerait à chaque compilation : on recompilerait trop, jamais trop peu.

Coût : 13 Mo de DIANA pour tout TLALOC, hachés une fois chacun ; négligeable.

## 4. La règle de validité

Le catalogue garde, pour chaque unité, ses dépendances directes et l'empreinte de chacune au moment de la compilation (lignes `D`, lot 109). Les empreintes des dépendances sont relevées **à l'écriture** (`NOTER_UNITE`), dans le catalogue, et non plus passées par `LIB_PHASE`.

> Une unité est **à jour** si chacune de ses dépendances directes est au catalogue, porte encore l'empreinte notée, et est elle-même à jour. Sinon elle est **obsolète**.

- La règle est récursive, mémorisée par entrée pendant une exécution. Elle couvre la fermeture entière : si une dépendance directe n'a pas changé, sa propre liste n'a pas changé non plus.
- **L'état n'est plus rangé, il est calculé** : rien à marquer quand une unité est recompilée, donc rien qui puisse rester faux. `LIST` affiche l'état calculé et sa cause (« obsolète : P.DCL recompilée »). La ligne `A` ne sert plus qu'à l'état `N` de l'étape 3.
- **Le catalogue fait foi** : un fichier DIANA sans entrée n'est pas dans la bibliothèque.
- **Unités de la compilation en cours.** Dès `LIB_PHASE`, elles sont marquées « en cours » au catalogue en mémoire. Toute unité de bibliothèque qui en dépend est obsolète pour cette compilation, **même si l'empreinte finale se révèle inchangée** : l'unité en cours est en mémoire sous une autre disposition que son fichier, les pointeurs d'un dépendant chargé du disque y seraient faux. C'est ce que le contrôle actuel refuse déjà.

## 5. À la compilation (`LIB_PHASE`)

| Site | Aujourd'hui | Étape 2a |
|---|---|---|
| `LOAD_UNIT`, `LOAD_WITHED_UNIT` | contrôle des estampilles, « ANOMALIE », `NAME_ERROR` | retiré ; `LOAD_UNIT` consulte le catalogue pour l'unité demandée : absente ou obsolète → `TREE_VOID`, cause notée |
| `PROCESS_WITH_CLAUSES` | « WITHED UNIT NOT FOUND » | si obsolète : erreur **située sur le nom** du `with`, « UNIT P IS OBSOLETE - Q WAS RECOMPILED » |
| `TREAT_SUBUNIT_PARENTS` | « SOUS-UNITE ANCETRE INTROUVABLE » | idem, située sur le nom du parent dans `separate (…)` |
| `TREAT_BODY_SPEC` | charge `<UNITE>.DCL` puis l'écarte si ce n'est pas une déclaration | le genre du catalogue est lu **avant** : un `.DCL` de genre `CR` (corps tenant lieu de spécification) n'est pas chargé — c'est le défaut de ca1022a ; une vraie spécification obsolète est une erreur |
| `CHARGER_CORPS`, `CHARGER_SOUS_UNITES` (génériques par copie) | charge le `.BDY` | corps obsolète = corps non disponible (refus LRM 10.3 existant) |
| `PROCESS_WITH_CLAUSES` | `with` de l'unité en cours reconnu par l'estampille | reconnu par l'identité du nœud |
| `START_LIB_PHASE`, `READ_LIB_CTL_FILE`, `REGENERATE_LIB_CTL_FILE`, `MAKE_FILE_SYM` (branche des noms courts), `DN_LIB_INFO` | compteur `T`, lignes `U`/`S` mortes | retirés ; **`ADA__LIB.CTL` n'est plus lu ni écrit**, la limite de 32 767 disparaît |

**Spécification recompilée.** Compiler la spécification d'une unité **retire du catalogue l'entrée de son corps**. Raison : le `.FINC` commun vient d'être récrit sans le code du corps (§ 2) ; le catalogue doit dire la vérité physique. Le corps est donc à recompiler même si la spécification n'a pas changé, comme aujourd'hui. L'étape 2b lèvera cette contrainte.

## 6. Au BIND

BIND lit le catalogue et parcourt la fermeture du programme principal : dépendances directes de chaque unité, corps de chaque spécification, sous-unités de chaque corps.

- Unité principale absente du catalogue, ou une unité obsolète dans la fermeture : messages (« P.BDY OBSOLETE - Q.DCL WAS RECOMPILED »), **aucun fichier principal écrit**.
- Sinon, le fichier principal est écrit comme aujourd'hui.

C'est le gain de sûreté principal : aujourd'hui, un programme principal non recompilé après la modification d'un paquetage qu'il nomme est lié sans avertissement, avec des déplacements périmés.

Limites de 2a, levées en 2b : un corps exigé mais absent n'est toujours vu qu'à l'assemblage (le catalogue ne dit pas encore qu'un corps est exigé) ; un corps **facultatif** obsolète fait refuser le BIND au lieu d'être écarté (ca3006d).

## 7. Commandes

- `LIST` : état calculé et cause.
- `REMOVE unit` : retire l'entrée et les fichiers de l'unité (`.DCL`, `.BDY`, `.SUB`, `.FINC`, `.WFINC`) ; ses dépendants deviennent obsolètes par la règle, sans autre action.

## 8. Format, amorçage, vérification

- **Version `V 2`** du catalogue : le sens de `E` change. Un catalogue `V 1` donne « BIBLIOTHEQUE A RECONSTRUIRE ».
- Amorçage : le T2 du lot 109 compile le lot 110 à l'ancienne manière (compteur, `V 1`) ; le compilateur obtenu reconstruit tout, comme à chaque lot. `comp_PREDEFS` et les scripts n'ont plus à écrire `ADA__LIB.CTL` (ils peuvent continuer : le fichier est ignoré).
- Attendu : C +2 (ca1022a, ca3006c), B +7 (ba30*) ; ca3006d passe de FAILED à un refus du BIND.
- **Risque à mesurer** : un test qui passe aujourd'hui en liant une unité obsolète. Les campagnes le diront ; un tel test serait à examiner, pas à rattraper par une exception.
- Vérifications propres au lot : mêmes fichiers DIANA à l'octet entre T1 et T2 (estampille à 0) ; catalogue identique T1 / T2 ; deux lots successifs donnent les mêmes empreintes pour les sources inchangés ; essais de recompilation (spécification modifiée, inchangée, corps seul, sous-unité, générique instancié) avec l'état attendu de chaque dépendant.

## 9. Ce que 2a prépare

- **2b.** Spécification et corps dans deux `.FINC` ; BIND écrit lui-même la liste ordonnée des inclusions (LRM 10.5, `PRAGMA ELABORATE`), ce qui supprime les inclusions gardées imbriquées, écarte un corps facultatif obsolète, permet les corps qui se nomment l'un l'autre, et vérifie les corps exigés et les sous-unités attendues (drapeaux `X` du catalogue). Piste pour ne pas toucher au codage : en compilant le corps, l'expanseur recode la spécification comme aujourd'hui mais **sans l'écrire**, puis écrit le corps dans son propre fichier.
- **Étape 4, bibliothèques parentes.** Après 2a, deux bibliothèques se comparent (égalité d'empreintes). Il reste la recherche dans `CHEMIN_DE`, la lecture du catalogue des parentes, et les chemins des `.FINC`, que le BIND de 2b écrira.
- **Étape 3, `MAKE`.** La règle de validité est celle dont `MAKE` a besoin : recompiler ce qui est obsolète ou dont le source a changé, dans l'ordre des dépendances.

## 10. Questions

1. Le découpage 2a (cette note) puis 2b (corps séparés, ordre d'élaboration) : d'accord ?
2. L'empreinte `E` prise sur le contenu DIANA écrit, `XD_TIMESTAMP` laissé à 0 : d'accord ?
3. Le catalogue fait foi : un fichier DIANA sans entrée est ignoré. D'accord ?
4. Compiler une spécification retire l'entrée de son corps, jusqu'à 2b : d'accord ?
5. BIND refuse d'écrire le programme quand une unité de sa fermeture est obsolète : d'accord ?
6. Messages d'obsolescence en anglais, comme leurs voisins de `LIB_PHASE` (« UNIT P IS OBSOLETE - Q WAS RECOMPILED »), ou en français ?
