# Lot 37 — Nom de fichier vide (x86-64), fichiers temporaires de TEXT_IO

Base : lot 36. Six fichiers : un émetteur de TARGET_CODE, trois fichiers de macros fasmg x86-64, et le runtime
`bin/text_io.ads` / `bin/text_io.adb`. `lot37.patch` : `patch -p1` à la racine. **Le runtime change : régénérer
`bin/ADA__LIB`** (comme au lot 30).

## Diagnostic

28 tests ce3 s'arrêtaient sur SIGSEGV juste après leur en-tête, sans instance générique. Ils ont tous en commun
`CREATE (FILE)` sans nom. Un sondage montre que `CREATE (FILE, OUT_FILE, "")` plante aussi, alors que
`CREATE (FILE, OUT_FILE, "x.tmp")` passe. Sous gdb, le plantage est dans la copie du nom vers un tampon terminé par
NUL : `lodsb ; stosb ; loop`, avec `rcx` = longueur. Pour une longueur nulle, `loop` décrémente d'abord `rcx`, qui
passe à −1, puis copie 2⁶⁴ octets.

- C'est la séquence `COPY_STRING_APPEND_NUL` des macros fasmg x86-64 et son double `E_COPY_STRING_NUL` dans
  TARGET_CODE, utilisés par `SYS_FILE_CREATE`, `SYS_FILE_OPEN` et `SYS_FILE_DELETE`.
- Les émetteurs AArch64 (`cbz`) et RISC-V (`beq`) testaient déjà la longueur nulle, comme `BLKMOV` sur x86-64
  (`test rcx, rcx ; jz`).

Une fois le plantage corrigé, `CREATE` avec un nom nul lève USE_ERROR, et les tests deviendraient NOT_APPLICABLE.
Or LRM 14.2.1(3) demande dans ce cas un **fichier temporaire**. C'est ce que fait désormais `TEXT_IO.CREATE`.

Résultats : T1m 812 → 838, T2 815 → 841 : mêmes 26 gagnés (24 ce3, plus ce2109c et ce2202a, que le plantage du nom vide touchait aussi par `SEQUENTIAL_IO`), 0 perdu des deux côtés ; point fixe T2 = T3 (8 800 120 octets) ; tous les témoins passent avec T1 et T2, plus `tmpfic1`.

---

## 1. `src/target_code/target_code-emits-x86_64_target.adb`

### 1a. Procédure `E_COPY_STRING_NUL`

Ancre :

```ada
    B( 16#48# ); B( 16#8D# ); B( 16#7D# ); B( 16#08# );							--| lea rdi, [rbp+8]
    B( 16#FC# );											--| cld
```

Bloc à remplacer :

```ada
    B( 16#AC# ); B( 16#AA# );										--| lodsb ; stosb
    B( 16#E2# ); B( 16#FC# );										--| loop
```

Bloc à insérer :

```ada
    B( 16#E3# ); B( 16#04# );										--| jrcxz +4 : chaine vide (rcx = 0), sinon
    B( 16#AC# ); B( 16#AA# );										--| lodsb ; stosb		loop copierait 2**64
    B( 16#E2# ); B( 16#FC# );										--| loop			octets
```

(`ecx` est calculé par des opérations 32 bits, donc `rcx` est étendu par des zéros : `jrcxz` teste bien la
longueur. Le saut de +4 passe `lodsb`, `stosb` et `loop`.)

### 1b. Fonction `SIZE_OF` : tailles des trois instructions qui utilisent la copie (+2 octets)

Bloc à remplacer :

```ada
    elsif  M = "SYS_FILE_CREATE"  then return  58;
    elsif  M = "SYS_FILE_OPEN"  then return  54;
```

Bloc à insérer :

```ada
    elsif  M = "SYS_FILE_CREATE"  then return  60;							--| + jrcxz (chaine vide) dans E_COPY_STRING_NUL
    elsif  M = "SYS_FILE_OPEN"  then return  56;
```

Puis, quelques lignes plus bas, remplacer :

```ada
    elsif  M = "SYS_FILE_DELETE"  then return  50;
```

par :

```ada
    elsif  M = "SYS_FILE_DELETE"  then return  52;
```

---

## 2. `src/expander/fasmg/codi_x86_64L.finc`, `codi_x86_64W.finc`, `codi_x86_64U.finc` — macro `COPY_STRING_APPEND_NUL`

Même correction dans les trois fichiers. La macro CHAR16 de l'UEFI, qui suit dans `codi_x86_64U.finc`, teste déjà
le nom vide (`test ecx, ecx ; jz n_done`).

Ancre :

```
  db 0x48, 0x8D, 0x7D, 0x08						; lea rdi, [rbp+0x8]	(on va empiler la chaine sur la pile)
  db 0xFC								; cld			(direction flag montant)
```

Bloc à insérer (après l'ancre, avant `; transfer:`) :

```
  db 0xE3, 0x04							; jrcxz +4		(chaine vide : sans ce saut, loop copierait 2**64 octets)
```

---

## 3. `bin/text_io.ads` — partie privée, `FILE_TYPE`

Ancre :

```ada
			  AT_END_OF_FILE	: BOOLEAN		:= FALSE;
```

Bloc à insérer (avant `end record;`) :

```ada
			  IS_TEMP	: BOOLEAN		:= FALSE;	-- LRM 14.2.1 : CREATE sans nom, fichier temporaire
```

---

## 4. `bin/text_io.adb`

### 4a. Déclarations du corps

Ancre :

```ada
  STDOUT_COL		: POSITIVE_COUNT	:= 1;
```

Bloc à insérer :

```ada
  TEMP_COUNT		: NATURAL		:= 0;						-- fichiers temporaires crees (CREATE sans nom)
```

### 4b. Procédure `CREATE` : nom nul, fichier temporaire

Ancre :

```ada
  begin
    if  FILE.IS_OPENED  then raise STATUS_ERROR; end if;					-- LRM 14.2.1(4)
```

Bloc à insérer (avant `ERR_OR_ID := CREATE_SYSTEM_CALL( NAME );`) :

```ada
    if  NAME'LENGTH = 0  then								-- LRM 14.2.1(3) : nom nul -> fichier
      TEMP_COUNT := TEMP_COUNT + 1;							-- temporaire, nom engendre dans le
      declare										-- repertoire courant, supprime a CLOSE
        NUM	:constant STRING	:= INTEGER'IMAGE( TEMP_COUNT );
      begin
        CREATE( FILE, MODE, "TLALOC_TMP_" & NUM( NUM'FIRST + 1 .. NUM'LAST ) & ".tmp", FORM );
      end;
      FILE.IS_TEMP := TRUE;
      return;
    end if;
```

Et dans la branche de succès, ancre :

```ada
      FILE.AT_END_OF_FILE	:= FALSE;
```

Bloc à insérer :

```ada
      FILE.IS_TEMP		:= FALSE;
```

### 4c. Procédure `CLOSE` : suppression du fichier temporaire

Ancre :

```ada
    end	CLOSE_SYSTEM_CALL;
    -----------------
```

Bloc à insérer (fonction locale, même code que celle de `DELETE`) :

```ada

		------------------
    function	DELETE_SYSTEM_CALL  ( NAME : STRING )	return INTEGER			-- fichier temporaire : supprime
    is		------------------							-- a la fermeture (LRM 14.2.1)
    begin
      ASM_OP_2'( OPCODE => La, LVL => 2, OFS => -8 );
      ASM_OP_0'( OPCODE => SYS_FILE_DELETE );
      ASM_OP_2'( OPCODE => SD, LVL => 2, OFS => -16 );

    end	DELETE_SYSTEM_CALL;
	------------------
```

Puis, dans le corps de `CLOSE`, ancre :

```ada
    FILE.ID := -1;
    FILE.IS_OPENED := FALSE;
```

Bloc à insérer :

```ada
    if  FILE.IS_TEMP  then
      ERR_CODE := DELETE_SYSTEM_CALL( FILE.NAME( 1 .. FILE.NAME_LEN ) );
      FILE.IS_TEMP := FALSE;
    end if;
```

`DELETE` appelle `CLOSE` : pour un fichier temporaire, le second `unlink` échoue sans effet (code ignoré).

---

## Hors lot

- `SEQUENTIAL_IO` et `DIRECT_IO` ont le même `CREATE` sans traitement du nom nul. Un compteur par paquetage
  générique donnerait le même nom à deux instances d'un même programme : à traiter avec les génériques. Il faudra un
  compteur commun, par exemple exporté par TEXT_IO.
- Suites révélées dans ce3, défauts de comportement de TEXT_IO :
  - END_ERROR sur les terminateurs de page et de ligne (ce3111b, ce3115a, ce3406c, ce3407a/c, ce3408a/c) ;
  - DATA_ERROR dans certains `GET` (ce3704d/o, ce3804g/h/m/n) ;
  - plantages ce3605e et ce3906a.

## Témoin

`tmpfic1.ada` : `CREATE (FILE)` et `CREATE (FILE, OUT_FILE, "")`, écriture, `RESET` en lecture, relecture, `CLOSE` ;
`NAME (FILE)` non vide ; deux fichiers temporaires ouverts ensemble ; fichier nommé en non-régression.
