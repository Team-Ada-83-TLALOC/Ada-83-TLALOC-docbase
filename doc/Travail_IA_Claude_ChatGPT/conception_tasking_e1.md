# Tasking, expanseur — lot E1 : le socle

Note de réalisation. Fait suite à `conception_tasking_expanseur.md` (dont le § 2.3 est révisé par ce lot).
Référence : commit `a8582f9` (nouveau système de bibliothèque terminé, tasking N3).

## 1. Ce que fait le lot

- Un source qui emploie `task`, `delay`, `select`, `accept` ou `abort` dépend du paquetage `TASKING` **sans le
  nommer** : la phase bibliothèque le joint à la fermeture des `with`, le catalogue note la dépendance, BIND
  inclut et élabore le noyau.
- L'expanseur sait appeler un sous-programme du noyau par son nom (`CODI.APPEL_NOYAU`) : l'étiquette est lue
  dans l'arbre de `tasking.ads`.
- `delay D;` est expansé : `TASKING.ATTENDRE (D)`. C'est le premier des onze `TROU` à tomber.
- Le programme lié appelle `TASKING.FIN_DU_PROGRAMME` après le retour du programme principal : il attend les
  tâches des paquetages de bibliothèque (LRM 9.4).
- La partie visible du noyau n'a plus de tableau en paramètre.

## 2. Le `with` implicite

| Où | Quoi |
|---|---|
| `idl.ads` | `TASKING_VU : BOOLEAN` |
| `idl-par_phase.adb` | remis à faux au début de l'analyse d'un source ; levé par `GET_TOKEN` sur `LT_TASK`, `LT_DELAY`, `LT_SELECT`, `LT_ACCEPT`, `LT_ABORT` |
| `idl-lib_phase.adb`, `LOAD_RELOC_LIB_BLOCKS` | après `PROCESS_WITH_CLAUSES` : si le drapeau est levé, `LOAD_UNIT ("TASKING", ".DCL")` puis `INTEGRER_EN_FERMETURE_DES_WITH` — le chemin de `_STANDRD` |

Conséquences vérifiées sur le témoin `delai1` :

- le catalogue porte `D TASKING.DCL <empreinte>` pour l'unité, et `LIST /DEPEND` le montre : recompiler
  `tasking.ads` rend l'unité obsolète, comme pour un `with` écrit ;
- le FINC de l'unité inclut `TASKING.FINC` par le chemin ordinaire (`CODE_TRANS_WITH_INCLUDES`) ;
- le fichier principal écrit par BIND inclut `TASKING.FINC` et `TASKING.BDY.FINC` dans l'ordre d'élaboration.

Le drapeau vaut pour le source entier : un fichier de plusieurs unités dont une seule emploie les tâches les
fait toutes dépendre du noyau. Sans inconvénient autre qu'une dépendance de trop.

Le nom `TASKING` n'est pas rendu visible. Si le noyau n'est pas dans la bibliothèque : erreur située,
« TASKING RUN-TIME NOT FOUND ».

**Limite, côté `MAKE`.** Le relevé des sources (`SRC_PHASE`) ne connaît que les `with` écrits : `MAKE` ne sait
pas qu'un source à tâches a besoin de `TASKING`. Sans effet tant que le runtime est déjà compilé (bibliothèque
ou parente), ce qui est le cas partout aujourd'hui. Y remédier serait une ligne `W TASKING` au relevé quand le
drapeau est levé ; non fait, pour ne pas retoucher le système de bibliothèque sans accord.

## 3. Appeler le noyau

`CODI.APPEL_NOYAU (NOM)` parcourt la fermeture de l'unité en cours (`CODI.UNITE_COURANTE`, posée par
`CODE_COMPILATION_UNIT`), trouve la spécification de `TASKING`, y cherche le sous-programme `NOM` et émet

```
	CALL	STANDARD.TASKING. ,ATTENDRE_L19
```

par `REGIONS_PATH` et `CD_LABEL`, comme un appel ordinaire. Les paramètres sont empilés avant, premier
paramètre en dernier. Un nom introuvable est un `TROU`. Les sous-programmes visibles de `TASKING` ne doivent
pas être surchargés.

BIND n'a pas d'arbre, seulement le catalogue : il reconnaît `TASKING.FINC` dans la liste des fichiers à
inclure et émet `CALL STANDARD.TASKING. ,FIN_DU_PROGRAMME_L1`. D'où la règle écrite dans `tasking.ads` :
`FIN_DU_PROGRAMME` reste le **premier** sous-programme déclaré (même convention que `<MAIN>_L1`).

## 4. L'interface du noyau

En regardant la convention d'appel (scalaire `out` : adresse de la cellule ; record : adresse de sa cellule
`_disp`), il s'avère que les profils existants conviennent à l'expanseur. Seuls les tableaux non contraints
gênaient. D'où :

```ada
procedure FIN_DU_PROGRAMME;                                   -- nouveau, premier déclaré

procedure OUVRIR       (RANG, ENTREE : POSITIVE);             -- une alternative accept ouverte
procedure SELECTIONNER (DELAI : DURATION; TERMINAISON : BOOLEAN;
                        CHOISIE : out NATURAL; PARAMETRES : out SYSTEM.ADDRESS);

procedure DESIGNER (T : TACHE);                               -- une tâche nommée par abort
procedure AVORTER;
```

`ATTENDRE_UN_APPEL`, `ATTENDRE_UN_APPEL_OU_TERMINER`, les types `ALTERNATIVE`, `ALTERNATIVES`,
`LISTE_DE_TACHES` disparaissent. Dans le noyau : un champ `RANG` par entrée (0 : hors de l'attente en
préparation), remis à zéro à la sortie de `SELECTIONNER` ; une chaîne `DESIGNEES` par tâche. Quand plusieurs
entrées ouvertes ont un appelant, c'est la première dans l'ordre de déclaration des entrées qui est servie (le
choix est libre, LRM 9.7.1(6)) ; avant, c'était la première alternative.

Les témoins `taches4` à `taches7` sont adaptés à ces deux formes.

## 5. Témoins

- `delai1.ada` (vrai Ada, sans `with TASKING`) : `delay` littéral, variable, expression, dans un
  sous-programme ; durées respectées ; `delay` nul, négatif, `DURATION'FIRST` ne bloquent pas.
- `fin1.ada` (« déjà expansé ») : une tâche d'un paquetage de bibliothèque finit 0,2 s après le retour du
  programme principal et écrit le verdict.

## 6. Recette

| Contrôle | Résultat |
|---|---|
| Point fixe T2 = T3 | 12 578 488 octets (référence `a8582f9` : 12 563 920) |
| Mêmes sources, deux compilateurs | T_a = T_b = T2 |
| `./T2.exe < make_TLALOC` | identique à T2 |
| ACVC C, T1 et T2 | **1 886** PASSED (+2 : c96001a, c96008a, tests de `delay` jusque-là `TROU`) ; aucun autre verdict ne change ; T2 = T1 test par test |
| ACVC A | 116, identique |
| ACVC B | 1 153 + 27, identique test par test |
| Témoins, T1 et T2 | 206 / 216 (204 / 214, plus `delai1` et `fin1`) |

Non rejoués : les quatre `essai_*.sh` du chantier bibliothèque (scripts absents de cette session) ; le chemin
ajouté dans `LIB_PHASE` ne s'exécute que drapeau levé. fasmg : hors jeu pour TLALOC (mémoire 32 bits).

## 7. Suite : lot E2

Spécification et corps de tâche, objets tâches simples, maîtres et activation, appel d'entrée et accept avec
paramètres, attributs. Témoin : `taches1` récrit en vrai Ada 83.
