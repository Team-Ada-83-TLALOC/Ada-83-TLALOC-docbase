# KALINDA — Lot 6r : préparation de la revue de `TOOL_UTILS`

9 décembre 2026. Ce document tient lieu de passation pour le lot 6r : il complète `KALINDA_PASSATION.md` et `KALINDA_PASSATION_2.md` (après le lot 6q), qui ne sont pas récrits.

## Où en est-on

- **Vincent a validé tels quels les dix-huit points 6q.8** et poussé le lot 6q : `2a032e6` (« revue DIALOGS ok »), identique au lot livré. Il ne reste aucun point à valider des lots 6a à 6q. (La passation dit encore « dix-huit points à valider » et « pas encore poussé » : c'est périmé.)
- La base du lot 6r est `2a032e6`. Dans la session du lot 6q, les branches `base6r` et `lot6r` y sont posées, sans rien dessus.
- Les outils sont dans `outils_claude_6r.tar.gz` (journal : `tools/docs6q/NOTES_6Q.md`). Trois textes ont été retouchés à la main après `doc6q.sh` et `maj_docs6q.py` (`KALINDA_LOT_6Q.md`, `KALINDA_LOT_6Q_BANC.md`, `KALINDA_ETAT_DES_LIEUX_BILANS_6J.md`) : les copies justes sont dans `tools/docs6q/arrivee`, d'où le script du lot suivant doit partir.

## Les décisions de Vincent pour le lot 6r

1. **Toutes les routines vides sont à écrire** (dix-sept : `BIT_TST`, `BIT_SET`, `BIT_CLR`, `BIT_AND`, `BIT_OR`, `BIT_XOR`, `BIT_NOT`, `BIT_SHIFT`, `HI_WORD`, `LO_WORD`, `LONG_MUL`, `PACK_BITS`, `UNPACK_BITS`, `SHIELD_CURSOR`, `DELTA_POINT`, `SLOPE_FROM_ANGLE`, `ANGLE_FROM_SLOPE`), selon Inside Macintosh.
2. **La numérotation des bits est celle de TAHX**, pas celle du 68000. Vincent : « la différence tient au processeur, le Pascal de 2009 tournait sur i386, Inside Macintosh était pour 68K ». La référence de TAHX (`LLIR_hardware_support_V8.txt`, jointe à la session) dit : mémoire petit-boutiste (l'octet de poids faible à l'adresse la plus basse), et un champ de bits désigné par son bit de poids faible (`champ := (v >> lsb) and (2**w - 1)`). Donc :
   - `BIT_TST( P, N )` regarde l'octet d'adresse `P + N / 8`, et dans cet octet le bit `N mod 8`, **le bit 0 étant le bit de poids faible** ;
   - c'est le bit `N` de l'entier petit-boutiste rangé en `P`, et c'est ce que faisait le Pascal de 2009 (en commentaire à la fin du module) ;
   - `HI_WORD` et `LO_WORD` sont les 16 bits de poids fort et de poids faible de la valeur, sans égard à l'ordre des octets.
3. **`NEW_STRING` d'une chaîne vide rend une poignée nulle** (inchangé) : `WINDOWS` et `CONTROLS` en dépendent (un titre vide a une poignée nulle). La règle est à écrire dans la spécification.
4. **`MUNGER` garde la convention de KALINDA** : positions à partir de 1, 0 si le modèle n'est pas trouvé ; profil inchangé.

À retenir aussi de la référence de TAHX, pour les choix du lot : aucune opération entière n'y enveloppe en silence, et un décalage de 64 positions ou plus y est une faute. Pour `BIT_SHIFT` et `LONG_MUL`, écrire le résultat sans débordement intermédiaire (passer par `LONG_LONG`), et dire dans la spécification ce que rend un compte de décalage de 32 ou plus (Inside Macintosh prend le compte modulo 32 : point à valider).

## Le module

`src/impl_sys/kalinda-tool_utils-impl.adb` (676 lignes, dont 100 de Pascal en commentaire à la fin), `src/api_bdy/kalinda-tool_utils.adb` (les sauts), le paquetage `TOOL_UTILS` de `src/api/kalinda.ads` (lignes 721 à 833). Table de 32 entrées (0 à 31). `LONG` et `FIXED` sont sur 32 bits, `LONG_LONG` sur 64.

Les appelants (hors du module, de la spécification et de l'IDE) :

| Routine | Appelants |
|---|---|
| `NEW_STRING` | `files-sync`, `windows`, `controls`, `text_edit`, `dialogs`, le Bureau (`edit_cmds`, `lists`), le banc du texte |
| `SET_STRING` | `dialogs`, `windows`, `controls` |
| `GET_IND_STRING` | `dialogs` (à vérifier : le lot 6q l'a remplacée par `CHAINE_DE`) |
| `GET_ICON`, `PLOT_ICON` | `dialogs`, `standard_file`, `disk_init`, le Bureau, Bonjour, le banc des dialogues |
| `GET_CURSOR` | le Bureau |
| toutes les autres | aucun |

## Ce que la lecture a trouvé

À confirmer par le banc, sur la base (`2a032e6`).

| | Routine | Défaut |
|---|---|---|
| 1 | `FIX_RATIO` | `-N` déborde pour −32768 (`CONSTRAINT_ERROR`) ; le quotient est tronqué. |
| 2 | `FIX_MUL` | les produits partiels (`FA * FB`, `FA * EB + EA * FB`) dépassent 32 bits : `CONSTRAINT_ERROR` pour des opérandes ordinaires ; l'opposé de −2³¹ déborde ; le paramètre `DECALVIRGULE` ne sert pas. À récrire par un produit sur `LONG_LONG`, borné. |
| 3 | `FIX_ROUND` | ajoute 16#7FFF# au lieu de 16#8000# : 0,5 est arrondi à 0 (Inside Macintosh : 1). |
| 4 | `SET_STRING` | écrit `T( A .. B )` aux indices de la chaîne reçue : faux pour une tranche (déjà relevé aux lots 6o et 6q). |
| 5 | `GET_IND_STRING` | déréférence une liste absente ; un indice inférieur à 1 ; un indice au-delà de la liste met la longueur à 0 mais continue et lit hors du bloc (lot 6q). |
| 6 | `MUNGER` | poignée nulle ; « modèle vide » jugé sur `STR1 = ""` et non sur `L1` ; la comparaison lit au-delà de la fin du texte (`S( K )` avec `K > LH`) ; `L : NATURAL := L1` avec `L1` négatif ; aucune borne contrôlée (`START_POS`, `S1`, `S2`, `L2`) ; une étiquette `<<TROUVE>>` sans emploi. À éprouver contre un modèle. |
| 7 | `PACK_BITS` | échange ses deux pointeurs (« juste là pour éviter des warnings ») ; `UNPACK_BITS` est vide. |
| 8 | `BIT_TST` | rend toujours vrai ; `BIT_SET`, `BIT_CLR` vides ; `BIT_AND` à `BIT_SHIFT`, `HI_WORD`, `LO_WORD`, `DELTA_POINT`, `SLOPE_FROM_ANGLE`, `ANGLE_FROM_SLOPE` rendent 0 ; `LONG_MUL` rend (0, 0) ; `SHIELD_CURSOR` est vide. |
| 9 | `PLOT_ICON` | déréférence une icône nulle ; donne à `COPY_MASK` l'adresse des données d'un bloc relogeable non verrouillé (une icône d'un fichier de ressources, qu'une allocation de `COPY_MASK` peut déplacer) ; une icône purgée. |
| 10 | `GET_IND_PATTERN` | déréférence une liste absente ; indice hors de la liste. |
| 11 | l'élaboration | pose la table sans le test `DISPATCH.INSTALLER_LES_IMPL` que font les autres modules. |
| 12 | le fichier | 100 lignes de Pascal de 2009 en commentaire à la fin, et `FIXFRACDIV` au milieu (état des lieux, § 4). |

## Plan du lot

1. Un banc hors Bureau, `scripts/essai_outils.sh`, contre un modèle écrit à part : la virgule fixe contre un calcul sur `LONG_LONG` ; les bits contre un tableau d'octets ; `MUNGER` contre un modèle sur des chaînes Ada, au hasard ; `PACK_BITS` puis `UNPACK_BITS` qui doivent rendre la source, et des suites compactées connues d'Inside Macintosh ; les chaînes (tranches, vides, listes absentes, indices au bord) ; `PLOT_ICON` comparé à l'écran, et en zone serrée (recette du lot 6q) ; les angles contre la table de `PT_TO_ANGLE` du lot 6d.
2. Le relevé sur la base, la correction (le corps peut être récrit en entier : il n'en reste presque rien à garder), les mutations, les bancs voisins (dialogues, contrôles, fenêtres, texte), la régression complète (46 scénarios), la comparaison des captures.
3. Points à prévoir pour la validation : le compte de `BIT_SHIFT` au-delà de 31 ; `LONG_MUL` (l'ordre des deux moitiés de `INT_64_BIT`) ; `SHIELD_CURSOR` (cacher le curseur s'il touche le rectangle, selon la règle du curseur du lot 6f) ; `DELTA_POINT` (le point rendu dans un `LONG`, V en poids fort) ; `FIX_RATIO` et `FIX_MUL` aux bornes (saturation) ; ajouter ou non `FIX_DIV` et les routines du volume IV.

## Les modules qui restent ensuite

`STANDARD_FILE`, `DEVICES`, `NOYAU` (ordre proposé, pas confirmé).
