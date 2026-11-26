# Note de conception — résultat des instances de fonctions génériques (lot 15)

*24 novembre 2026. Écrite après le lot 12 (611 PASSED). Livrée comme lot 15 ; point fixe vérifié sur les deux chaînes.*

## 1. Constat

Toute instance d'une **fonction générique** à résultat scalaire (ou d'accès) rend une valeur fausse. Le défaut existait avant tous les lots récents, sur T1m comme sur T2. Témoin `gen1` :

```ada
GENERIC TYPE T IS RANGE <>; FUNCTION G RETURN T;
GENERIC TYPE T IS RANGE <>; FUNCTION G2 (X : T) RETURN T;
...
FUNCTION F  IS NEW G  (QT);      -- F  rend 0 au lieu de 2
FUNCTION F2 IS NEW G2 (QT);      -- F2 (4) rend 0 au lieu de 7
```

On l'a trouvé en cherchant la cause des échecs « INSTANTIATION » de c34014a/c/e/n/p/r. Ces échecs ne venaient donc pas de la visibilité : la sémantique résout bien l'appel vers l'instance.

## 2. Mécanisme et causes

Le modèle générique est **partagé**. L'instance est une enveloppe (`INSTANTIATION_SUBPROG_GENERIQUE`, `expander-declarations.adb`) qui fait :
- dans le prologue : `LI 0` (place du résultat du modèle), puis `LVA GFP_disp`, puis les paramètres ;
- `CALL` du modèle ;
- dans l'épilogue : `UNLINKR`, puis `RTD prm_siz-8`.

Deux défauts se superposent.

1. **Le résultat du modèle n'est jamais rapatrié.**
   - L'épilogue range le résultat dans le `result__ofs` de l'enveloppe seulement quand `SM_UNIT_DESC` n'est **pas** `DN_INSTANTIATION`.
   - La branche instanciation ne fait rien. Son commentaire suppose que le modèle écrit à travers le slot **relayé** par le prologue, mais ce relais n'existe que pour un résultat tableau non contraint (amendement C7).
   - Pour un résultat scalaire, le prologue pose `LI 0` : le modèle écrit dans ce slot, que son `RTD prm_siz-8` laisse au sommet, puis personne ne le range.
2. **Un modèle sans paramètre déclaré se termine par `RTD` nu.**
   - `CODE_PARAM_S` fait `NO_SUBP_PARAMS := IS_EMPTY (PARAM_SEQ)`, alors qu'un corps générique reçoit toujours `GFP_ofs` (déclaré dans ses `PRMS`).
   - Pour une fonction, `RTD` nu laisse `GFP` au-dessus du résultat : l'enveloppe corrigée lirait l'adresse `GFP` (valeur 12128 observée).
   - Pour une procédure, la pile de l'appelant reste déséquilibrée d'un mot, ce que l'`UNLINKR` de l'enveloppe absorbe.

## 3. Correction (révisée)

Une seule modification, dans la branche `DN_INSTANTIATION` de l'épilogue de l'enveloppe. Pour un résultat scalaire ou d'accès (vue pleine), hors `UNCHECKED_CONVERSION` :
- si le modèle n'a **pas de paramètre déclaré**, `DROP` d'abord : son `RTD` nu a laissé `GFP` au-dessus du résultat ;
- puis `S<c> lvl, -result__ofs`.

**Première version, abandonnée.** Elle forçait `NO_SUBP_PARAMS` à faux dans tout corps générique, donc `RTD prm_siz[-8]`. Elle cassait `TEXT_IO.ENUMERATION_IO` :
- `CODE_RETURN` d'un résultat **tableau** non contraint écrit à l'offset codé en dur `-8`, c'est-à-dire, pour une fonction générique sans paramètre, dans le slot de `GFP` ;
- il compte ensuite sur le `RTD` nu pour laisser ce slot au sommet (`GET_ENUM_IMAGES`).

Cela a coûté 7 tests ce39xx sur T2. On ne l'a vu qu'avec une base de bibliothèque recompilée : voir l'avertissement de méthode dans la passation.

Cette convention (résultat tableau à `-8`, `RTD` nu, slot de résultat initial laissé sur la pile) reste une **dette** à reprendre un jour proprement.

## 4. Mesure

Campagne T1m complète, prototype contre l'état du lot 14 : 622 → **635**, 0 perdu, TROU inchangés.

Les 13 tests gagnés :
- c34014a, c34014c, c34014e, c34014n, c34014p, c34014r ;
- c46013b, c46023a, c46024a, c46033a, c46033b ;
- c58004f, c58006b.

Validation groupée des lots 13 à 15, bases fraîches : T1m et T2 passent de 611 à 635, 0 perdu.

Point fixe : atteint sur les deux chaînes, fasmg et TARGET_CODE, octet pour octet. L'échec signalé un temps venait d'un `T2.exe` périmé, laissé en place par un fasmg à court de mémoire : voir la passation, section 4.

Témoins : `gen1` passe (fonctions avec et sans paramètre), `hom4` passe (instance qui cache un dérivé).

## 5. Hors périmètre

- Résultat **record** d'une instance de fonction générique : non examiné.
- Instances dans un paquetage générique : autre voie (`SUBPROG_IN_GENERIC_PACKAGE_INSTANTIATION`), non touchée.
