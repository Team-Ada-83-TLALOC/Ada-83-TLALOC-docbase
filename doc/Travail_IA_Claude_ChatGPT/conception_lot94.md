# Lot 94 : ordre d'élaboration, homographes, dérivés de formels, contrôle de variante (note de conception et de réalisation)

*4 et 5 décembre 2026. Lot convenu après le lot 93 : les quatre points « indispensables » de la série C, puis un premier examen des séries A et B. Prototype mesuré, livré avec la note.*

Les quatre points retenus sont ceux où TLALOC produisait du code faux sans rien dire, levait une exception à tort sur un programme légal, plantait, ou omettait un contrôle de sûreté. En les traitant, deux autres défauts sont apparus et sont corrigés aussi : `'AFT` d'un fixe et l'évaluation unique d'un choix d'agrégat.

## 1. Code faux sans message

### 1.1 Contraintes des composants, dans l'ordre des composants (c37010a)

```ada
TYPE REC1 IS RECORD
     A1 : R (D => F);
     B1 : STRING (1 .. F);
END RECORD;
```

LRM 3.7 : chaque déclaration de composant est élaborée à son tour. TLALOC élaborait d'abord les patrons des composants tableaux (`B1`), pendant la disposition, puis, plus loin, les contraintes de discriminants (`A1`, `__DC_A1_D`) et les bornes sans discriminant (`ELABORER_BORNES`). `A1.D` valait 2 et `B1'LAST` 1.

Correction (`CODE_RECORD_DECL`) : `UNE` et `DISCRS`, qui étaient dans `ELABORER_BORNES`, passent dans `INSERE_LES_CHAMPS` et sont appelées composant par composant, dans l'ordre du texte, variantes comprises. `ELABORER_BORNES` disparaît. Le code émis est le même, à sa place.

### 1.2 Homographe déclaré plus loin dans un paquetage (c83024a)

```ada
A : INTEGER := 2;
PACKAGE Q IS
     B : INTEGER := A;          -- le A englobant : Q.A n'est pas encore declare
     A : INTEGER := 5;
END Q;
```

Un objet d'un sous-programme, au même niveau, est nommé sans chemin (`A_disp`). Dans le namespace `Q`, fasmg résout ce nom en `Q.A_disp`. `B` recevait 0 (ici) ou une valeur sans rapport, sans aucun message. Le cas de c83024a est le même : le défaut `X : IN INTEGER := A` d'un formel générique est évalué dans le namespace de l'instance, qui contient le formel `A`.

Correction : CODI compte, par niveau, les namespaces de paquetage ouverts (`PAQUETAGES_OUVERTS`, `OUVRIR_PAQUETAGE`, `FERMER_PAQUETAGE`, `DANS_PAQUETAGE`). Ils sont ouverts par la spécification, par le corps et par le namespace `__A` d'une instance de sous-programme. Dans un tel namespace, `LOAD_MEM`, `STORE` et `CODE_OBJECT` émettent toujours le chemin complet. Le code machine est identique : seuls les noms de symboles changent.

## 2. CONSTRAINT_ERROR à tort : une évaluation par objet

LRM 3.2 : dans `A, B : T (E) := V`, l'indication de sous-type est évaluée pour chaque objet, avant sa valeur initiale, et une seule fois. TLALOC réévaluait la contrainte au moment du contrôle, donc après la valeur initiale. Le contrôle comparait alors deux valeurs différentes.

- **Objet d'un accès contraint à un record** (`L1, L2 : LINK (F (1)) := NEW CELL'(…)`, c32001d). `ELABORER_ACCES_ANONYME` évalue la contrainte une fois, la range dans `_L1__sta.__D_<discr>` (`ELABORER_DISCRIMINANTS`) et note l'objet (`NOTER_SOUS_TYPE_ANONYME`). `PROPRIETAIRE` rend cet objet, et `CODE_VALEUR_DISCRIMINANT` y relit les valeurs.
- **Objet d'un accès contraint à un tableau** (`A1 : ARR1_NAME (1 .. G) := NEW ARR1 (1 .. G1)`, c32107a G). Les bornes non statiques sont rangées dans `_A1__sta.FST_k / LST_k` et contrôlées là (`CODE_COMPATIBILITE_BORNES`). `CODE_ACCESS_CONSTRAINT_CHECK` les relit (`CONTRAINTE`).
- **Record initialisé par un appel** (`R1, R2 : PREC (G (5)) := INIT3 (5)`, c32001e) : `PRE_EVALUER_CONTRAINTE` (lot 93) sert maintenant aussi aux deux chemins « valeur quelconque » de `COMPILE_RECORD_VAR`, statique et dynamique.
- **Sous-type composant anonyme d'un tableau anonyme** (`A1 : ARRAY (1 .. F) OF INTEGER RANGE 1 .. H`, c32107a C et F). Ce sous-type n'était jamais élaboré : `H` n'était pas appelé, et aucun composant n'était contrôlé. `ELABORER_COMPOSANT_ANONYME` range ses bornes dans `_A1__sta` (FST, LST), comme `X : T RANGE A .. B` (lot 66). Le contrôle de gamme les y trouve. LRM 3.6.1 laisse libre l'ordre entre contrainte d'indice et sous-type composant ; le test admet les deux.
- **Choix intervalle d'un agrégat opérande** (`NEW VECTOR'(1 .. F => …)`). La borne `F` était évaluée trois fois : pour le bloc info, pour les bornes de l'agrégat, pour le compte. L'objet recevait 1 composant et l'agrégat en écrivait 3. `CODE_ARRAY_AGGREGATE_OPERAND` passe désormais le bloc info et le choix au remplissage (`CHOIX_DE_L_INTERVALLE`, comme en multidimensionnel au lot 36), et le compte relit `_FST_1`. La borne n'est plus évaluée qu'une fois.

**Limite connue, inchangée** (lot 66) : dans `A, B : …`, le nœud de sous-type est partagé. La note désigne le dernier objet élaboré. Un contrôle ultérieur sur `A` (une affectation `A := …`) lit donc les bornes de `B`.

## 3. Types dérivés d'un type formel générique

```ada
GENERIC
     TYPE FORM IS RANGE <>;
PACKAGE P IS
     TYPE DER_FORM IS NEW FORM;
```

À l'analyse du générique, `DER_FORM` n'a ni intervalle, ni taille, ni précision, ni littéraux : seul l'actuel les connaît. Le lot 67 l'avait noté sans le traiter (`COMPLETER_SCALAIRE`). L'expanseur plantait sur l'intervalle vide (cc1227a) ou sur `CD_IMPL_SMALL` d'un flottant (c38102e).

- **Frontal** (`GEN_SUBS`) : `COMPLETER_DERIVE_DE_FORMEL`, appelé sur chaque déclaration de type copiée (copie forcée d'un corps et chemin `DN_TYPE_DECL`). Pour un dérivé scalaire dont le parent, dans la copie, désigne l'actuel, il complète ce qui manque au type et à sa base : intervalle, précision, small, littéraux, taille. Le type d'abord incomplet (`TYPE D ; … TYPE D IS NEW FORM`) suit `XD_FULL_TYPE_SPEC`.
- **Entier** : l'intervalle n'est pas recopié par le frontal. `CODE_INTEGER_DECL` lit les bornes dans le patron du sous-type parent `_FORM` de l'instance (`SUBTYPE FORM IS actuel`), sans réévaluer les bornes de l'actuel. Il partage ensuite l'intervalle de l'actuel, pour les lecteurs statiques.
- **Conversion d'un littéral réel non plié** (`DER_FORM (3.0)` dans la copie) : `CVTFIR` manquait pour une source universelle réelle.
- **Flottant** : `'SMALL` non plié se calcule par le modèle (`CODE_FLOAT_MODEL ('S')`). `CODE_FLOAT_MODEL` et les attributs de fixe non pliés prennent la vue complète, donc le type incomplet aussi.

Gagné : cc1227a. c38102e ne plante plus mais échoue encore : `INC3'MANTISSA`, `INC3` incomplet puis dérivé d'un formel flottant, est plié dès l'analyse du générique avec les valeurs de `LONG_FLOAT` (53 au lieu de 18). C'est un défaut d'analyse du frontal (`IS_STATIC_SUBTYPE` à travers la vue incomplète), laissé pour plus tard. c37213l (dérivé d'un formel privé dont l'actuel est un record dynamique) reste en EXEC_PLANTE.

## 4. Contrôle de variante (c41304b)

LRM 4.1.3 : `R.C` lève CONSTRAINT_ERROR si `C` n'existe pas dans la variante courante de `R`. Ce contrôle n'existait pas : la lecture d'un composant absent rendait une valeur quelconque, et l'écriture écrasait un autre composant.

`VARIANTE_A_CONTROLER` cherche le chemin des variantes qui mènent au composant. Pour chacune, `DECLARATIONS.CODE_TEST_VARIANTE` (lot 34, désormais exportée) teste le discriminant sur l'objet. `CONTROLE_VARIANTE` émet `BF ce_raise_`. Le contrôle est posé pour un objet, un paramètre, un objet d'accès (après le contrôle de nullité) et une expression composite (appel de fonction…), en lecture comme en écriture. Il n'est pas posé pour un record représenté (TREE de TLALOC) ni pour des choix non statiques, qui sont impossibles (LRM 3.7.3).

Dans TLALOC lui-même, 59 contrôles s'ajoutent, tous dans `IDL.PAR_PHASE`. Ils expliquent l'écart `T_a` ≠ T2t (§ 6).

## 5. `'AFT` d'un fixe (frontal)

LRM 3.5.10 : `T'AFT` est le plus petit `N ≥ 1` tel que `10**N * T'DELTA ≥ 1`. `ATT_WALK` le calculait sur le small : 4 au lieu de 2 pour `DELTA 0.01` (small 2**-7). Le défaut est apparu dans le témoin `divers94`. La valeur pliée affecte notamment la largeur par défaut de `FIXED_IO.PUT`. Les 27 tests C qui emploient `'AFT` ou `FIXED_IO` passent avant et après.

## 6. Mesures

| Contrôle | Résultat |
|---|---|
| Campagne T1 (`camp_94n`, référence `camp_93h`) | 1 607 → **1 614** (+7), 0 perdu |
| Campagne T2 (`camp_94nt2`, référence `camp_93ht2`) | 1 607 → **1 614** (+7), 0 perdu |
| Divergence T1/T2 | c36202c seule (gnat, `'VALUE` hors INTEGER) |
| Point fixe T2 = T3 | 11 385 152 octets (+115 Ko) |
| Mêmes sources, deux compilateurs (T2 du lot 93) | `T_b` = T2t ; `T_a` (11 374 136) ≠ T2t : sans les 59 contrôles de variante neufs de `IDL.PAR_PHASE` et le sous-type composant anonyme `_SP__sta` |
| fasmg `-p50` | 11 394 960 octets, 23 passes |
| Témoins | 195, dont `ordre94` et `divers94` neufs : 185 / 195 avec T1 et avec T2 (les 10 sans verdict, comme avant) ; `ordre94` échoue et `divers94` plante avec le lot 93 |

Gagnés : c32001d, c32001e, c32107a, c37010a, c41304b, c83024a, cc1227a. c38102e passe de COMPIL_PLANTE à FAILED.

## 7. Séries A et B : premier examen

### 7.1 Harnais

- **Série A** : `campagne_acvc.py --serie a`. Les tests A s'exécutent et se jugent comme les tests C (REPORT). Le harnais accepte aussi `.ads` et `.adb`, la spécification avant le corps (a38199c).
- **Série B** : `b_campagne.py`, nouveau, qui reprend la base et l'exécutable d'une campagne C préparée. Un test B ne s'exécute pas. Chaque ligne marquée `-- ERROR:` doit être signalée, et aucune ligne `-- OK` ne doit l'être. Le harnais compile les fichiers du test, relève les lignes signalées (`NN:` suivi de `^ col`) et les confronte aux marques. Une erreur signalée de L−3 à L+1 couvre la marque de la ligne L, si aucune autre marque ne s'intercale.

  Verdicts :
  - `B_PASSED` : toutes les erreurs signalées, rien d'autre ;
  - `B_PASSED_PLUS` : idem, avec des erreurs en cascade sur des lignes non marquées ;
  - `B_ARRET_SYNTAXE` : l'analyse syntaxique s'arrête à la première erreur, et les marques suivantes ne sont pas examinées ;
  - `B_REFUS_OK` : une ligne légale est rejetée ;
  - `B_MANQUE` : une construction illégale est acceptée. Quand rien n'est signalé et que l'expanseur plante ensuite, c'est aussi un `B_MANQUE` ;
  - `COMPIL_PLANTE` : le frontal plante, souvent après avoir signalé des erreurs.

### 7.2 Série A (`camp_94n_a2`)

123 tests, dont 17 de tasking, 5 retirés et 2 non substitués. **92 / 99 lancés passent.**

| Test | Verdict |
|---|---|
| a39005g, ae2101c, ae2101h (`.dep`) | COMPIL_PLANTE (`idl.adb:406`, `idl.adb:506`) |
| a71004a, a74105b | COMPIL_PLANTE (`idl.adb:506`) |
| a74106a | CODE_KO : symbole `FST` dupliqué dans `_T2` |
| a74205e | TROU `CODE_SLICE`, forme de nom `DN_INDEXED` |

### 7.3 Série B (`camp_94n`, `RAPPORT_B.txt`)

1 243 tests, dont 18 retirés et 7 non substitués : 1 218 lancés, dont 299 portent sur le tasking. Les 1 218 tests portent 11 142 lignes marquées `ERROR`.

| Verdict | Tests |
|---|---|
| B_PASSED | 599 |
| B_PASSED_PLUS | 8 |
| B_ARRET_SYNTAXE | 61 |
| B_REFUS_OK | 1 (b43202b : `others` avec choix nommés, ligne légale rejetée) |
| B_MANQUE | 445, dont 125 de tasking ; dans 79, rien n'est signalé et l'expanseur plante ensuite |
| COMPIL_PLANTE | 104 (frontal) |

Sur les 11 142 lignes `ERROR` :
- 3 611 ne sont pas signalées ;
- 678 ne sont pas examinées, faute de reprise après la première erreur de syntaxe ;
- les plantages ne sont pas comptés ici.

Par chapitre (lignes `ERROR` non signalées sur lignes `ERROR`) : 2 : 33 / 503 ; 3 : 481 / 3 987 ; 4 : 313 / 1 400 ; 5 : 146 / 330 ; 6 : 451 / 626 ; 7 : 857 / 1 195 ; 8 : 192 / 665 ; 9 : 212 / 571 ; 10 : 85 / 249 ; 11 : 10 / 30 ; 12 : 760 / 1 257 ; 13 : 38 / 136 ; 14 : 33 / 193.

Les plantages du frontal se concentrent sur quelques sites :
- `idl.adb:406` (attribut absent d'un nœud) : 34 ;
- `NOD_WALK` ligne 1155 (discriminant) : 28 ;
- `idl.adb:506` : 7 ;
- `DEF_UTIL` ligne 24 : 7 ;
- `IDL_MAN` ligne 293 : 6.

Ces 82 cas sur 104 sont probablement autant de petites familles.

**Lecture.** Le chiffre de la série C mesure ce que TLALOC fait des programmes légaux ; celui-ci mesure ce qu'il laisse passer. Environ un test B sur deux est entièrement correct. Les manques se concentrent sur :
- les chapitres 6 (sous-programmes : modes, défauts, homographes) ;
- les chapitres 7 et 12 (visibilité des types privés, règles des génériques) ;
- le chapitre 3 (déclarations).

Un programme légal est presque toujours accepté : un seul refus à tort. Mais un programme illégal l'est encore trop souvent.

## 8. Suite proposée

1. **Série B**, par ordre de gravité :
   - les constructions illégales acceptées (`B_MANQUE`) ;
   - les plantages du frontal sur programme illégal ;
   - la reprise après la première erreur de syntaxe, qui demande un changement de l'analyseur et serait de toute façon à négocier test par test, comme le faisait la validation.
2. **Série A** : les sept échecs ci-dessus, en petites familles.
3. **Série C** : c38102e (pliage à travers la vue incomplète), c37213l, et la limite du nœud partagé (`A, B : …`).
