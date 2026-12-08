# Tasking, lot N1 : le noyau (création, activation, maîtres, terminaison, delay, rendez-vous simples)

Sur le dépôt à `4e0b71d`. Un seul bloc ancre / remplacement ; le reste est en modules entiers.

## Modules entiers (remplacent ou s'ajoutent)

- `bin/tasking.ads` (remplace)
- `bin/tasking.adb` (remplace)
- `tests_TLALOC/taches1.ada`, `taches2.ada`, `taches3.ada` (nouveaux)

## `bin/machine_code.ads`

### type ASM_OPCODE

**Ancre**

```ada
			    SYS_CTX_SAVE,	SYS_CTX_RESTORE,						-- services machine 16 et 17 (LLIR V8)
			    DROP,	DUP,
```

**Bloc à remplacer**

```ada
			    DB,	LI,	LIF,	LCA,	LINK,	UNLINK,
```

**Bloc à insérer à la place**

```ada
			    DB,	LI,	LIF,	LCA,	SYS_EXIT,	LINK,	UNLINK,
```
