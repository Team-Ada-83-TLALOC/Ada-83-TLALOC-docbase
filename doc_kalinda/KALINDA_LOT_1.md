# KALINDA — Lot 1 : concurrence et confinement

Base : lot 0 appliqué (ménage compris). Patch : `KALINDA_LOT_1.patch`, 10 fichiers.

`kalinda-draw-impl.adb` et `kalinda-files-impl.adb` ont des fins de ligne CRLF : le patch les conserve. `git apply` s'en accommode sans option.

Dans les blocs ci-dessous, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Dans les sources, ils restent en colonne 121, en tabulations de 10.

## Objet

| Avant | Après |
|---|---|
| Toute exception non traitée **gèle** le système, sans aucun message | le système **s'arrête et affiche l'exception** : `raised ADA.IO_EXCEPTIONS.NAME_ERROR : kalinda-files-impl.adb:1246` (code de sortie 1) |
| Cleanup › Shutdown se termine lui-même par une exception (`TASKING_ERROR`), puis gèle | Shutdown **termine proprement** (code de sortie 0) |
| **90 % de CPU** au repos | **1 %** |
| 3 `pragma IMPORT` (Ada 95) | `pragma INTERFACE (C, …)` (Ada 83) |

## Principe

**Les tâches serveurs sont `SERVICE`, `CURSOR_ACCESS`, `EXCLUSIVITE` et `SEMAPHORE`.** Elles ne surveillent plus le drapeau `ASM_CODE.HALTED` : elles se terminent par l'alternative `terminate`, c'est-à-dire quand plus aucune tâche ne peut les appeler. C'est la règle Ada, et elle est juste par construction.

Le défaut de l'ancienne manière se voyait sur Shutdown :
1. `HALTED` passait à vrai.
2. `SERVICE` sortait de sa boucle dès son rendez-vous suivant.
3. Le Finder voulait encore dessiner (`HILITE_MENU`, puis `INVERT_RECT`) et appelait une tâche terminée, d'où un `TASKING_ERROR`.

**Les tâches actives sont `LISTEN` et `DETECTE_INSERTION_EJECTION`.** Elles n'ont pas d'entrée et gardent leur test de `HALTED`.

**`SYSTEME` reçoit un traite-exception de dernier niveau.** Il arrête la machine (`SLIT`, `HALTED`), puis relève l'exception. Les tâches actives sortent alors de leur boucle et les tâches serveurs se terminent. Le runtime peut ensuite finir le programme, et GNAT affiche le nom de l'exception et l'endroit où elle a été levée.

**Aucune exception ne garde un verrou.** Les procédures qui prennent `EXCLUSIVITE` ou `CURSOR_ACCESS` rendent le verrou dans un traite-exception avant de relever. Sans cela, `LISTEN` resterait bloquée sur le verrou et ne pourrait jamais voir `HALTED`.

**Attente au repos.** Quand la file est vide, `GET_NEXT_EVENT` fait un appel d'entrée temporisé, `EXCLUSIVITE.ATTENDRE`, borné à un top (1/60 s, la cadence du Mac Plus). Un `POST_EVENT` le réveille immédiatement. L'interface reste celle du Mac : `GET_NEXT_EVENT` rend toujours `NULL_EVENT` s'il n'y a rien. C'est un premier pas, en Ada 83 pur, vers l'attente bloquante de la piste MultiFinder.

`VIDEO_DRVR` (code commun) et `DRAW.IMPL` (code universel) **ne dépendent plus d'`ASM_CODE`**.

---

## 1.1 `SYSTEME` — arrêt machine sur exception non traitée

`src/systeme.adb`, lignes 13–19 du lot 0. **Ancre :** `FINDER_CODE.GO;`

Bloc à remplacer :
```ada
  FINDER_CODE.GO;

  loop
    ASM_CODE.PROC_WAIT;
  end loop;

end                                     SYSTEME;
```
Bloc à insérer :
```ada
  FINDER_CODE.GO;                                            --| LE FINDER NE REND LA MAIN QU'A L'ARRET DE LA MACHINE

  while not ASM_CODE.HALTED loop                             --| SINON ATTENDRE L'ARRET
    ASM_CODE.PROC_WAIT;
  end loop;

exception
  when others =>                                             --| EXCEPTION NON TRAITEE PAR LE SYSTEME OU PAR LE FINDER :
    ASM_CODE.SLIT;                                           --| ARRET MACHINE ; LES TACHES PILOTES QUITTENT LEUR BOUCLE
    ASM_CODE.HALTED := TRUE;                                 --| ET LES TACHES SERVEURS SE TERMINENT PAR LEUR ALTERNATIVE TERMINATE
    raise;                                                   --| PROPAGATION A L'ENVIRONNEMENT (SOUS LINUX : MESSAGE DE GNAT)

end                                     SYSTEME;
```

La boucle d'attente finale devient `while not ASM_CODE.HALTED`. Elle n'est parcourue que si le Finder rendait la main sans arrêt machine, ce qui n'arrive pas aujourd'hui. Avec `loop … end loop`, le programme ne pouvait jamais se terminer.

## 1.2 `VIDEO_DRVR.SERVICE` (`hide/`) — `terminate`, survie aux exceptions

On retire `ASM_CODE` de la clause `with`, puisqu'il n'est plus utilisé :

`src/hide/video_drvr.adb`, ligne 7 du lot 0. **Ancre :** `with SYSTEM, ASM_CODE;`

Bloc à remplacer :
```ada
with SYSTEM, ASM_CODE;
```
Bloc à insérer :
```ada
with SYSTEM;
```

**Survie aux exceptions.** Une exception levée dans un corps d'accept est transmise à l'appelant, mais elle sort aussi de l'instruction `accept` dans le serveur. Sans traite-exception, `SERVICE` mourait, en silence en Ada 83, et tout dessin ultérieur levait `TASKING_ERROR`. Le `select` est donc enveloppé dans un bloc :

`src/hide/video_drvr.adb`, lignes 638–639 du lot 0. **Ancre :** `task body SERVICE … loop`

Bloc à remplacer :
```ada
    loop
    select
```
Bloc à insérer :
```ada
    loop
    begin                                                    --| LE SERVEUR SURVIT AUX EXCEPTIONS DE SES CORPS D'ACCEPT
    select
```

`src/hide/video_drvr.adb`, lignes 668–670 du lot 0. **Ancre :** `end select; (fin du corps de SERVICE)`

Bloc à remplacer :
```ada
    end select;
      exit when not ASM_CODE.INTERRUPTIONS_ON and ASM_CODE.HALTED;
    end loop;
```
Bloc à insérer :
```ada
    or
      terminate;                                             --| ARRET DU SYSTEME : PLUS AUCUN APPELANT POSSIBLE
    end select;
    exception
      when others => null;                                   --| L'EXCEPTION A AUSSI ETE TRANSMISE A L'APPELANT ; LE SERVEUR CONTINUE
    end;
    end loop;
```

Les six `accept` ne changent pas. Leur indentation n'a pas été retouchée, pour que le patch reste lisible.

## 1.3 `DRAW.IMPL` — `CURSOR_ACCESS` et verrou du curseur

`src/impl_sys/kalinda-draw-impl.adb`, ligne 6 du lot 0. **Ancre :** `with ASM_CODE, UNCHECKED_CONVERSION, VIDEO_DRVR, GLOBALES;`

Bloc à remplacer :
```ada
with ASM_CODE, UNCHECKED_CONVERSION, VIDEO_DRVR, GLOBALES;
```
Bloc à insérer :
```ada
with UNCHECKED_CONVERSION, VIDEO_DRVR, GLOBALES;
```

`src/impl_sys/kalinda-draw-impl.adb`, lignes 620–622 du lot 0. **Ancre :** `task body CURSOR_ACCESS is`

Bloc à remplacer :
```ada
    end select;
    exit when not ASM_CODE.INTERRUPTIONS_ON and ASM_CODE.HALTED;  --| FIN DE TACHE A L ARRET MACHINE
  end loop;
```
Bloc à insérer :
```ada
    or
      terminate;                                             --| ARRET DU SYSTEME : PLUS AUCUN APPELANT POSSIBLE
    end select;
  end loop;
```

`OBSCURCIR_OU_HIDE_CURSOR` et `SHOW_CURSOR` prennent le verrou dès leur première instruction. Le traite-exception ne peut donc être atteint qu'avec le verrou pris :

`src/impl_sys/kalinda-draw-impl.adb`, ligne 670 du lot 0. **Ancre :** `end OBSCURCIR_OU_HIDE_CURSOR;`

Bloc à remplacer :
```ada
end       OBSCURCIR_OU_HIDE_CURSOR;
```
Bloc à insérer :
```ada
exception
  when others =>                                             --| NE JAMAIS GARDER LE VERROU SUR EXCEPTION
    CURSOR_ACCESS.UNLOCK;
    raise;

end       OBSCURCIR_OU_HIDE_CURSOR;
```

`src/impl_sys/kalinda-draw-impl.adb`, ligne 725 du lot 0. **Ancre :** `end SHOW_CURSOR;`

Bloc à remplacer :
```ada
end       SHOW_CURSOR;
```
Bloc à insérer :
```ada
exception
  when others =>                                             --| NE JAMAIS GARDER LE VERROU SUR EXCEPTION
    CURSOR_ACCESS.UNLOCK;
    raise;

end       SHOW_CURSOR;
```


## 1.4 `FILES.IMPL` — tâche `SEMAPHORE` de volume

Il y a une tâche par volume monté, allouée au niveau bibliothèque. L'alternance `if BUSY … else … end if` ne permettait pas d'offrir `terminate` ; on passe à un `select` gardé.

`src/impl_sys/kalinda-files-impl.adb`, lignes 364–368 du lot 0. **Ancre :** `task body SEMAPHORE is`

Bloc à remplacer :
```ada
    loop
      if BUSY then accept FIN do BUSY := FALSE; end;
      else accept ATT do BUSY := TRUE; end;
      end if;
    end loop;
```
Bloc à insérer :
```ada
    loop
      select
        when not BUSY         => accept ATT                 do BUSY := TRUE; end;
      or
        when BUSY             => accept FIN                 do BUSY := FALSE; end;
      or
        terminate;                                           --| ARRET DU SYSTEME : PLUS AUCUN APPELANT POSSIBLE
      end select;
    end loop;
```

Les appels `VCB(…).VTSK.ATT / FIN` du File Manager ne rendent pas encore le verrou sur exception. C'est sans conséquence pour l'arrêt, puisque seul le Finder y accède. À reprendre avec le File Manager.

## 1.5 `EVENTS.IMPL` — verrou, signal de postage, attente au repos, défauts de la file

**Durée d'attente.** Ancre : `CARET_INTERVAL`.

`src/impl_sys/kalinda-events-impl.adb`, ligne 68 du lot 0. **Ancre :** `CARET_INTERVAL`

Bloc à remplacer :
```ada
  CARET_INTERVAL                        : DURATION                    := 0.3;
```
Bloc à insérer :
```ada
  CARET_INTERVAL                        : DURATION                    := 0.3;
  ATTENTE_AU_REPOS                      : DURATION                    := 1.0 / 60.0;  --| ATTENTE MAXIMALE DE GET_NEXT_EVENT SUR FILE VIDE (UN TOP DU MAC PLUS)
```

**`EXCLUSIVITE`.** Elle devient un `select` gardé, avec deux entrées nouvelles et `terminate`.
- `FIN_POSTAGE` rend le verrou et note qu'un événement a été posté.
- `ATTENDRE` n'est acceptée que dans ce cas.

`src/impl_sys/kalinda-events-impl.adb`, lignes 102–115 du lot 0. **Ancre :** `task EXCLUSIVITE is`

Bloc à remplacer :
```ada
  task EXCLUSIVITE is
    entry DEBUT;
    entry FIN;
  end;

  task body EXCLUSIVITE is
    BUSY  : BOOLEAN := FALSE;
  begin
    loop
      if BUSY then accept FIN do BUSY := FALSE; end;
      else accept DEBUT do BUSY := TRUE; end;
      end if;
    end loop;
  end;
```
Bloc à insérer :
```ada
  task EXCLUSIVITE is                                        --| VERROU DE LA FILE DES EVENEMENTS ET SIGNAL DE POSTAGE
    entry DEBUT;                                             --| PRENDRE LE VERROU
    entry FIN;                                               --| RENDRE LE VERROU
    entry FIN_POSTAGE;                                       --| RENDRE LE VERROU EN SIGNALANT UN EVENEMENT POSTE
    entry ATTENDRE;                                          --| ACCEPTEE DES QU'UN EVENEMENT A ETE POSTE (APPEL TEMPORISE)
  end;

  task body EXCLUSIVITE is
    BUSY  : BOOLEAN := FALSE;                                --| VERROU PRIS
    POSTE : BOOLEAN := FALSE;                                --| EVENEMENT POSTE DEPUIS LE DERNIER ATTENDRE ACCEPTE
  begin
    loop
      select
        when not BUSY         => accept DEBUT               do BUSY := TRUE; end;
      or
        when BUSY             => accept FIN                 do BUSY := FALSE; end;
      or
        when BUSY             => accept FIN_POSTAGE         do BUSY := FALSE; POSTE := TRUE; end;
      or
        when POSTE            => accept ATTENDRE            do POSTE := FALSE; end;
      or
        terminate;                                           --| ARRET DU SYSTEME : PLUS AUCUN APPELANT POSSIBLE
      end select;
    end loop;
  end;
```

**`FREE_NOT_OLDEST` (défaut réel).**
- `PREC := ELT` faisait de l'élément retiré le « précédent ».
- Surtout, `RECENT` n'était pas mis à jour quand on retirait la fin de file. Le `POST_EVENT` suivant chaînait alors derrière un élément libéré.
- Le seul appelant actif est `RETIRE_OU_DISPO_SYSTEME`, quand l'événement pris n'est pas en tête de file. C'est rare aujourd'hui, puisque le Finder accepte presque tout, mais cela corrompait la file.

`src/impl_sys/kalinda-events-impl.adb`, lignes 149–150 du lot 0. **Ancre :** `procedure FREE_NOT_OLDEST … begin`

Bloc à remplacer :
```ada
  EVB( PREC ).NEXT := EVB( ELT ).NEXT; PREC := ELT;          --| CONTOURNER L'ELEMENT ET AVANCER PRECEDENT
  ELT := EVB( ELT ).NEXT;                                    --| AVANCER LE PARCOURS AU SUIVANT
```
Bloc à insérer :
```ada
  EVB( PREC ).NEXT := EVB( ELT ).NEXT;                       --| CONTOURNER L'ELEMENT ; PREC RESTE LE PRECEDENT DU SUIVANT
  if RECENT = ELT then RECENT := PREC; end if;               --| L'ELEMENT RETIRE ETAIT LA FIN DE FILE
  ELT := EVB( ELT ).NEXT;                                    --| AVANCER LE PARCOURS AU SUIVANT
```

**`RETIRE_OU_DISPO_SYSTEME`** rend le verrou sur exception :

`src/impl_sys/kalinda-events-impl.adb`, ligne 196 du lot 0. **Ancre :** `end RETIRE_OU_DISPO_SYSTEME;`

Bloc à remplacer :
```ada
end       RETIRE_OU_DISPO_SYSTEME;
```
Bloc à insérer :
```ada
exception
  when others =>                                             --| NE JAMAIS GARDER LE VERROU SUR EXCEPTION
    EXCLUSIVITE.FIN;
    raise;

end       RETIRE_OU_DISPO_SYSTEME;
```

**`POST_EVENT`** rend le verrou par `FIN_POSTAGE`, qui réveille un `GET_NEXT_EVENT` en attente, et le rend aussi sur exception :

`src/impl_sys/kalinda-events-impl.adb`, lignes 267–270 du lot 0. **Ancre :** `<<FIN>> (fin de POST_EVENT)`

Bloc à remplacer :
```ada
    EXCLUSIVITE.FIN;
  end if;

end       POST_EVENT;
```
Bloc à insérer :
```ada
    EXCLUSIVITE.FIN_POSTAGE;                                 --| RENDRE LE VERROU ET REVEILLER UN GET_NEXT_EVENT EN ATTENTE
  end if;

exception
  when others =>                                             --| NE JAMAIS GARDER LE VERROU SUR EXCEPTION
    EXCLUSIVITE.FIN;
    raise;

end       POST_EVENT;
```

**`FLUSH_EVENTS` (défauts latents).** La procédure n'a pas d'appelant aujourd'hui, mais c'est une routine de l'interface (Inside Macintosh, `FlushEvents`). Ses défauts :
- `EVB( E )` était lu avant le test `E = NO_EVT`, alors que `EVB` est indexé de 1 à 20 : `CONSTRAINT_ERROR` sur file vide, verrou tenu.
- La première boucle ne relisait pas la tête de file après `FREE_OLDEST`, et la seconde repartait d'un élément libéré.
- `OLDEST` était lu avant la prise du verrou.

Le corps est réécrit entre l'en-tête et `end FLUSH_EVENTS;`.

`src/impl_sys/kalinda-events-impl.adb`, lignes 275–302 du lot 0. **Ancre :** `procedure FLUSH_EVENTS`

Bloc à remplacer :
```ada

  E       : EVT     := OLDEST;
  PREC    : EVT     := NO_EVT;
begin
  EXCLUSIVITE.DEBUT;

SUPPRESS_HEADS:
  loop                                                       --| SUPPRESSIONS SUCCESSIVES EVENTUELLES DES PREMIERS PLUS ANCIENS
    if (EVB( E ).EV.WHAT / STOP_MASK) or else (E = NO_EVT) then  --| SI LE MESSAGE EVENEMENT PARCOURU STOPPE, TERMINER TOUT
      goto FIN;
    end if;
    exit when not (EVB( E ).EV.WHAT / FLUSH_MASK);           --| SI LE MESSAGE N'EST PAS PURGEABLE SORTIR DE CETTE PREMIERE BOUCLE
    FREE_OLDEST;                                             --| LIBERER L'ELEMENT DE TETE
  end loop SUPPRESS_HEADS;

SUPPRESS_INSIDE:
  loop
    PREC := E; E := EVB( E ).NEXT;                           --| AVANCER AU SUIVANT
    exit when (EVB( E ).EV.WHAT / STOP_MASK) or else (E = NO_EVT);  --| SI LE MESSAGE EVENEMENT PARCOURU STOPPE OU SI L'ON PASSE LA FIN DE FILE, SORTIR
    if EVB( E ).EV.WHAT / FLUSH_MASK then                    --| SI LE MESSAGE EST A PURGER
      FREE_NOT_OLDEST( PREC, E );                            --| LIBERER L'ELEMENT DE LA FILE
    end if;
  end loop SUPPRESS_INSIDE;

<<FIN>>
  EXCLUSIVITE.FIN;

end       FLUSH_EVENTS;
```
Bloc à insérer :
```ada

  E       : EVT;
  PREC    : EVT     := NO_EVT;
begin
  EXCLUSIVITE.DEBUT;
  E := OLDEST;                                               --| LECTURE DE LA FILE SOUS VERROU

SUPPRESS_HEADS:
  loop                                                       --| SUPPRESSIONS SUCCESSIVES EVENTUELLES DES PREMIERS PLUS ANCIENS
    if (E = NO_EVT) or else (EVB( E ).EV.WHAT / STOP_MASK) then  --| FIN DE FILE OU MESSAGE QUI STOPPE : TERMINER TOUT
      goto FIN;
    end if;
    exit when not (EVB( E ).EV.WHAT / FLUSH_MASK);           --| SI LE MESSAGE N'EST PAS PURGEABLE SORTIR DE CETTE PREMIERE BOUCLE
    FREE_OLDEST;                                             --| LIBERER L'ELEMENT DE TETE
    E := OLDEST;                                             --| ET REPRENDRE SUR LA NOUVELLE TETE
  end loop SUPPRESS_HEADS;

  PREC := E; E := EVB( E ).NEXT;                             --| LA TETE E EST CONSERVEE : PARCOURIR LA SUITE
SUPPRESS_INSIDE:
  while (E /= NO_EVT) and then not (EVB( E ).EV.WHAT / STOP_MASK) loop  --| JUSQU'A LA FIN DE FILE OU A UN MESSAGE QUI STOPPE
    if EVB( E ).EV.WHAT / FLUSH_MASK then                    --| SI LE MESSAGE EST A PURGER
      FREE_NOT_OLDEST( PREC, E );                            --| LE LIBERER : E PASSE AU SUIVANT, PREC NE BOUGE PAS
    else
      PREC := E; E := EVB( E ).NEXT;                         --| SINON AVANCER
    end if;
  end loop SUPPRESS_INSIDE;

<<FIN>>
  EXCLUSIVITE.FIN;

exception
  when others =>                                             --| NE JAMAIS GARDER LE VERROU SUR EXCEPTION
    EXCLUSIVITE.FIN;
    raise;

end       FLUSH_EVENTS;
```

**`GET_NEXT_EVENT`.** C'est l'attente au repos. Un paramètre `out` n'est pas lisible en Ada 83, d'où la variable locale `E`.

`src/impl_sys/kalinda-events-impl.adb`, lignes 453–457 du lot 0. **Ancre :** `procedure GET_NEXT_EVENT`

Bloc à remplacer :
```ada

begin
  RETIRE_OU_DISPO_APPLICATION( MASK, THE_EVENT, TRUE );

end       GET_NEXT_EVENT;
```
Bloc à insérer :
```ada

  E       : EVENT_RECORD;                                    --| UN PARAMETRE OUT N'EST PAS LISIBLE EN ADA 83
begin
  RETIRE_OU_DISPO_APPLICATION( MASK, E, TRUE );
  if E.WHAT = NULL_EVENT then                                --| RIEN A TRAITER :
    select
      EXCLUSIVITE.ATTENDRE;                                  --| ATTENDRE QU'UN EVENEMENT SOIT POSTE,
    or
      delay ATTENTE_AU_REPOS;                                --| AU PLUS UN TOP (TACHES DE FOND DE L'APPLICATION : TE_IDLE ...)
    end select;
  end if;
  THE_EVENT := E;

end       GET_NEXT_EVENT;
```


## 1.6 X11 — `pragma INTERFACE (C, …)` au lieu de `pragma IMPORT`

`pragma IMPORT` est de l'Ada 95. En Ada 83, `pragma INTERFACE (C, X)` ne donne pas le nom externe. On nomme donc les sous-programmes Ada comme les fonctions C : GNAT prend pour nom externe le nom Ada en minuscules. `kalinda_x11.c` ne change pas. `nm` confirme les symboles `kx11_open`, `kx11_present` et `kx11_next`.

`src/x86_64_X11/video_drvr-frame_buffer.adb`, lignes 19–22 du lot 0. **Ancre :** `X_MAX, Y_MAX : INTEGER := -1;`

Bloc à remplacer :
```ada
  function X_OPEN (WIDTH, HEIGHT : LONG) return LONG;
  pragma IMPORT(C, X_OPEN, "kx11_open");
  procedure X_PRESENT (A : SYSTEM.ADDRESS; X0, Y0, X1, Y1 : LONG);
  pragma IMPORT(C, X_PRESENT, "kx11_present");
```
Bloc à insérer :
```ada
  -- Ada 83 : pragma INTERFACE ; GNAT donne au sous-programme le nom externe
  -- de son nom Ada en minuscules, ici kx11_open et kx11_present (kalinda_x11.c).
  function KX11_OPEN (WIDTH, HEIGHT : LONG) return LONG;
  pragma INTERFACE(C, KX11_OPEN);
  procedure KX11_PRESENT (A : SYSTEM.ADDRESS; X0, Y0, X1, Y1 : LONG);
  pragma INTERFACE(C, KX11_PRESENT);
```

`src/x86_64_X11/video_drvr-frame_buffer.adb`, ligne 72 du lot 0. **Ancre :** `procedure OP_OK_REFRESH`

Bloc à remplacer :
```ada
      X_PRESENT(BUFFER'ADDRESS, LONG(X_MIN), LONG(Y_MIN),
```
Bloc à insérer :
```ada
      KX11_PRESENT(BUFFER'ADDRESS, LONG(X_MIN), LONG(Y_MIN),
```

`src/x86_64_X11/video_drvr-frame_buffer.adb`, ligne 82 du lot 0. **Ancre :** `begin (elaboration de FRAME_BUFFER)`

Bloc à remplacer :
```ada
  if X_OPEN(LONG(W), LONG(H)) /= 0 then
```
Bloc à insérer :
```ada
  if KX11_OPEN(LONG(W), LONG(H)) /= 0 then
```

`src/x86_64_X11/x11_input.adb`, lignes 6–7 du lot 0. **Ancre :** `use TYPES, KALINDA, KALINDA.DRAW, KALINDA.EVENTS;`

Bloc à remplacer :
```ada
  function NEXT_EVENT (X, Y, KEY, CH, MODS : SYSTEM.ADDRESS) return LONG;
  pragma IMPORT(C, NEXT_EVENT, "kx11_next");
```
Bloc à insérer :
```ada
  -- Ada 83 : pragma INTERFACE, nom externe kx11_next (kalinda_x11.c).
  function KX11_NEXT (X, Y, KEY, CH, MODS : SYSTEM.ADDRESS) return LONG;
  pragma INTERFACE(C, KX11_NEXT);
```

`src/x86_64_X11/x11_input.adb`, ligne 164 du lot 0. **Ancre :** `for N in 1..64 loop`

Bloc à remplacer :
```ada
        KIND := NEXT_EVENT(X'ADDRESS, Y'ADDRESS, KEY'ADDRESS, CH'ADDRESS, MODS'ADDRESS);
```
Bloc à insérer :
```ada
        KIND := KX11_NEXT(X'ADDRESS, Y'ADDRESS, KEY'ADDRESS, CH'ADDRESS, MODS'ADDRESS);
```


## 1.7 Banc d'essai et documentation

`scripts/essai_x11.sh` (le patch en donne le détail) :
- **Nouveau scénario `arret`** : Cleanup › Shutdown, puis attente de la fin du processus. Les positions `Y_RESTART=135` et `Y_SHUTDOWN=155` sont relevées.
- **Résumé** : il donne le **code de sortie** quand Kalinda s'est terminé.
- **Primitives** : `clic`, `menu`, `capture`, etc. ne font plus rien quand le processus est terminé, au lieu de produire des erreurs.

`README.md` mentionne le scénario `arret`. Dans `doc/KALINDA_TREE.md`, la table des particularismes est mise à jour : `pragma INTERFACE (C, …)`, plus une ligne pour `pragma SHARED`. Celui-ci est bien de l'Ada 83 (RM 9.11), mais GNAT le signale comme non standard.

---

## Validation

Clone neuf de `main`, lot 0 avec son ménage, puis lot 1 :

| Scénario | Lot 0 | Lot 1 |
|---|---|---|
| `bureau` | vivant, CPU 88 % | vivant, **CPU 1 %** |
| `menus` | les 4 menus se déroulent | idem |
| `ouvrir`, `double_clic` | gel (« exception non traitée, le runtime attend la fin des tâches ») | **terminé, code 1**, `raised ADA.IO_EXCEPTIONS.NAME_ERROR : kalinda-files-impl.adb:1246` |
| `arret` | `TASKING_ERROR` dans `HILITE_MENU`, puis gel | **terminé, code 0** |

La cible fb (gelée) se construit toujours. Les trois avertissements « pragma IMPORT is non-standard » ont disparu.

## Limites connues

- **Shutdown avant d'avoir inséré la disquette.** La tâche disquette est bloquée dans `TEXT_IO.GET_LINE`, sur l'invite `DISK (I(nsert) nom >`. Le système attend alors une frappe d'Entrée dans le shell avant de se terminer (vérifié : code 0 ensuite). Ada 83 ne permet pas d'interrompre une lecture bloquée. On pourra plus tard faire passer l'invite par la boucle X11, ou par une lecture non bloquante confinée dans `x86_64_linux/`.
- **Exceptions dans `LISTEN` ou dans la tâche disquette.** Une exception non traitée termine la tâche, en silence en Ada 83 : la souris ou l'invite s'arrêteraient. On n'y touche pas dans ce lot.

## Observations pour les lots suivants

- **`IO_EXCEPTIONS`.** L'exception s'affiche sous le nom `ADA.IO_EXCEPTIONS`. GNAT utilise son propre `IO_EXCEPTIONS`, qui renomme `Ada.IO_Exceptions` ; `src/api/io_exceptions.ads` n'est pas compilé, puisqu'il n'y a pas de `.ali` correspondant. C'est à clarifier pour TLALOC (lot 7).
- **Lecture d'un paramètre `out`.** `RETIRE_OU_DISPO_APPLICATION` lit son paramètre `out E` (`if E.WHAT /= NULL_EVENT`, vers la ligne 441). C'est interdit en Ada 83 (RM 6.2) et GNAT `-gnat83` ne le signale pas. TLALOC devrait le refuser : à recenser au lot 7.
- **Lot 2 : S1.** `BUILD_DIR_LIST` (`finder_code-lists.adb:917`) doit lister la racine du volume quand l'élément ouvert est un volume posé sur le bureau. Il ne doit pas chercher `":"` à partir de la liste du bureau (`FOLD => NO_FOLDER`).
