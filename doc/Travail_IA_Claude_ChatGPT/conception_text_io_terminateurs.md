# TEXT_IO — terminateurs de ligne, de page et de fichier (LRM 14.3) — note de conception

*26 novembre 2026, après le lot 37. À valider avant de coder (lot 38 proposé).*

## Constat

Après le lot 37, il reste environ 75 échecs dans le chapitre ce3, en deux familles.

**A. Modèle des terminateurs** (une trentaine de tests) :
- ce3106a/b : « PAGE TERMINATOR NOT WRITTEN WHEN FILE IS CLOSED / RESET » ;
- END_ERROR à la relecture : ce3111b, ce3115a, ce3406c, ce3407a/c, ce3408a/c ;
- « END_OF_PAGE NOT WHERE EXPECTED » (`CHECK_FILE`) : ce3305a, ce3405a/d, ce3409c, ce3410c, ce3606a/b ;
- compteurs `LINE` / `PAGE` / `COL` : ce3402c, ce3403b/e/f, ce3411c, ce3413c ;
- `SET_COL` / `SET_LINE` en lecture : ce3409d/e, ce3410d/e ;
- divers : ce3103a, ce3301a, ce3406d, ce3603a, ce3605d.

**B. `GET` / `PUT` numériques** (une trentaine) : ce3704*, ce3706*, ce3804*, ce3806*, ce3809*, ce3810*. Syntaxe
(souligné, DATA_ERROR non levée), CONSTRAINT_ERROR hors du sous-type, LAYOUT_ERROR de `PUT` vers une chaîne.
Famille indépendante : lot suivant.

Ce que fait le runtime aujourd'hui (`bin/text_io.adb`) :
- en écriture, `NEW_LINE` écrit `CR` puis un `LF` par ligne ; `NEW_PAGE` écrit `FF` ; **`CLOSE` et `RESET`
  n'écrivent aucun terminateur** ;
- en lecture, un seul caractère d'anticipation (`LOOK_AHEAD`). `END_OF_PAGE` rend vrai seulement si le caractère
  suivant est `FF`, donc jamais devant « terminateur de ligne puis terminateur de page » ;
- `SKIP_LINE` ne saute pas le terminateur de page qui suit la ligne. Les compteurs `LINE`, `PAGE` et `COL` sont mis
  à jour en plusieurs endroits, de façon inégale.

## Proposition

1. **Représentation externe** :
   - terminateur de ligne `LF` ;
   - terminateur de page `FF`, toujours précédé d'un terminateur de ligne ;
   - terminateur de fichier : la fin physique, précédée d'un terminateur de ligne et d'un terminateur de page.

   En lecture, `CR LF` compte pour un seul terminateur de ligne (compatibilité avec les fichiers déjà écrits). En
   écriture, on n'écrit plus de `CR`. Une fin physique sans terminateurs est lue comme si `LF FF` la précédaient
   (fichier écrit par un autre outil).
2. **Écriture** (LRM 14.3.1, 14.3.4) : `CLOSE` et `RESET` d'un fichier `OUT_FILE` terminent la ligne courante si elle
   n'est pas vide (`COL > 1`), puis la page si elle n'est pas déjà terminée. Le même traitement termine le fichier de
   sortie par défaut en fin de programme, s'il est redirigé vers un fichier. `NEW_PAGE` écrit d'abord un terminateur
   de ligne si la ligne courante n'est pas terminée (y compris une ligne vide qui suit un `NEW_LINE`).
3. **Lecture : anticipation de trois caractères au plus.** Une procédure `REGARDER (FILE, K)` rend le K-ième caractère
   à venir, ou une marque de fin, sans le consommer (petite file `LOOK (1 .. 3)` dans `FILE_TYPE`, remplie par
   `GET_RAW`). Les prédicats suivent alors directement le LRM :
   - `END_OF_LINE` : ligne ou fichier terminé au prochain caractère ;
   - `END_OF_PAGE` : `LF FF`, ou `LF` puis fin, ou fin ;
   - `END_OF_FILE` : `LF FF` puis fin, ou fin.
4. **Consommation centralisée** : une seule procédure `CONSOMMER_TERMINATEURS` met à jour `LINE`, `PAGE` et `COL`.
   `SKIP_LINE` saute un terminateur de ligne et, s'il est suivi d'un terminateur de page, celui-ci aussi
   (LRM 14.3.4(10)). `SKIP_PAGE` saute jusqu'au terminateur de page compris. `GET` d'un caractère saute les
   terminateurs. `SET_COL` et `SET_LINE` en lecture sautent jusqu'à la position demandée, END_ERROR en fin de fichier
   (LRM 14.3.4(13–16)).
5. **Hors lot** : la famille B (lot suivant) ; `SEQUENTIAL_IO` et `DIRECT_IO` (génériques).

## Risques et mesure

- TLALOC utilise TEXT_IO pour ses propres sorties (`.FINC`, journaux) : retirer le `CR` change les fichiers écrits par
  T2. Le point fixe se vérifie sur l'exécutable, pas sur ces fichiers ; à surveiller avec fasmg, qui les lit.
- Les fichiers lus par TLALOC (sources) sont lus par le même TEXT_IO. `CR LF` reste accepté, et le source
  `nod_walk.adb` est en CRLF.
- Campagnes complètes T1m et T2 avec la base du prototype (faux dépôt, comme au lot 37), point fixe, témoin
  `term1` : `CLOSE` et `RESET` avec et sans ligne en cours, `END_OF_PAGE` / `END_OF_FILE` aux bonnes places,
  `SKIP_LINE` en fin de page, `SET_COL` / `SET_LINE` en lecture, compteurs.

**Questions de validation.**
- (a) Retirer le `CR` en écriture (terminateur de ligne `LF` seul, à la manière Unix) convient-il, ou faut-il garder
  `CR LF` ? Le `CR` a peut-être une raison que je ne vois pas : console, autres cibles, compatibilité de fichiers.
- (b) Lire une fin physique sans terminateurs comme `LF FF` implicites ?
- (c) Un lot pour la famille A, puis un lot pour la famille B ?
