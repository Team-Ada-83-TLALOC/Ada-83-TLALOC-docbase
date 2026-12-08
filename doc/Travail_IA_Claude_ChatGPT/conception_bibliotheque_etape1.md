# Bibliothèque, étape 1 — le catalogue : note de conception

*7 décembre 2026. Suite de `claude/etude_bibliotheque.md`, dont l'orientation est validée (empreintes par égalité, découverte par lecture rapide, plusieurs unités par fichier, bibliothèques parentes souhaitées). Note à valider avant de coder. Lecture faite sur le dépôt à `89f70e8`.*

## 1. But et limites de l'étape

L'étape 1 **ajoute** un catalogue et une commande `LIST`. Elle ne change ni le contrôle des estampilles, ni BIND, ni un seul fichier produit (`.DCL`, `.BDY`, `.SUB`, `.FINC`). Critère : campagnes, témoins et point fixe inchangés ; seul le texte de TLALOC grandit.

Elle fixe en revanche le **format** et le **point d'accès unique** dont les étapes 2 à 4 ont besoin, bibliothèques parentes comprises.

## 2. Constats qui orientent le format

- Les lignes `U` et `S` d'`ADA__LIB.CTL` (noms courts `$$$`) ne sont plus produites : tous les appels de `MAKE_FILE_SYM` passent `.DCL`, `.BDY` ou `.SUB`, et la fonction rend alors directement `NOM_DE_FICHIER (PRI) & SEC`. Le fichier ne contient plus que `P` et `T`. La ligne `P` est écrite et jamais lue.
- **Le nom de fichier est déjà la clé unique d'une unité** : `TEXT_IO.DCL`, `TEXT_IO.BDY`, `IDL-LIB_PHASE.SUB`. Le catalogue la reprend telle quelle.
- Un corps de sous-programme sans spécification préalable est rangé en `.DCL` (`LOAD_RELOC_LIB_BLOCKS`). L'extension ne dit donc pas le genre : il faut le noter.
- Une spécification et son corps écrivent le **même** `<UNITE>.FINC` (100 unités, 88 `.FINC` dans `bin/ADA__LIB`). À retenir pour l'étape 2.
- `ADA__LIB.CTL` est réécrit à la fin de `LIB_PHASE`, donc avant l'analyse sémantique : le compteur avance même si la compilation échoue. Le catalogue, lui, ne doit décrire que des unités **écrites** : il est mis à jour à la fin de `WRITE_LIB`.
- Le texte source est lu ligne à ligne en un seul lieu, `PAR_PHASE.GET_TOKEN.GET_SOURCE_LINE` : c'est là que se calcule l'empreinte du source.
- **Correction à l'étude** (§ 4, étape 3) : le pilote lit **une** commande par exécution (`GET_LINE` unique dans `TLALOC`). Il n'enchaîne pas les `COMPILE`. La manière dont `MAKE` enchaînera les compilations (boucle dans le même processus, ou relance du compilateur par `APPELS_SYSTEME`) reste à étudier à l'étape 3 ; elle ne pèse pas sur le catalogue.

## 3. Le fichier `ADA__LIB.CAT`

**Un fichier neuf**, à côté d'`ADA__LIB.CTL`, qui reste tel quel pendant l'étape 1 (lignes `P` et `T`). Raisons : l'étape reste une pure addition ; un compilateur du lot précédent, qui lirait un `.CTL` au format nouveau, s'y perdrait (son lecteur avance caractère par caractère sur les lignes inconnues). À l'étape 2, le compteur disparaît et `ADA__LIB.CTL` avec lui.

Texte, une information par ligne, lettre en première colonne, comme le `.CTL` actuel. Lu par `GET_LINE` ; un nom peut contenir des blancs (chemin de source) puisqu'il occupe la fin de la ligne.

```
V 1
L ../runtime/ADA__LIB/
U TEXT_IO.BDY
N TEXT_IO
G CP
F ../src/runtime/text_io.adb
H 3K7QA01FNB
E 57
A J
D TEXT_IO.DCL 41
D IO_EXCEPTIONS.DCL 12
D APPELS_SYSTEME.DCL 30
U TEXT_IO.DCL
…
```

| Ligne | Sens | Remplie à l'étape |
|---|---|---|
| `V n` | version du format ; un lecteur refuse une version qu'il ne connaît pas (« bibliothèque à reconstruire ») | 1 |
| `L chemin` | bibliothèque parente, en lecture seule ; plusieurs lignes, dans l'ordre de recherche | lue et listée en 1, exploitée en 4 |
| `U fichier` | ouvre une entrée ; clé : le nom de fichier DIANA | 1 |
| `N nom` | nom d'unité complet (255 caractères possibles ; pour une sous-unité, `PARENT.S1.S2`) | 1 |
| `G genre` | deux lettres, voir ci-dessous | 1 |
| `F source` | fichier source, tel que donné à `COMPILE` (relatif au projet, ou absolu) | 1 |
| `H empreinte` | empreinte du texte source (du fichier entier) | 1 |
| `E empreinte` | empreinte de l'unité compilée, comparée par égalité seulement | 1 : la valeur de `XD_TIMESTAMP` ; redéfinie en 2 |
| `A état` | `J` à jour, `O` obsolète, `N` connue par lecture rapide et jamais compilée | 1 : toujours `J` ; `O` en 2, `N` en 3 |
| `D fichier empreinte` | dépendance **directe** et l'empreinte qu'elle avait à la compilation | 1 |
| `X …` | drapeaux pour BIND et MAKE (corps exigé, souches attendues, `PRAGMA ELABORATE`) | 2 et 3 ; lettre réservée |

**Genre `G`**, première lettre la nature, seconde la sorte :

- nature : `S` spécification, `C` corps, `U` sous-unité ;
- sorte : `P` paquetage, `R` sous-programme, `G` générique, `I` instanciation.

Un corps de sous-programme tenant lieu de spécification est `CR` dans un fichier `.DCL`.

**Dépendances directes** : les unités nommées par un `with`, la spécification d'un corps, le parent d'une sous-unité, et les corps de génériques chargés pour la copie (lots 68 à 78). Ce sont exactement les appels de premier niveau à `INTEGRER_EN_FERMETURE_DES_WITH`. La fermeture transitive, que le DIANA garde déjà, se recalcule depuis le catalogue ; l'écrire ferait un fichier d'environ 400 Ko pour TLALOC, relu et réécrit à chaque compilation.

**Plusieurs unités par fichier** : chacune a son entrée, avec le même `F` et le même `H`. Une modification du fichier rend toutes ses unités à recompiler, ce qui est la réalité : on ne compile pas une unité d'un fichier sans les autres.

**Empreinte du source.** Deux hachages de 25 bits sur les caractères de chaque ligne et un séparateur de ligne, écrits en dix chiffres de base 32. C'est l'arithmétique d'`IDL.NOM_DE_FICHIER` (lot 76) : produits sous 2**31, donc même résultat avec gnat et avec TLALOC. Une date de fichier demanderait un appel système et donnerait de fausses alertes après un `touch` ou un `git checkout`.

## 4. Le module `CATALOGUE`

Paquetage de bibliothèque neuf (`src/ada_comp/catalogue.ads`, `.adb`), **écrit en entier** si tu en conviens : c'est du code neuf, sans ancre possible.

- Il ne dépend que de `TEXT_IO`. Pas de DIANA, pas de `STORE_SYM` : `LIST`, et plus tard `MAKE` et `BIND`, l'emploient sans ouvrir de fichier d'arbre. Il remplace à terme les nœuds `DN_LIB_INFO`.
- Données : une liste d'entrées, chaînes par `access STRING`, dépendances en liste.

Esquisse de la spécification :

```ada
package CATALOGUE is

          type ENTREE is private;
          AUCUNE                        : constant ENTREE;

          procedure OUVRIR              ( CHEMIN_BIBLIO :STRING );                    -- lit ADA__LIB.CAT (absent : catalogue vide)
          procedure ECRIRE;                                                           -- réécrit ADA__LIB.CAT

          procedure NOTER_SOURCE        ( SOURCE :STRING );                           -- source de la compilation en cours
          procedure HACHER_LIGNE        ( LIGNE :STRING );                            -- appelée pour chaque ligne lue

          procedure NOTER_UNITE         ( FICHIER, NOM :STRING; GENRE :STRING;
                                          EMPREINTE :STRING );                        -- crée ou remplace l'entrée
          procedure NOTER_DEPENDANCE    ( FICHIER, DE :STRING; EMPREINTE :STRING );

          function  CHERCHER            ( FICHIER :STRING )         return ENTREE;
          function  CHEMIN_DE           ( FICHIER :STRING )         return STRING;    -- répertoire où lire ce fichier
          procedure LISTER              ( MOTIF :STRING := ""; DEPENDANCES :BOOLEAN := FALSE );

private
          …
end CATALOGUE;
```

`CHEMIN_DE` est le **point d'accès unique** pour toute lecture dans une bibliothèque. À l'étape 1 il rend toujours le répertoire courant ; à l'étape 4 il cherche dans les parentes. Les écritures restent sur `IDL.LIB_PATH`.

## 5. Branchements dans l'existant (ancres et blocs)

| Fichier | Site | Ajout |
|---|---|---|
| `tlaloc.adb` | `DO_COMPILE` | `CATALOGUE.OUVRIR`, `NOTER_SOURCE (SOURCE)` avant `PAR_PHASE` |
| `idl-par_phase.adb` | `GET_SOURCE_LINE` | `CATALOGUE.HACHER_LIGNE (SLINE.BDY (1 .. SLINE.LEN))` |
| `idl-lib_phase.adb` | les quatre sites de premier niveau de `INTEGRER_EN_FERMETURE_DES_WITH` (`PROCESS_WITH_CLAUSES`, `TREAT_BODY_SPEC`, `TREAT_SUBUNIT_PARENTS`, `CHARGER_CORPS`) | `NOTER_DEPENDANCE` |
| `idl-write_lib.adb` | fin de `WRITE_UNIT`, puis fin de `WRITE_LIB` | `NOTER_UNITE` pour chaque unité écrite ; `ECRIRE` une fois |
| `tlaloc.adb` | `DEFINE_LANGUAGE`, aiguillage | verbe `LIST [/DEPEND] [unit]`, `DO_LIST` |
| `bin/comp_PREDEFS`, `bin/comp_TLALOC` | remise à zéro ; ordre | `rm -f ./ADA__LIB/ADA__LIB.CAT` ; deux lignes `catalogue.ads`, `catalogue.adb` avant `idl.ads` |

Les dépendances sont notées dans `LIB_PHASE` contre le fichier de l'unité en cours, et ne sont retenues au catalogue que si `WRITE_LIB` écrit l'unité.

`_standrd.ads` saute `LIB_PHASE` mais passe par `WRITE_LIB` : il a son entrée, sans dépendance.

## 6. Bibliothèques parentes : jugement

Ce que demande une parente, site par site :

| Besoin | Difficulté | Où |
|---|---|---|
| Trouver le DIANA d'une unité parente | faible : `LOAD_UNIT` ouvre par `CHEMIN_DE` | étape 1 (accès unique), étape 4 (recherche) |
| Comparer une unité courante à une unité parente | nulle une fois les empreintes par égalité en place ; **impossible** avec le compteur `T`, propre à chaque bibliothèque | étape 2 |
| Trouver le `.FINC` d'une unité parente à l'assemblage | moyenne : les `include` gardés sont sans chemin ; `TARGET_CODE.LEX` préfixe par `LIB_PATH`, fasmg cherche à côté du fichier | réglé par le BIND de l'étape 2, qui écrira lui-même la liste des inclusions avec leur chemin |
| Masquage d'une unité parente par une unité courante | à refuser d'abord | étape 4 |

Conclusion : pas maintenant, mais sans surcoût plus tard. Les parentes dépendent de l'étape 2, et après elle il ne reste que la recherche dans `CHEMIN_DE` et un contrôle de masquage. L'étape 1 les prépare par trois choix : la ligne `L`, l'accès unique en lecture, et une empreinte `E` opaque comparée par égalité.

## 7. Vérification du lot

- `LIST` après `comp_PREDEFS` puis après `comp_TLALOC` : autant d'entrées que de fichiers `.DCL`, `.BDY`, `.SUB` ; chaque `D` désigne une entrée existante.
- Un témoin à plusieurs unités par fichier (`genbib1`) : entrées distinctes, même `F` et même `H`.
- Même catalogue, à l'octet, écrit par T1 et par T2 sur les mêmes sources (empreintes comprises).
- Critère habituel : campagnes C, A, B sans transition, témoins, point fixe, `T_b` = T2t ; `T_a` = T2t attendu (aucun code généré ne change).

## 8. Questions

1. Un fichier neuf `ADA__LIB.CAT` pendant l'étape 1, plutôt que d'étendre `ADA__LIB.CTL` : d'accord ?
2. Le module `CATALOGUE` écrit en entier (les branchements du § 5 restant en ancres et blocs) : d'accord ?
3. Noms : `CATALOGUE`, `ADA__LIB.CAT`, verbe `LIST` — ou d'autres ?
4. Le chemin du source est gardé tel que donné à `COMPILE`. Cela suppose que `MAKE` soit lancé du même projet. Préfères-tu un chemin rendu absolu ?
