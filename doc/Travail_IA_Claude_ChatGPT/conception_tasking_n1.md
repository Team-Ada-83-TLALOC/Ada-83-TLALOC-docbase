# Tasking, lot N1 : le noyau, première partie (note de réalisation)

*8 décembre 2026. Réalise le lot N1 de `claude/conception_tasking_noyau.md`, validée par l'utilisateur (trois lots ; étreinte fatale : message et arrêt ; les tâches de bibliothèque sont attendues ; noms français). Sur le dépôt à `4e0b71d`. Livré : `tasking_n1/tasking_n1.patch`, `tasking_n1_blocs.md`, modules entiers `bin/tasking.ads` et `bin/tasking.adb`, témoins `taches1`, `taches2`, `taches3`. Le compilateur n'est pas modifié : seuls le runtime et les témoins changent.*

## 1. Ce que fait le lot

| Domaine | Sous-programmes visibles | Référence |
|---|---|---|
| création, activation | `CREER_TACHE`, `ACTIVER`, `MOI` | LRM 9.3 |
| enveloppe d'un corps de tâche | `FIN_D_ACTIVATION`, `EXCEPTION_NON_TRAITEE`, `ACHEVER` | LRM 9.3, 9.4, 11.4.1 |
| constructions maîtresses | `ENTRER_MAITRE`, `QUITTER_MAITRE` | LRM 9.4 |
| rendez-vous simples | `APPELER`, `ACCEPTER`, `FIN_DE_RENDEZ_VOUS` | LRM 9.5 |
| `delay` | `ATTENDRE` | LRM 9.6 |
| attributs | `APPELABLE`, `TERMINEE`, `NOMBRE_D_APPELANTS` | LRM 9.9 |

Dans le corps :

- **Bloc de contrôle** : statut, événement, drapeau `FROIDE`, liens de famille (maître, rang de la construction maîtresse, frères, filles), liste d'activation, table des entrées (file par entrée, drapeau « ouverte »), pile des appelants servis, échéance.
- **Ordonnancement** : une file chaude par priorité (0 à 10), premier arrivé, premier servi. `REFROIDIR` est le `WAIT` de Rosen, `RECHAUFFER` son `SIGNAL` ; le décompte `ATTENDUS` de l'activatrice tient lieu de `MULTI_SIGNAL`. `PASSER_LA_MAIN` choisit la tâche chaude la plus prioritaire et fait `BASCULER`.
- **Horloge** : chaîne triée par échéance, examinée à chaque `PASSER_LA_MAIN`. Heure par `CALENDAR.CLOCK`, comptée depuis le premier appel. Quand rien n'est chaud et qu'une échéance existe, le noyau boucle sur l'horloge.
- **Étreinte fatale** : rien de chaud et aucune échéance. Message sur la sortie d'erreur (`TASKING : ETREINTE FATALE, AUCUNE TACHE NE PEUT S'EXECUTER`) et arrêt avec le code 1.
- **Réemploi des blocs mémoire** : une tâche qui termine inscrit son point dans `A_RENDRE` ; la tâche qui reprend la main le passe dans `LIBRES`, où `NOUVEAU_POINT` cherche un bloc de même taille avant de faire `new`. Une tâche jamais activée rend le sien tout de suite.
- **Terminaison** : `ACHEVER` lève `TASKING_ERROR` chez les appelants en file (LRM 9.5(16)), attend toutes les dépendantes, puis réchauffe son maître s'il attend.
- **Tâche principale** : son bloc de contrôle est créé à l'élaboration de `TASKING`, priorité 5.

`MACHINE_CODE` reçoit le code `SYS_EXIT` (une ligne), pour l'arrêt sur étreinte fatale.

## 2. Écarts à la note de conception

1. **Un seul fichier** pour le corps (884 lignes), sans sous-unités : avec la bibliothèque du lot 110, des sous-unités demandent des sources et un ordre de compilation de plus dans `comp_PREDEFS`. À revoir quand le corps aura grossi.
2. **`APPELER` et `ACCEPTER`** ont la forme simple (pas de délai, une seule entrée). Les formes générales (`ATTENDRE_UN_APPEL` à plusieurs alternatives, appel temporisé) viennent au lot N2 et s'ajoutent sans changer celles-ci.
3. **Statuts** : ceux dont N1 a besoin (`NON_ACTIVEE`, `EN_ACTIVATION`, `ACTIVE`, `ATTEND_ACTIVATIONS`, `APPELANTE`, `EN_SELECTION`, `EN_DELAI`, `ATTEND_DEPENDANTES`, `ACHEVEE`, `TERMINEE`). `TERMINABLE` et `ANORMALE` viendront avec le lot N3.
4. **Pas de préemption par priorité** encore : les files par priorité existent, la cession de main à une tâche plus prioritaire qu'on réchauffe est au lot N2.
5. **`PHOTOGRAPHIER`** est appelée par `CREER_TACHE` elle-même, pour garder la règle du lot T1 : la procédure qui photographie est appelée directement par le créateur.

## 3. Forme « déjà expansée » employée par les témoins

C'est la forme que l'expanseur devra produire.

```ada
  procedure CORPS_T is									-- le corps de tache : procedure sans parametre
  begin
    begin
      declare
	<declarations>
      begin
	TASKING.FIN_D_ACTIVATION( TRUE );
	<instructions>
      end;
    exception
      when others =>  TASKING.EXCEPTION_NON_TRAITEE;
    end;
    TASKING.ACHEVER;
  end CORPS_T;

  TASKING.ENTRER_MAITRE;								-- construction qui declare des taches
  TASKING.CREER_TACHE( T, ( CORPS_T'ADDRESS, NB_ENTREES, PRIORITE, TAILLE ), LISTE );
  TASKING.ACTIVER( LISTE );								-- au begin
  ...
  TASKING.QUITTER_MAITRE;

  TASKING.APPELER( T, ENTREE, BLOC'ADDRESS );						-- T.E (...)

  TASKING.ACCEPTER( ENTREE, A );							-- accept E (...) do ... end;
  declare
    P : BLOC_DES_PARAMETRES;
    for P use at A;
  begin
    ...
  end;
  TASKING.FIN_DE_RENDEZ_VOUS;
```

## 4. Témoins

| Témoin | Ce qu'il vérifie |
|---|---|
| `taches1` | tampon à deux entrées, producteur, consommateur : paramètres `in` et `out`, ordre des rendez-vous, `'COUNT`, `'CALLABLE`, `'TERMINATED`, attente des dépendantes, `TASKING_ERROR` à l'appel d'une tâche terminée |
| `taches2` | ordre des réveils de `delay`, `delay 0.0` ; maîtres emboîtés (un bloc attend ses dépendantes, pas celles du bloc englobant) ; tâche mère de tâches ; échec d'activation ; tâche jamais activée |
| `taches3` | 10 000 tâches créées et terminées une à une ; deux fois 40 tâches vivantes ensemble sur une même entrée |
| essai `etreinte1` (hors témoins : il s'arrête avec le code 1) | message d'étreinte fatale |

Deux traces attendues étaient fausses à l'écriture (`points1` au lot T1, `taches2` ici) : à priorité égale, une tâche qu'on réchauffe passe derrière celle qui s'exécute. Le noyau avait raison les deux fois.

## 5. Mesures

Le compilateur est celui du dépôt à `4e0b71d`, inchangé. La référence est une campagne faite ici avec le runtime d'origine (`camp_n1`).

| Contrôle | Résultat |
|---|---|
| `taches1`, `taches2`, `taches3`, `points1` | PASSED avec T1 et T2 ; les trois nouveaux aussi par fasmg |
| Point fixe T2 = T3 | 12 353 896 octets (TLALOC ne nomme pas `TASKING`) |
| `TASKING.FINC` et `TASKING.BDY.FINC` | identiques écrits par T1 et par T2 |
| Série C, T1 (`camp_n1b`) et T2 (`camp_n1b_t2`) | 1 884 et 1 884 ; aucun écart test par test avec la référence, ni entre T1 et T2 |
| Série A (`camp_n1b_a`) | 116 |
| Témoins | 200 / 210 avec T1 et avec T2 (+ 3) |
| `taches3` | 0,2 s pour 10 000 tâches |

La série B n'a pas été rejouée : elle ne dépend que du frontal, qui n'est pas touché.

## 6. Limites connues

- `APPELER` une tâche créée et jamais activée, puis terminée par la sortie de son maître : l'appelant reste en file (cas d'erreur du lot N3).
- Une exception levée dans le corps d'un `accept` n'est pas encore transmise à l'appelant (lot N3).
- Le bloc de contrôle et la table des entrées d'une tâche terminée ne sont pas rendus (pas d'`UNCHECKED_DEALLOCATION`) : environ 250 octets par tâche créée.
- Le programme principal doit appeler `ENTRER_MAITRE` et `QUITTER_MAITRE` lui-même ; l'attente des tâches de bibliothèque à la fin du programme sera émise par BIND avec l'expanseur.
- Tâches allouées (`new`) : le rang du maître est celui de la construction courante ; le rang relevé à l'élaboration du type accès viendra avec l'expanseur.
- Un seul processeur ; autres cibles que x86-64 Linux : voir `conception_tasking_etape1.md` § 6.

## 7. Pour appliquer

1. Remplacer `bin/tasking.ads` et `bin/tasking.adb`, appliquer le bloc de `machine_code.ads`, ajouter les trois témoins (ou appliquer `tasking_n1.patch`).
2. `comp_PREDEFS` : le runtime est à recompiler (`machine_code.ads` change, donc ses dépendants deviennent obsolètes). Refaire `prepare` pour toute campagne.

## 8. Suite : lot N2

Sélection complète (`ATTENDRE_UN_APPEL` : gardes, `else`, `delay`), appels conditionnels et temporisés, familles d'entrées, priorités et préemption à la sortie du noyau.
