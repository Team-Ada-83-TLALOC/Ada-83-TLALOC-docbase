# Tasking, lot N2 : attente sélective, appels conditionnels et temporisés, priorités (note de réalisation)

*8 décembre 2026. Réalise le lot N2 de `claude/conception_tasking_noyau.md`. Sur le lot N1 (`claude/conception_tasking_n1.md`), que l'utilisateur a validé ; le dépôt GitHub est encore à `4e0b71d`, sans le lot N1. Livré : `tasking_n2/tasking_n2.patch` et `tasking_n2_blocs.md` (relatifs au lot N1, `tasking.ads` et `tasking.adb` seulement), les deux modules entiers, témoins `taches4` et `taches5`. Ni le compilateur ni `machine_code.ads` ne changent.*

## 1. Ce que fait le lot

| Ajout | Forme | Référence |
|---|---|---|
| attente sélective | `ATTENDRE_UN_APPEL (CHOIX, DELAI, CHOISIE, PARAMETRES)` | LRM 9.7.1 |
| appel conditionnel ou temporisé | `APPELER_AVANT (T, ENTREE, PARAMETRES, DELAI, ACCEPTEE)` | LRM 9.7.2, 9.7.3 |
| préemption par priorité | `SORTIR_NOYAU`, interne | LRM 9.8(4) |
| priorité d'un rendez-vous | dans `PRENDRE` et `FIN_DE_RENDEZ_VOUS`, internes | LRM 9.8(5) |

### 1.1 Attente sélective

- `CHOIX` porte une alternative `accept` par élément : l'entrée et sa garde déjà évaluée.
- `DELAI` résume le reste : `SANS_FIN` s'il n'y a ni `delay` ouvert ni `else` ; `0.0` pour `else` ; sinon le plus court des `delay` ouverts, que l'expanseur aura calculé.
- `CHOISIE` rend le rang de l'alternative acceptée, ou 0 pour le `delay` ou le `else`.
- Un appelant attend déjà sur une entrée ouverte : il est pris, le premier dans l'ordre des alternatives.
- Rien d'ouvert et `DELAI = SANS_FIN` : `PROGRAM_ERROR` (LRM 9.7.1(11)).
- `terminate` viendra au lot N3, par un paramètre de plus.

### 1.2 Appels conditionnels et temporisés

- `DELAI <= 0.0` : appel conditionnel. Le rendez-vous n'a lieu que si le serveur attend sur cette entrée.
- `DELAI > 0.0` : l'appelant entre dans la file avec une échéance. Si elle arrive avant l'acceptation, `REVEILLER_ECHEANCES` le sort de la file et l'appel est annulé. Dès que le serveur le prend, l'échéance est retirée : le rendez-vous va à son terme.

### 1.3 Point de synchronisation avant de renoncer

Un `else`, un `delay` nul et un appel conditionnel cèdent une fois la main aux tâches chaudes de même priorité avant de conclure qu'aucun rendez-vous n'est possible. Sans cela, avec un seul processeur et sans partage du temps, une boucle d'interrogation ne laisserait jamais son partenaire atteindre son `accept`. C'est l'équivalence de Rosen (`else` = `delay 0`), et le langage le permet : ce sont des points de synchronisation.

### 1.4 Priorités

- `RECHAUFFER` note `CEDER` quand la tâche réchauffée est plus prioritaire que la tâche en cours. `SORTIR_NOYAU`, appelée à la fin de chaque opération du noyau, remet alors la tâche en cours **en tête** de sa file et passe la main.
- `ENTRER_NOYAU` examine maintenant les échéances : le réveil d'une tâche plus prioritaire est vu à la première opération du noyau que fait la tâche en cours. Entre deux opérations, il ne l'est pas (pas de préemption par minuterie, comme convenu).
- Pendant un rendez-vous, le serveur prend la plus haute des deux priorités ; celle qu'il avait est gardée dans le bloc de l'appelant et rendue à `FIN_DE_RENDEZ_VOUS`.
- Les files d'entrées restent dans l'ordre d'arrivée, quelle que soit la priorité (LRM 9.5(15)).

### 1.5 Familles d'entrées

Rien dans le noyau : une entrée y est un indice absolu. L'expanseur déploiera les familles (indice de base de la famille + rang dans la famille) et donnera le nombre total d'entrées dans le patron.

## 2. Témoins

| Témoin | Ce qu'il vérifie |
|---|---|
| `taches4` | tampon borné à deux gardes (20 valeurs, 3 cases, remplissage maximal atteint) ; `else` ; `delay` échu, `delay` devancé par un appel ; `PROGRAM_ERROR` quand rien n'est ouvert ; appel conditionnel refusé puis accepté ; appel temporisé échu (l'appelant a quitté la file : `'COUNT`) puis accepté |
| `taches5` | une tâche réchauffée plus prioritaire prend la main tout de suite, une moins prioritaire attend ; un serveur de priorité 2 servant une cliente de priorité 8 passe devant une tâche chaude de priorité 5 |

Les agrégats `((DEPOSER, N < 3), (RETIRER, N > 0))` passés en paramètre effectif sont compilés sans difficulté.

## 3. Mesures

| Contrôle | Résultat |
|---|---|
| `taches1` à `taches5`, `points1` | PASSED avec T1 et T2 ; `taches4` et `taches5` aussi par fasmg |
| `TASKING.FINC` et `TASKING.BDY.FINC` | identiques écrits par T1 et par T2 |
| Tous les témoins | 202 / 212 avec T1 et avec T2 (+ 2) |

Les campagnes ACVC n'ont pas été rejouées : par rapport au lot N1, seule l'unité `TASKING` change, et aucun test lancé ne la nomme. Le compilateur et le point fixe sont ceux du lot N1.

## 4. Limites connues

- Les témoins `taches2`, `taches4` et `taches5` dépendent de délais de 0,02 à 0,3 s : sur une machine très chargée, un ordre de réveil pourrait différer.
- Une tâche de priorité basse qui sert un appelant de priorité haute ne monte en priorité qu'au début du rendez-vous, pas pendant qu'elle est en file chaude ; le langage ne demande pas plus.
- Restent pour le lot N3 : `terminate`, avortement, exception dans un corps d'`accept`.

## 5. Pour appliquer

Remplacer `bin/tasking.ads` et `bin/tasking.adb` (ou appliquer les blocs sur le lot N1), ajouter `taches4.ada` et `taches5.ada`, repasser `comp_PREDEFS`.

## 6. Suite : lot N3

Alternative `terminate` (statut `TERMINABLE`, compteur `NON_TERMINEES`, propagation vers les maîtres), `AVORTER` (statut `ANORMALE`, `A_AVORTER` testé à l'entrée du noyau), exception dans un corps d'`accept` transmise à l'appelant, avec le petit ajout à `MACHINE_CODE` pour lever une exception connue par son identité.
