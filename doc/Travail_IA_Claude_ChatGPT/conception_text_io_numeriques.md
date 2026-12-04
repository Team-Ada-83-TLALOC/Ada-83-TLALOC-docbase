# TEXT_IO — `GET` et `PUT` numériques et énumérés (LRM 14.3.7 à 14.3.9) — note de conception

*26 novembre 2026, après le lot 38. À valider avant de coder (lot 39). Famille B du chapitre ce3.*

## Constat

33 tests échouent (ce37xx, ce38xx, ce39xx). Ils se rangent en quatre groupes.

**B1. Lecture du lexème** (environ 20 tests). Ce sont les `GET` sur fichier et sur chaîne de `INTEGER_IO`,
`FLOAT_IO`, `FIXED_IO` et `ENUMERATION_IO`.
- Syntaxe non contrôlée, donc `DATA_ERROR` non levée :
  - soulignés en tête, en fin ou doublés (ce3704f, ce3704m) ;
  - base hors de 2 .. 16, chiffre hors de la base, `#` manquant (ce3704n) ;
  - mélange de `#` et `:` (ce3704o, ce3804m/n) ;
  - réel sans point, ou point sans chiffre de part et d'autre (ce3804k/l).
- `WIDTH > 0` mal suivi (ce3704d, ce3705d, ce3804g/h, ce3815a). Avec `WIDTH`, il faut lire exactement `WIDTH`
  caractères, ou moins si un terminateur de ligne arrive, blancs de tête compris. Le champ entier doit former le
  lexème.
- Position après l'erreur : la lecture doit pouvoir reprendre après `DATA_ERROR`, et `ITEM` doit rester intact
  (ce3704e).
- `GET` sur chaîne : `END_ERROR` sur une chaîne vide ou blanche, `HT` sauté en tête, valeur de `LAST` (ce3707a,
  ce3809a/b, ce3908a).

**B2. Valeur hors du sous-type `NUM`**, qui doit lever `DATA_ERROR` (ce3804d/e). Il y a aussi le cas `PUT` d'un
`ITEM` hors de `NUM`, qui doit lever `CONSTRAINT_ERROR` (ce3706c, ce3806c/f).

**B3. Mise en page de `PUT`** :
- `LAYOUT_ERROR` non levée quand la ligne est bornée et plus courte que l'élément, ou quand la chaîne est trop
  courte (ce3706f, ce3806e/h, ce3810b, ce3906e) ;
- `EXP` de `FLOAT_IO.PUT` vers une chaîne : `EXP` compte le signe, donc `E+02` pour `EXP => 3`. Aujourd'hui la sortie
  est `E+002` (ce3810a) ;
- sortie de `ENUMERATION_IO.PUT` avec `SET => LOWER_CASE` et `DEFAULT_SETTING` (ce3906f), à examiner.

**B4. `CONSTRAINT_ERROR` quand la valeur lue est dans `NUM` mais hors du sous-type de l'actuel** (ce3704c, ce3804f,
ce3804p). Ce n'est pas du runtime. C'est le contrôle au retour d'un paramètre `out` scalaire d'un sous-programme
d'**instance**, que `COPIE_PAR_VALEUR` exclut, car le formel est de type générique (lot 17).

## Proposition

1. **Un seul analyseur, hors des génériques.** Il est écrit au niveau du corps de TEXT_IO, comme `GET_RAW`, et
   partagé par les quatre paquetages. Le code des instances diminue, et l'on reste à l'écart des défauts connus des
   corps génériques.

   C'est un automate `AVANCER (ETAT, CH)` qui accepte ou refuse le caractère suivant, pour trois genres de lexème :
   - entier : `[signe] chiffres [ # chiffres_étendus # ] [ E [+] chiffres ]` ;
   - réel : comme l'entier, avec un point obligatoire, et `-` permis dans l'exposant ;
   - identificateur ou littéral caractère (énumération).

   L'automate impose :
   - un souligné seulement entre deux chiffres ;
   - le délimiteur fermant identique à l'ouvrant ;
   - au moins un chiffre de chaque côté du point.

   Il dit aussi si le préfixe lu est un lexème complet. La base (2 .. 16) et la valeur des chiffres sont contrôlées
   ensuite, à la conversion.
2. **Règle de lecture : le plus long préfixe de la syntaxe.** On consomme les caractères tant qu'ils prolongent un
   préfixe valide, et l'on s'arrête devant le premier qui ne le prolonge pas, qui reste à lire. Si le préfixe n'est pas
   un lexème complet, `DATA_ERROR`, et les caractères lus restent consommés. C'est ce qu'attend ce3704m :
   - `2.15` lu par `INTEGER_IO` donne 2, et `.` reste à lire ;
   - `_312` lève `DATA_ERROR` sans rien consommer ;
   - `-312_` lève `DATA_ERROR` en consommant tout.
3. **`GET` sur fichier = collecte du lexème, puis `GET` sur chaîne.**
   - `LIRE_LEXEME (FILE, WIDTH, GENRE, TAMPON, LONGUEUR)` lit le lexème, avec `TERMINE_A`, `CAR_A` et `GET_RAW` (lot
     38).
     - `WIDTH = 0` : il saute les blancs (espace, `HT`) et les terminateurs, avec `END_ERROR` à la fin du fichier,
       puis lit le plus long préfixe.
     - `WIDTH > 0` : il lit jusqu'à `WIDTH` caractères, sans franchir un terminateur de ligne.
   - Le `GET` générique convertit ensuite par son propre `GET (FROM => …)`. Il exige que tout le champ soit pris,
     blancs de fin admis pour `WIDTH > 0`, et traduit en `DATA_ERROR` un `END_ERROR` venu d'un champ blanc.
   - Le `GET` sur chaîne saute les blancs, avec `END_ERROR` si la chaîne n'a que des blancs. Il applique le même
     automate à la chaîne, puis convertit. `LAST` désigne le dernier caractère du lexème.
   - `ITEM` n'est affecté qu'en cas de succès.
4. **Conversions.**
   - Entier : accumulation contrôlée contre `NUM'FIRST .. NUM'LAST` (`DATA_ERROR`, B2), base et exposant compris.
   - Réel : le `GET` exact actuel de `FLOAT_IO`, sur le lexème déjà validé.
   - Fixe : le `GET` actuel de `FIXED_IO`, inexact (accumulation en flottant), reste en l'état. Le rendre exact
     demanderait de sortir le calcul multiprécision de `FLOAT_IO` vers le niveau du corps : à faire plus tard.
   - Contrôle de `NUM` dans les trois cas.
5. **`PUT`.**
   - `ITEM` hors de `NUM` lève `CONSTRAINT_ERROR`, contrôlé dans le corps comme `ENUMERATION_IO.PUT` le fait déjà.
   - L'image est d'abord construite dans une chaîne. Puis, LRM 14.3.5 :
     - sur fichier à ligne bornée, `LAYOUT_ERROR` si l'image est plus longue que la ligne, `NEW_LINE` si elle ne
       tient pas dans ce qui reste de la ligne ;
     - vers une chaîne, `LAYOUT_ERROR` si la chaîne est trop courte.
   - `EXP` compte le signe ; ce3906f examiné en chemin.
6. **Hors lot.** B4 relève des génériques : contrôle de l'actuel au retour, pour un formel `out` de type générique,
   dans l'appelant. Je propose de le laisser à la session des génériques.

## Risques et mesure

- TLALOC lit ses nombres sans TEXT_IO, par `TARGET_CODE.LEX`, mais il convertit les littéraux réels avec
  `FLOAT_IO.GET` (chaîne). Ce chemin change à peine : validation devant, conversion inchangée. À vérifier par le point
  fixe, et par l'égalité des `.FINC` du runtime entre T1 et T2.
- Campagnes complètes T1 et T2, point fixe, témoins. Nouveau témoin `numio1` : soulignés, bases, `#` et `:`, `WIDTH`,
  reprise après `DATA_ERROR`, `END_ERROR` sur chaîne blanche, `LAST`, `LAYOUT_ERROR`, `EXP`.

**Questions de validation.**
- (a) La règle du plus long préfixe, avec les caractères consommés même en cas de `DATA_ERROR`, vous convient-elle ?
  C'est le comportement attendu par l'ACVC, et celui de GNAT.
- (b) Un analyseur commun hors des génériques, et le `GET` fichier qui délègue au `GET` chaîne ?
- (c) B4 (3 tests) laissé aux génériques ?
- (d) Le `GET` de `FIXED_IO` reste inexact pour ce lot ?

## Réalisation (lot 39)

Validée le 26 novembre au soir (« la règle est que ça fonctionne comme le LRM Ada 83 l'exige ; on laisse aux génériques
ce qui relève des génériques »). Écarts et constats :
- **B2 en partie différé.** `NUM'FIRST` et `NUM'LAST` d'un formel réel ne sont pas compilés dans un corps générique :
  ils rendent 0. Le contrôle « hors de `NUM` » n'est donc fait que pour `INTEGER_IO`. `FLOAT_IO` et `FIXED_IO`
  attendent la session des génériques (ce3804d/e, ce3806c/f).
- **Syntaxe des réels.** Un point est exigé avant l'exposant et avant le `#` fermant : `2343E+2` lu par `FLOAT_IO`
  s'arrête devant `E` (ce3804k/l).
- **`FIXED_IO.GET`.** Bases et soulignés sont admis ; la conversion reste inexacte. La conversion flottant → fixe de
  TLALOC tronque (le LRM 4.6 l'admet), donc on arrondit explicitement au multiple de `SMALL` le plus proche, pour
  retrouver la valeur du littéral (ce3804h).
- **`PUT` réel.** `EXP` compte le signe ; `AFT => 0` donne un chiffre. Deux témoins anciens (`arrfi1`, `reel2`)
  encodaient l'ancien comportement : corrigés.
- **LAYOUT_ERROR** par capture de l'élément sur une ligne bornée, plutôt qu'en recalculant sa longueur dans chacun
  des quatre `PUT` ; aucune capture sur une ligne non bornée.

Résultat : ce3 de 127 à 154 PASSED ; campagne complète T1m 900, T2 903, aucune perte ; point fixe 8 882 328 octets.
