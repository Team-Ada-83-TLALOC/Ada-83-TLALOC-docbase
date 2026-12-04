# Lot 38 — TEXT_IO : terminateurs de ligne, de page et de fichier (LRM 14.3), état partagé des fichiers

Deux fichiers du runtime : `bin/text_io.ads` et `bin/text_io.adb`. Le patch `lot38.patch` s'applique sur l'état du
lot 37 (`patch -p1`). **Régénérer `bin/ADA__LIB`** ensuite. Aucun changement du compilateur. Témoin : `term1`. Note de
conception : `claude/conception_text_io_terminateurs.md`, avec deux écarts expliqués plus bas (état partagé, dernier
terminateur de page non écrit).

## Lecture de ce document

**Étape 1 — substitution mécanique, faite avant les blocs.** `FILE_TYPE` ne contient plus que `SLOT`, l'indice de
l'état du fichier dans la table `ETATS` du corps. Dans tout `text_io.adb`, chaque accès `FILE.<champ>` devient
`ETATS( FILE.SLOT ).<champ>`, pour les champs `ID`, `NAME`, `NAME_LEN`, `IS_OPENED`, `MODE`, `PAGE_LENGTH`,
`LINE_LENGTH`, `PAGE`, `LINE`, `COL`, `IS_DEFAULT_IO`, `LOOK_AHEAD`, `HAS_LOOK_AHEAD`, `AT_END_OF_FILE`, `IS_TEMP`.
Cela fait 297 remplacements, sans autre changement. C'est l'équivalent de :

```
perl -pi -e 's/\bFILE\.(ID|NAME_LEN|NAME|IS_OPENED|MODE|PAGE_LENGTH|LINE_LENGTH|PAGE|LINE|COL|IS_DEFAULT_IO|LOOK_AHEAD|HAS_LOOK_AHEAD|AT_END_OF_FILE|IS_TEMP)\b/ETATS( FILE.SLOT ).$1/g' bin/text_io.adb
```

**Étape 2 — les blocs ci-dessous**, écrits sur le texte déjà substitué. Le patch contient les deux étapes à la fois.

## Ce qui change

1. **État partagé (LRM 14.2.1).** `SET_OUTPUT (F)` copiait l'enregistrement : après `PUT`, `COL (F)` et `COL`
   divergeaient, et `CLOSE (F)` laissait la sortie courante ouverte. L'état vit maintenant dans
   `ETATS (-1 .. 31)` :
   - case −1 : fichier jamais ouvert, toujours fermé ;
   - cases 0 et 1 : entrée et sortie standard (console) ;
   - cases 2 à 31 : fichiers, alloués en tourniquet par `INSTALLER`, pour qu'une copie périmée ne désigne pas tout de
     suite un autre fichier.

   `CLOSE` remet `FILE.SLOT` à −1 ; les copies gardent l'ancien `SLOT`, fermé.
2. **Lecture à deux niveaux.**
   - `LIRE_PHYSIQUE` est l'ancien `GET_RAW`, sans anticipation. Il arme `FIN_PHYSIQUE`.
   - Le flux logique (`SUIVANT_LOGIQUE`) retire les `CR`, donc `CR LF` compte pour un seul terminateur. Il fait
     précéder la fin physique des terminateurs qui manquent, de sorte que tout fichier se lit comme « … LF FF fin ».
   - `TERMINE_A (K)` et `CAR_A (K)` regardent jusqu'à 3 caractères en avance (file `LOOK`).
   - `GET_RAW` consomme un caractère et met à jour `PAGE`, `LINE` et `COL`. C'est le seul endroit qui le fait, y compris
     pour les scanners numériques, qui jusque-là ne tenaient pas les compteurs.
   - `REMETTRE` annule le dernier `GET_RAW` : il remet le caractère et restaure les compteurs.
3. **Prédicats et sauts selon le LRM 14.3.4.**
   - `END_OF_PAGE` est vrai devant « LF FF » ou devant la fin.
   - `END_OF_FILE` est vrai devant « LF FF fin » ou devant la fin.
   - `SKIP_LINE` saute aussi le terminateur de page qui suit.
   - `SET_COL` et `SET_LINE` en lecture lisent jusqu'à la position demandée, en sautant les lignes trop courtes et les
     fins de page. Ils lèvent `END_ERROR` sur la fin du fichier.
   - `GET_LINE` dans une chaîne nulle ne lit rien et ne lève pas d'exception.
   - `COL`, `LINE` et `PAGE` lèvent `STATUS_ERROR` sur un fichier fermé.
4. **Écriture.**
   - `NEW_LINE` écrit `LF` seul. Avec une longueur de page bornée, la fin de page est testée à chaque ligne de
     `SPACING`.
   - `NEW_PAGE` écrit `LF` si la ligne n'est pas terminée ou si la page est vide, puis `FF`.
   - `CLOSE` et `RESET` d'un `OUT_FILE` terminent la ligne (`TERMINER_FICHIER`). **Le terminateur de page qui précède
     immédiatement la fin n'est pas écrit** : la lecture le rétablit. Un texte finit donc par `LF`, comme sous Unix. Le
     relire donne le même résultat que si `FF` avait été écrit. Première version : `FF` écrit à la fin, mais fasmg
     refuse le caractère `FF` (« illegal instruction ») dans les `.FINC` et le `.X86_64LFAS`, que TLALOC écrit
     justement avec TEXT_IO.
   - `RESET` vers `OUT_FILE` vide le fichier (fermeture puis `creat` avec `O_TRUNC`) et remet les longueurs de ligne et
     de page à « non bornée ».
5. **Un fichier externe ouvert deux fois.** `FLUSH_TOUT` (avant `OPEN` et avant chaque remplissage d'un tampon
   d'entrée) écrit les sorties en attente. Ainsi, ce qu'un fichier vient d'écrire se relit par l'autre (ce3111b,
   ce3115a).

## Résultats

- Chapitre ce3 : 92 → 127 PASSED (+35), aucune perte.
- Campagne complète : T1m 838 → 873 PASSED, T2 841 → 876 PASSED, aucune perte sur l'une ou l'autre.
- Les 73 témoins passent, sur T1 et sur T2 (`term1` compris).
- Point fixe T2 = T3 : 8 849 616 octets (8 800 120 au lot 37 ; table d'état et lecture logique).
- fasmg assemble un programme TEXT_IO (`HELLO38`), et les `.FINC` écrits par T2 ne contiennent plus de `FF`.

Défaut constaté hors de ce lot, déjà présent avec le runtime du lot 37 : fasmg sur TLALOC entier échoue sur
`STANDARD.GRMR_TBL.GRMR_TBL_IO._FILE_TYPE.size` (instance de `SEQUENTIAL_IO`), à reprendre avec les génériques.


Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `text_io.adb`

### Déclarations du corps, après `BUFS` : table d'état `ETATS`

**Ancre**

```ada
  BUFS			: array( 0 .. MAX_BUF_ID ) of IO_BUFFER;


```

**Bloc à insérer après l'ancre**

```ada
			-- Etat des fichiers ouverts (hors LRM), indexe par FILE.SLOT.
			-- LRM 14.2.1 : CURRENT_OUTPUT et les autres copies d'un
			-- FILE_TYPE designent le meme fichier ; elles partagent donc
			-- l'etat (compteurs, anticipation, mode, ouverture).
			-- SLOT -1 : fichier jamais ouvert, toujours ferme, jamais ecrit.
			-- SLOT  0 : entree standard ; SLOT 1 : sortie standard (console).
			-- SLOT  2 .. MAX_ETAT : fichiers, alloues en tourniquet pour
			-- qu'une copie perimee ne designe pas aussitot un autre fichier.

  MAX_ETAT		:constant		:= 31;
  PREMIER_SLOT		:constant		:= 2;
  MAX_LOOK		:constant		:= 4;						-- 3 caracteres d'anticipation + 1 remis

  type ETAT_FICHIER		is record
			  ID		: INTEGER;						-- descripteur Linux, -1 : console
			  NAME		: FILE_NAME_BUFFER;
			  NAME_LEN		: NATURAL;
			  IS_OPENED		: BOOLEAN;
			  MODE		: FILE_MODE;
			  PAGE_LENGTH	: COUNT;						-- LRM 14.3.3 : 0 = non borne
			  LINE_LENGTH	: COUNT;
			  PAGE,
			  LINE,
			  COL		: POSITIVE_COUNT;
			  PREC_PAGE,								-- compteurs avant le dernier caractere
			  PREC_LINE,								-- consomme, pour REMETTRE
			  PREC_COL		: POSITIVE_COUNT;
			  IS_DEFAULT_IO	: BOOLEAN;
			  LOOK		: STRING( 1 .. MAX_LOOK );				-- caracteres logiques a venir, deja lus
			  NB_LOOK		: NATURAL;
			  DERNIER		: CHARACTER;						-- dernier caractere logique produit
			  FIN_PHYSIQUE	: BOOLEAN;						-- fin physique du fichier atteinte
			  AT_END_OF_FILE	: BOOLEAN;						-- GET_RAW a rencontre la fin logique
			  IS_TEMP		: BOOLEAN;						-- LRM 14.2.1 : CREATE sans nom
			end record;

  ETATS			: array( INTEGER range -1 .. MAX_ETAT ) of ETAT_FICHIER;		-- INTEGER : -1 seul serait ambigu (COUNT...)
  PROCHAIN_SLOT		: INTEGER		:= PREMIER_SLOT;


```

### Après `end FLUSH_OUT;` — nouveau : FLUSH_TOUT

**Ancre**

```ada
	---------


```

**Bloc à insérer après l'ancre**

```ada
			----------
  procedure		FLUSH_TOUT							-- toutes les sorties en attente partent :
  is			----------							-- un fichier externe ouvert deux fois
  begin												-- (ecriture et lecture) se relit a jour
    for  ID in 0 .. MAX_BUF_ID  loop
      FLUSH_OUT( ID );
    end loop;

  end	FLUSH_TOUT;
	----------


```

### Après `end RESET_BUFFER;` — nouveaux : INSTALLER, PAGE_TERMINEE ; déclaration de TERMINER_FICHIER

**Ancre**

```ada
	------------


```

**Bloc à insérer après l'ancre**

```ada
			---------
  procedure		INSTALLER		( FILE :in out FILE_TYPE;				-- prend un SLOT libre et y installe
					  ID   :in INTEGER;					-- l'etat initial d'un fichier ouvert
					  NAME :in STRING;
					  MODE :in FILE_MODE
					)
  is			---------

    S		: INTEGER	:= PROCHAIN_SLOT;

  begin
    loop												-- tourniquet sur PREMIER_SLOT .. MAX_ETAT
      exit when  not ETATS( S ).IS_OPENED;
      S := S + 1;
      if  S > MAX_ETAT  then S := PREMIER_SLOT; end if;
      if  S = PROCHAIN_SLOT  then raise USE_ERROR; end if;						-- table pleine
    end loop;
    PROCHAIN_SLOT := S + 1;
    if  PROCHAIN_SLOT > MAX_ETAT  then PROCHAIN_SLOT := PREMIER_SLOT; end if;

    FILE.SLOT := S;
    ETATS( S ).ID		:= ID;
    ETATS( S ).NAME( 1 .. NAME'LENGTH ) := NAME;
    ETATS( S ).NAME_LEN	:= NAME'LENGTH;
    ETATS( S ).IS_OPENED	:= TRUE;
    ETATS( S ).MODE		:= MODE;
    ETATS( S ).PAGE_LENGTH	:= STDOUT_PAGE_LENGTH;
    ETATS( S ).LINE_LENGTH	:= STDOUT_LINE_LENGTH;
    ETATS( S ).PAGE		:= 1;
    ETATS( S ).LINE		:= 1;
    ETATS( S ).COL		:= 1;
    ETATS( S ).PREC_PAGE	:= 1;
    ETATS( S ).PREC_LINE	:= 1;
    ETATS( S ).PREC_COL	:= 1;
    ETATS( S ).IS_DEFAULT_IO	:= FALSE;
    ETATS( S ).NB_LOOK	:= 0;
    ETATS( S ).DERNIER	:= ASCII.NUL;
    ETATS( S ).FIN_PHYSIQUE	:= FALSE;
    ETATS( S ).AT_END_OF_FILE	:= FALSE;
    ETATS( S ).IS_TEMP	:= FALSE;

  end	INSTALLER;
	---------


			-------------
  function		PAGE_TERMINEE	( FILE :in FILE_TYPE )		return BOOLEAN		-- sortie : la page courante est deja
  is			-------------						-- terminee (juste apres NEW_PAGE) ;
  begin												-- toute ecriture change LINE ou COL
    return  ETATS( FILE.SLOT ).PAGE > 1  and then  ETATS( FILE.SLOT ).LINE = 1
					and then  ETATS( FILE.SLOT ).COL = 1;

  end	PAGE_TERMINEE;
	-------------


  procedure		TERMINER_FICHIER	( FILE :in FILE_TYPE );				-- corps apres PUT_RAW


```

### CREATE

**Ancre**

```ada
    ERR_OR_ID := CREATE_SYSTEM_CALL( NAME );
    if  ERR_OR_ID >= 0  then
      RESET_BUFFER( ERR_OR_ID );
```

**Bloc à remplacer**

```ada
      ETATS( FILE.SLOT ).ID := ERR_OR_ID;
      ETATS( FILE.SLOT ).NAME( 1 .. NAME'LENGTH ) := NAME;
      ETATS( FILE.SLOT ).NAME_LEN := NAME'LENGTH;
      ETATS( FILE.SLOT ).IS_OPENED := TRUE;
      ETATS( FILE.SLOT ).MODE := MODE;
      ETATS( FILE.SLOT ).PAGE_LENGTH := STDOUT_PAGE_LENGTH;
      ETATS( FILE.SLOT ).LINE_LENGTH := STDOUT_LINE_LENGTH;
      ETATS( FILE.SLOT ).PAGE := 1;
      ETATS( FILE.SLOT ).LINE := 1;
      ETATS( FILE.SLOT ).COL  := 1;
      ETATS( FILE.SLOT ).IS_DEFAULT_IO	:= FALSE;
      ETATS( FILE.SLOT ).LOOK_AHEAD	:= ASCII.NUL;
      ETATS( FILE.SLOT ).HAS_LOOK_AHEAD	:= FALSE;
      ETATS( FILE.SLOT ).AT_END_OF_FILE	:= FALSE;
      ETATS( FILE.SLOT ).IS_TEMP		:= FALSE;
```

**Bloc à insérer à la place**

```ada
      INSTALLER( FILE, ERR_OR_ID, NAME, MODE );
```

### OPEN

**Ancre**

```ada

  begin
    if  ETATS( FILE.SLOT ).IS_OPENED  then raise STATUS_ERROR; end if;					-- LRM 14.2.1(4)
```

**Bloc à remplacer**

```ada
    ERR_OR_ID := OPEN_SYSTEM_CALL( NAME );
    if  ERR_OR_ID >= 0  then
      RESET_BUFFER( ERR_OR_ID );
      ETATS( FILE.SLOT ).ID := ERR_OR_ID;
      ETATS( FILE.SLOT ).NAME( 1 .. NAME'LENGTH ) := NAME;
      ETATS( FILE.SLOT ).NAME_LEN := NAME'LENGTH;
      ETATS( FILE.SLOT ).IS_OPENED := TRUE;
      ETATS( FILE.SLOT ).MODE := MODE;
      ETATS( FILE.SLOT ).PAGE_LENGTH := STDOUT_PAGE_LENGTH;
      ETATS( FILE.SLOT ).LINE_LENGTH := STDOUT_LINE_LENGTH;
      ETATS( FILE.SLOT ).PAGE := 1;
      ETATS( FILE.SLOT ).LINE := 1;
      ETATS( FILE.SLOT ).COL  := 1;
      ETATS( FILE.SLOT ).IS_DEFAULT_IO	:= FALSE;
      ETATS( FILE.SLOT ).LOOK_AHEAD	:= ASCII.NUL;
      ETATS( FILE.SLOT ).HAS_LOOK_AHEAD	:= FALSE;
      ETATS( FILE.SLOT ).AT_END_OF_FILE	:= FALSE;
```

**Bloc à insérer à la place**

```ada
    FLUSH_TOUT;
    ERR_OR_ID := OPEN_SYSTEM_CALL( NAME );
    if  ERR_OR_ID >= 0  then
      RESET_BUFFER( ERR_OR_ID );
      INSTALLER( FILE, ERR_OR_ID, NAME, MODE );
```

### CLOSE

**Ancre**

```ada

  begin
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
```

**Bloc à insérer après l'ancre**

```ada
    if  ETATS( FILE.SLOT ).MODE = OUT_FILE  then
      TERMINER_FICHIER( FILE );
    end if;
```

### CLOSE

**Ancre**

```ada
      ERR_CODE := DELETE_SYSTEM_CALL( ETATS( FILE.SLOT ).NAME( 1 .. ETATS( FILE.SLOT ).NAME_LEN ) );
      ETATS( FILE.SLOT ).IS_TEMP := FALSE;
    end if;
```

**Bloc à insérer après l'ancre**

```ada
    FILE.SLOT := -1;										-- les copies (CURRENT_OUTPUT...) gardent l'ancien SLOT, ferme
```

### DELETE

**Ancre**

```ada

  begin
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
```

**Bloc à remplacer**

```ada
    CLOSE( FILE );
    ERR_CODE := DELETE_SYSTEM_CALL( ETATS( FILE.SLOT ).NAME( 1 .. ETATS( FILE.SLOT ).NAME_LEN ) );
    RESET_BUFFER( ETATS( FILE.SLOT ).ID );								-- rien a ecrire : le fichier n'existe plus
    ETATS( FILE.SLOT ).IS_OPENED := FALSE;
```

**Bloc à insérer à la place**

```ada
    declare
      S	:constant INTEGER	:= FILE.SLOT;							-- CLOSE remet FILE.SLOT a -1 ; le nom
    begin											-- reste dans ETATS( S )
      CLOSE( FILE );
      ERR_CODE := DELETE_SYSTEM_CALL( ETATS( S ).NAME( 1 .. ETATS( S ).NAME_LEN ) );
    end;
```

### RESET — nouveau : CLOSE_SYSTEM_CALL, CREATE_SYSTEM_CALL

**Ancre**

```ada
    end	SEEK_SYSTEM_CALL;
	--------------

```

**Bloc à remplacer**

```ada
  begin
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    FLUSH_OUT( ETATS( FILE.SLOT ).ID );									-- ecrire a l'ancienne position avant de revenir au debut
    ERR_CODE := SEEK_SYSTEM_CALL( ETATS( FILE.SLOT ).ID );
    RESET_BUFFER( ETATS( FILE.SLOT ).ID );								-- la lecture anticipee ne vaut plus
    ETATS( FILE.SLOT ).MODE := MODE;
    ETATS( FILE.SLOT ).PAGE := 1;
    ETATS( FILE.SLOT ).LINE := 1;
    ETATS( FILE.SLOT ).COL  := 1;
    ETATS( FILE.SLOT ).AT_END_OF_FILE := FALSE;
    ETATS( FILE.SLOT ).HAS_LOOK_AHEAD := FALSE;
```

**Bloc à insérer à la place**

```ada
		-----------------
    function	CLOSE_SYSTEM_CALL	( FILE_ID :in INTEGER )	return INTEGER
    is		-----------------
    begin
      ASM_OP_2'( OPCODE => Ld, LVL => 2, OFS => -8 );
      ASM_OP_0'( OPCODE => SYS_FILE_CLOSE );
      ASM_OP_2'( OPCODE => SD, LVL => 2, OFS => -16 );

    end	CLOSE_SYSTEM_CALL;
	-----------------

		------------------
    function	CREATE_SYSTEM_CALL  ( NAME :in STRING ) return INTEGER			-- O_TRUNC : vide le fichier
    is		------------------
    begin
      ASM_OP_2'( OPCODE => LA, LVL => 2, OFS => -8 );
      ASM_OP_0'( OPCODE => SYS_FILE_CREATE );
      ASM_OP_2'( OPCODE => SD, LVL => 2, OFS => -16 );

    end	CREATE_SYSTEM_CALL;
	------------------

  begin
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  ETATS( FILE.SLOT ).MODE = OUT_FILE  then							-- comme CLOSE
      TERMINER_FICHIER( FILE );
    end if;
    FLUSH_OUT( ETATS( FILE.SLOT ).ID );									-- ecrire a l'ancienne position avant de revenir au debut
    if  MODE = OUT_FILE  then										-- LRM 14.2.1 : l'ecriture reprend au debut,
      ERR_CODE := CLOSE_SYSTEM_CALL( ETATS( FILE.SLOT ).ID );						-- l'ancien contenu ne doit pas survivre
      RESET_BUFFER( ETATS( FILE.SLOT ).ID );								-- au-dela : fermer puis recreer (O_TRUNC)
      ERR_CODE := CREATE_SYSTEM_CALL( ETATS( FILE.SLOT ).NAME( 1 .. ETATS( FILE.SLOT ).NAME_LEN ) );
      if  ERR_CODE < 0  then
        ETATS( FILE.SLOT ).IS_OPENED := FALSE;
        raise USE_ERROR;
      end if;
      ETATS( FILE.SLOT ).ID := ERR_CODE;
    else
      ERR_CODE := SEEK_SYSTEM_CALL( ETATS( FILE.SLOT ).ID );
    end if;
    RESET_BUFFER( ETATS( FILE.SLOT ).ID );								-- la lecture anticipee ne vaut plus
    ETATS( FILE.SLOT ).MODE := MODE;
    if  MODE = OUT_FILE  then										-- LRM 14.3.3 : longueurs non bornees
      ETATS( FILE.SLOT ).LINE_LENGTH := 0;
      ETATS( FILE.SLOT ).PAGE_LENGTH := 0;
    end if;
    ETATS( FILE.SLOT ).PAGE := 1;
    ETATS( FILE.SLOT ).LINE := 1;
    ETATS( FILE.SLOT ).COL  := 1;
    ETATS( FILE.SLOT ).NB_LOOK	:= 0;
    ETATS( FILE.SLOT ).DERNIER	:= ASCII.NUL;
    ETATS( FILE.SLOT ).FIN_PHYSIQUE	:= FALSE;
    ETATS( FILE.SLOT ).AT_END_OF_FILE	:= FALSE;
```

### Primitives brutes : commentaire d'en-tête ; GET_RAW devient LIRE_PHYSIQUE

**Ancre**

```ada

		-- Primitives brutes (hors LRM)
		--
```

**Bloc à remplacer**

```ada
		-- Niveau RAW : flux d'octets pur. Aucune mise en page (COL/LINE/
		-- PAGE), aucune exception TEXT_IO ; a EOF, GET_RAW arme
		-- AT_END_OF_FILE et rend NUL. Consommateurs legitimes : les
		-- scanners tokenisants (INTEGER_IO, FLOAT_IO, FIXED_IO,
		-- ENUMERATION_IO), les lecteurs de structure (SKIP_LINE,
		-- SKIP_PAGE, END_OF_LINE/PAGE/FILE, GET_LINE) et les emetteurs
		-- de terminateurs (NEW_LINE, NEW_PAGE, SET_COL/SET_LINE).
		-- L'interface publique conforme LRM (GET/PUT) est construite
		-- au-dessus et ne touche jamais le flux directement ; le niveau
		-- RAW, lui, n'appelle jamais le niveau public.


			-------
  procedure		GET_RAW		( FILE :in FILE_TYPE; ITEM :out CHARACTER )
  is			-------
```

**Bloc à insérer à la place**

```ada
		-- Deux niveaux d'entree. LIRE_PHYSIQUE lit les octets du fichier
		-- et arme FIN_PHYSIQUE a la fin. Au-dessus, le flux logique :
		-- CR retires (CR LF compte pour un seul terminateur de ligne) et
		-- fin physique precedee des terminateurs manquants, de sorte que
		-- tout fichier lu se termine par LF FF puis la fin (LRM 14.3).
		-- REGARDER via TERMINE_A / CAR_A anticipe jusqu'a 3 caracteres
		-- logiques sans les consommer ; GET_RAW consomme un caractere
		-- logique et tient PAGE / LINE / COL a jour (seul endroit) ;
		-- REMETTRE annule le dernier GET_RAW (scanners numeriques). A la
		-- fin logique, GET_RAW arme AT_END_OF_FILE et rend NUL.
		-- En sortie, PUT_RAW ecrit les octets ; les terminateurs sont LF
		-- (ligne) et FF (page), la fin physique termine le fichier.


			-------------
  procedure		LIRE_PHYSIQUE	( FILE :in FILE_TYPE; ITEM :out CHARACTER )
  is			-------------
```

### LIRE_PHYSIQUE

**Ancre**

```ada
	-----------------

  begin
```

**Bloc à remplacer**

```ada
    if  ETATS( FILE.SLOT ).HAS_LOOK_AHEAD  then
      ITEM := ETATS( FILE.SLOT ).LOOK_AHEAD;
      ETATS( FILE.SLOT ).HAS_LOOK_AHEAD := FALSE;

    elsif  ETATS( FILE.SLOT ).ID = -1  then										-- standard console input
      ASM_OP_2'( OPCODE => La, LVL => 1, OFS => -16 );							-- push @ITEM : charge l'adresse destination (out param GET level 1 offset -16)
      ASM_OP_0'( OPCODE => SYS_GET_CHAR );								-- get console char

    elsif  ETATS( FILE.SLOT ).ID > MAX_BUF_ID  then									-- descripteur hors table : ancien chemin
      BYTES_READ := READ_SYSTEM_CALL( ETATS( FILE.SLOT ).ID );								-- general file
      if  BYTES_READ = 0  then
        ETATS( FILE.SLOT ).AT_END_OF_FILE := TRUE;
        ITEM := ASCII.NUL;
      end if;

    else												-- fichier tamponne : blocs de BUF_SIZE
      if  BUFS( ETATS( FILE.SLOT ).ID ).IN_POS >= BUFS( ETATS( FILE.SLOT ).ID ).IN_LEN  then
        BYTES_READ := READ_RAW( ETATS( FILE.SLOT ).ID, BUFS( ETATS( FILE.SLOT ).ID ).DATA );
        if  BYTES_READ < 0  then BYTES_READ := 0; end if;						-- erreur assimilee a la fin de fichier
        BUFS( ETATS( FILE.SLOT ).ID ).IN_LEN := BYTES_READ;
        BUFS( ETATS( FILE.SLOT ).ID ).IN_POS := 0;
      end if;
      if  BUFS( ETATS( FILE.SLOT ).ID ).IN_LEN = 0  then
        ETATS( FILE.SLOT ).AT_END_OF_FILE := TRUE;
```

**Bloc à insérer à la place**

```ada
    if  ETATS( FILE.SLOT ).ID = -1  then										-- standard console input
      ASM_OP_2'( OPCODE => La, LVL => 1, OFS => -16 );							-- push @ITEM : charge l'adresse destination (out param GET level 1 offset -16)
      ASM_OP_0'( OPCODE => SYS_GET_CHAR );								-- get console char

    elsif  ETATS( FILE.SLOT ).ID > MAX_BUF_ID  then									-- descripteur hors table : ancien chemin
      BYTES_READ := READ_SYSTEM_CALL( ETATS( FILE.SLOT ).ID );								-- general file
      if  BYTES_READ <= 0  then
        ETATS( FILE.SLOT ).FIN_PHYSIQUE := TRUE;
        ITEM := ASCII.NUL;
      end if;

    else												-- fichier tamponne : blocs de BUF_SIZE
      if  BUFS( ETATS( FILE.SLOT ).ID ).IN_POS >= BUFS( ETATS( FILE.SLOT ).ID ).IN_LEN  then
        FLUSH_TOUT;
        BYTES_READ := READ_RAW( ETATS( FILE.SLOT ).ID, BUFS( ETATS( FILE.SLOT ).ID ).DATA );
        if  BYTES_READ < 0  then BYTES_READ := 0; end if;						-- erreur assimilee a la fin de fichier
        BUFS( ETATS( FILE.SLOT ).ID ).IN_LEN := BYTES_READ;
        BUFS( ETATS( FILE.SLOT ).ID ).IN_POS := 0;
      end if;
      if  BUFS( ETATS( FILE.SLOT ).ID ).IN_LEN = 0  then
        ETATS( FILE.SLOT ).FIN_PHYSIQUE := TRUE;
```

### Après LIRE_PHYSIQUE — nouveaux : SUIVANT_LOGIQUE, REMPLIR, TERMINE_A, CAR_A, GET_RAW (logique), REMETTRE

**Ancre**

```ada
      end if;
    end if;

```

**Bloc à remplacer**

```ada
  end	GET_RAW;
	-------


```

**Bloc à insérer à la place**

```ada
  end	LIRE_PHYSIQUE;
	-------------


			---------------
  procedure		SUIVANT_LOGIQUE	( FILE :in FILE_TYPE; FIN :out BOOLEAN )		-- ajoute a la file LOOK le caractere
  is			---------------						-- logique suivant ; FIN : il n'y en a plus

    S		:constant INTEGER	:= FILE.SLOT;
    CH		: CHARACTER;

  begin
    if  not ETATS( S ).FIN_PHYSIQUE  then
      loop
        LIRE_PHYSIQUE( FILE, CH );
        exit when  ETATS( S ).FIN_PHYSIQUE;
        if  CH /= ASCII.CR  then									-- CR LF : un seul terminateur de ligne
	ETATS( S ).NB_LOOK := ETATS( S ).NB_LOOK + 1;
	ETATS( S ).LOOK( ETATS( S ).NB_LOOK ) := CH;
	ETATS( S ).DERNIER := CH;
	FIN := FALSE;
	return;
        end if;
      end loop;
    end if;

    if  ETATS( S ).DERNIER = ASCII.FF  then								-- fichier bien termine : LF FF puis fin
      FIN := TRUE;
    else												-- terminateurs implicites avant la fin
      if  ETATS( S ).DERNIER = ASCII.LF  then CH := ASCII.FF;					-- physique (fichier ecrit par un autre
      else				  CH := ASCII.LF;					-- outil, ou fichier vide)
      end if;
      ETATS( S ).NB_LOOK := ETATS( S ).NB_LOOK + 1;
      ETATS( S ).LOOK( ETATS( S ).NB_LOOK ) := CH;
      ETATS( S ).DERNIER := CH;
      FIN := FALSE;
    end if;

  end	SUIVANT_LOGIQUE;
	---------------


			-------
  procedure		REMPLIR		( FILE :in FILE_TYPE; K :in POSITIVE )			-- au moins K caracteres dans LOOK,
  is			-------								-- sauf fin logique avant
    FIN		: BOOLEAN	:= FALSE;
  begin
    while  ETATS( FILE.SLOT ).NB_LOOK < K  loop
      SUIVANT_LOGIQUE( FILE, FIN );
      exit when  FIN;
    end loop;

  end	REMPLIR;
	-------


			---------
  function		TERMINE_A		( FILE :in FILE_TYPE; K :in POSITIVE )	return BOOLEAN	-- la fin logique vient avant le
  is			---------							-- K-ieme caractere a venir
  begin
    REMPLIR( FILE, K );
    return ETATS( FILE.SLOT ).NB_LOOK < K;

  end	TERMINE_A;
	---------


			-----
  function		CAR_A		( FILE :in FILE_TYPE; K :in POSITIVE )	return CHARACTER	-- K-ieme caractere a venir, NUL
  is			-----								-- apres la fin logique
  begin
    REMPLIR( FILE, K );
    if  ETATS( FILE.SLOT ).NB_LOOK < K  then return ASCII.NUL; end if;
    return ETATS( FILE.SLOT ).LOOK( K );

  end	CAR_A;
	-----


			-------
  procedure		GET_RAW		( FILE :in FILE_TYPE; ITEM :out CHARACTER )		-- consomme un caractere logique
  is			-------

    S		:constant INTEGER	:= FILE.SLOT;
    CH		: CHARACTER;

  begin
    REMPLIR( FILE, 1 );
    if  ETATS( S ).NB_LOOK = 0  then									-- fin logique
      ETATS( S ).AT_END_OF_FILE := TRUE;
      ITEM := ASCII.NUL;
      return;
    end if;
    CH := ETATS( S ).LOOK( 1 );
    for  I in 1 .. ETATS( S ).NB_LOOK - 1  loop
      ETATS( S ).LOOK( I ) := ETATS( S ).LOOK( I + 1 );
    end loop;
    ETATS( S ).NB_LOOK := ETATS( S ).NB_LOOK - 1;

    ETATS( S ).PREC_PAGE := ETATS( S ).PAGE;								-- pour REMETTRE
    ETATS( S ).PREC_LINE := ETATS( S ).LINE;
    ETATS( S ).PREC_COL  := ETATS( S ).COL;
    if  CH = ASCII.LF  then										-- LRM 14.3.4 et 14.3.6 : terminateur de
      ETATS( S ).LINE := ETATS( S ).LINE + 1;								-- ligne, puis de page
      ETATS( S ).COL  := 1;
    elsif  CH = ASCII.FF  then
      ETATS( S ).PAGE := ETATS( S ).PAGE + 1;
      ETATS( S ).LINE := 1;
      ETATS( S ).COL  := 1;
    else
      ETATS( S ).COL  := ETATS( S ).COL + 1;
    end if;
    ITEM := CH;

  end	GET_RAW;
	-------


			--------
  procedure		REMETTRE		( FILE :in FILE_TYPE; ITEM :in CHARACTER )		-- annule le dernier GET_RAW : ITEM
  is			--------								-- redevient le prochain caractere
    S		:constant INTEGER	:= FILE.SLOT;
  begin
    for  I in reverse 1 .. ETATS( S ).NB_LOOK  loop
      ETATS( S ).LOOK( I + 1 ) := ETATS( S ).LOOK( I );
    end loop;
    ETATS( S ).LOOK( 1 ) := ITEM;
    ETATS( S ).NB_LOOK := ETATS( S ).NB_LOOK + 1;
    ETATS( S ).PAGE := ETATS( S ).PREC_PAGE;
    ETATS( S ).LINE := ETATS( S ).PREC_LINE;
    ETATS( S ).COL  := ETATS( S ).PREC_COL;
    ETATS( S ).AT_END_OF_FILE := FALSE;

  end	REMETTRE;
	--------


```

### Après `end PUT_RAW;` (version chaîne) — nouveau : corps de TERMINER_FICHIER

**Ancre**

```ada
	-------


```

**Bloc à insérer après l'ancre**

```ada
			---------------
  procedure		TERMINER_FICHIER	( FILE :in FILE_TYPE )				-- CLOSE, RESET d'un OUT_FILE
  is			---------------
  begin
    -- LRM 14.3.1 : NEW_PAGE sauf si la page courante est deja
    -- terminee, puis terminateur de fichier. Representation : le
    -- terminateur de page qui precede immediatement la fin physique
    -- n'est pas ecrit, la lecture le retablit (SUIVANT_LOGIQUE) ; seul
    -- le terminateur de ligne l'est. Ainsi un texte se termine par LF,
    -- comme sous Unix, et fasmg (qui refuse FF) lit les .FINC.
    if  not PAGE_TERMINEE( FILE )
      and then  ( ETATS( FILE.SLOT ).COL > 1  or else  ETATS( FILE.SLOT ).LINE = 1 )  then
      PUT_RAW( FILE, ASCII.LF );
    end if;

  end	TERMINER_FICHIER;
	---------------


```

### NEW_LINE

**Ancre**

```ada
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  ETATS( FILE.SLOT ).MODE /= OUT_FILE  then raise MODE_ERROR; end if;

```

**Bloc à remplacer**

```ada
    PUT_RAW( FILE, ASCII.CR );
    ETATS( FILE.SLOT ).COL := 1;											-- LRM 14.3.4(3) col := 1
    for  N in 1 .. SPACING  loop
      PUT_RAW( FILE, ASCII.LF );
    end loop;
    ETATS( FILE.SLOT ).LINE := ETATS( FILE.SLOT ).LINE + SPACING;
    if  ETATS( FILE.SLOT ).PAGE_LENGTH /= 0  and then  ETATS( FILE.SLOT ).LINE > ETATS( FILE.SLOT ).PAGE_LENGTH  then
      PUT_RAW( FILE,ASCII.FF );
      ETATS( FILE.SLOT ).PAGE := ETATS( FILE.SLOT ).PAGE + 1;
      ETATS( FILE.SLOT ).LINE := 1;
    end if;
```

**Bloc à insérer à la place**

```ada
    for  N in 1 .. SPACING  loop									-- LRM 14.3.4 : SPACING fois
      PUT_RAW( FILE, ASCII.LF );									-- terminateur de ligne : LF seul
      ETATS( FILE.SLOT ).COL := 1;
      if  ETATS( FILE.SLOT ).PAGE_LENGTH /= 0
	and then  ETATS( FILE.SLOT ).LINE >= ETATS( FILE.SLOT ).PAGE_LENGTH  then		-- page bornee pleine : terminateur
        PUT_RAW( FILE, ASCII.FF );									-- de page
        ETATS( FILE.SLOT ).PAGE := ETATS( FILE.SLOT ).PAGE + 1;
        ETATS( FILE.SLOT ).LINE := 1;
      else
        ETATS( FILE.SLOT ).LINE := ETATS( FILE.SLOT ).LINE + 1;
      end if;
    end loop;
```

### SKIP_LINE

**Ancre**

```ada
  is			---------

    CH		: CHARACTER;
```

**Bloc à remplacer**

```ada
    LINES_SKIPPED	: COUNT		:= 0;

  begin
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  ETATS( FILE.SLOT ).MODE /= IN_FILE  then raise MODE_ERROR; end if;
    if  ETATS( FILE.SLOT ).AT_END_OF_FILE  then raise END_ERROR; end if;					-- LRM 14.3.4(9)

    loop
      exit when  ETATS( FILE.SLOT ).AT_END_OF_FILE;
      GET_RAW( FILE, CH );
      exit when  ETATS( FILE.SLOT ).AT_END_OF_FILE;
      if  CH = ASCII.FF  then								-- terminateur de page rencontre
        ETATS( FILE.SLOT ).PAGE := ETATS( FILE.SLOT ).PAGE + 1;
        ETATS( FILE.SLOT ).LINE := 1;
        ETATS( FILE.SLOT ).COL  := 1;
      end if;
      if  CH = ASCII.LF  then
        LINES_SKIPPED := LINES_SKIPPED + 1;
        ETATS( FILE.SLOT ).LINE := ETATS( FILE.SLOT ).LINE + 1;
        ETATS( FILE.SLOT ).COL := 1;
        exit when  LINES_SKIPPED >= SPACING;
```

**Bloc à insérer à la place**

```ada

  begin
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  ETATS( FILE.SLOT ).MODE /= IN_FILE  then raise MODE_ERROR; end if;

    for  N in 1 .. SPACING  loop									-- LRM 14.3.4 : SPACING fois
      loop											-- jusqu'au terminateur de ligne compris
        if  TERMINE_A( FILE, 1 )  then raise END_ERROR; end if;					-- LRM 14.3.4 : terminateur de fichier
        GET_RAW( FILE, CH );
        exit when  CH = ASCII.LF  or else  CH = ASCII.FF;
      end loop;
      if  CH = ASCII.LF  and then  CAR_A( FILE, 1 ) = ASCII.FF  then				-- suivi d'un terminateur de page :
        GET_RAW( FILE, CH );									-- saute aussi (PAGE + 1, LINE := 1)
```

### END_OF_LINE

**Ancre**

```ada
			-----------
  function		END_OF_LINE	( FILE :in FILE_TYPE)		return BOOLEAN
  is			-----------
```

**Bloc à remplacer**

```ada

    CH	: CHARACTER;

  begin
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  ETATS( FILE.SLOT ).MODE /= IN_FILE  then raise MODE_ERROR; end if;
    if  ETATS( FILE.SLOT ).AT_END_OF_FILE  then return TRUE; end if;
    if  ETATS( FILE.SLOT ).HAS_LOOK_AHEAD  then
      return ETATS( FILE.SLOT ).LOOK_AHEAD = ASCII.LF  or else  ETATS( FILE.SLOT ).LOOK_AHEAD = ASCII.CR
					or else  ETATS( FILE.SLOT ).LOOK_AHEAD = ASCII.FF;
    end if;
    -- Tenter de lire un caractere
    GET_RAW( FILE, CH );
    if  ETATS( FILE.SLOT ).AT_END_OF_FILE  then
      return TRUE;
    else
      ETATS( FILE.SLOT ).LOOK_AHEAD := CH;
      ETATS( FILE.SLOT ).HAS_LOOK_AHEAD := TRUE;
      return CH = ASCII.LF  or else  CH = ASCII.CR  or else  CH = ASCII.FF;
    end if;
```

**Bloc à insérer à la place**

```ada
  begin
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  ETATS( FILE.SLOT ).MODE /= IN_FILE  then raise MODE_ERROR; end if;
    return  TERMINE_A( FILE, 1 )									-- LRM 14.3.4 : terminateur de ligne
	or else  CAR_A( FILE, 1 ) = ASCII.LF								-- ou de fichier au prochain caractere
	or else  CAR_A( FILE, 1 ) = ASCII.FF;
```

### NEW_PAGE

**Ancre**

```ada
  begin
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  ETATS( FILE.SLOT ).MODE /= OUT_FILE  then raise MODE_ERROR; end if;
```

**Bloc à remplacer**

```ada
    if  ETATS( FILE.SLOT ).COL /= 1  then
      NEW_LINE( FILE );
    end if;
    PUT_RAW( FILE, ASCII.FF );
    ETATS( FILE.SLOT ).PAGE := ETATS( FILE.SLOT ).PAGE + 1;
    ETATS( FILE.SLOT ).LINE := 1;
```

**Bloc à insérer à la place**

```ada

    if  ETATS( FILE.SLOT ).COL > 1  or else  ETATS( FILE.SLOT ).LINE = 1  then			-- LRM 14.3.4 : ligne non terminee
      PUT_RAW( FILE, ASCII.LF );									-- ou page vide : terminateur de ligne
    end if;
    PUT_RAW( FILE, ASCII.FF );										-- puis terminateur de page
    ETATS( FILE.SLOT ).PAGE := ETATS( FILE.SLOT ).PAGE + 1;
    ETATS( FILE.SLOT ).LINE := 1;
    ETATS( FILE.SLOT ).COL  := 1;
```

### SKIP_PAGE

**Ancre**

```ada
  begin
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  ETATS( FILE.SLOT ).MODE /= IN_FILE  then raise MODE_ERROR; end if;
```

**Bloc à remplacer**

```ada
    if  ETATS( FILE.SLOT ).AT_END_OF_FILE  then raise END_ERROR; end if;					-- LRM 14.3.4(21)
    loop
      exit when  ETATS( FILE.SLOT ).AT_END_OF_FILE;
      GET_RAW( FILE, CH );
      exit when  ETATS( FILE.SLOT ).AT_END_OF_FILE;
      if  CH = ASCII.LF  then
        ETATS( FILE.SLOT ).LINE := ETATS( FILE.SLOT ).LINE + 1;
        ETATS( FILE.SLOT ).COL := 1;
      end if;
      exit when  CH = ASCII.FF;
    end loop;
    ETATS( FILE.SLOT ).PAGE := ETATS( FILE.SLOT ).PAGE + 1;
    ETATS( FILE.SLOT ).LINE := 1;
    ETATS( FILE.SLOT ).COL := 1;
```

**Bloc à insérer à la place**

```ada
    loop												-- LRM 14.3.4 : jusqu'au terminateur
      if  TERMINE_A( FILE, 1 )  then raise END_ERROR; end if;						-- de page compris ; END_ERROR sur le
      GET_RAW( FILE, CH );										-- terminateur de fichier
      exit when  CH = ASCII.FF;
    end loop;
```

### END_OF_PAGE

**Ancre**

```ada
			-----------
  function		END_OF_PAGE	( FILE :in FILE_TYPE )		return BOOLEAN
  is			-----------
```

**Bloc à remplacer**

```ada

    CH	: CHARACTER;

  begin
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  ETATS( FILE.SLOT ).MODE /= IN_FILE  then raise MODE_ERROR; end if;
    if  ETATS( FILE.SLOT ).AT_END_OF_FILE  then return TRUE; end if;
    if  ETATS( FILE.SLOT ).HAS_LOOK_AHEAD  then
      return ETATS( FILE.SLOT ).LOOK_AHEAD = ASCII.FF;
    end if;
    -- Tenter de lire un caractere
    GET_RAW( FILE, CH );
    if  ETATS( FILE.SLOT ).AT_END_OF_FILE  then
      return TRUE;
    else
      ETATS( FILE.SLOT ).LOOK_AHEAD := CH;
      ETATS( FILE.SLOT ).HAS_LOOK_AHEAD := TRUE;
      return CH = ASCII.FF;
    end if;
```

**Bloc à insérer à la place**

```ada
  begin
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  ETATS( FILE.SLOT ).MODE /= IN_FILE  then raise MODE_ERROR; end if;
    if  TERMINE_A( FILE, 1 )  or else  CAR_A( FILE, 1 ) = ASCII.FF  then return TRUE; end if;		-- LRM 14.3.4 : terminateur de ligne
    return  CAR_A( FILE, 1 ) = ASCII.LF									-- suivi d'un terminateur de page, ou
	and then  ( TERMINE_A( FILE, 2 )  or else  CAR_A( FILE, 2 ) = ASCII.FF );			-- terminateur de fichier
```

### END_OF_FILE

**Ancre**

```ada
			-----------
  function		END_OF_FILE	( FILE :in FILE_TYPE )		return BOOLEAN
  is			-----------
```

**Bloc à remplacer**

```ada

    CH	: CHARACTER;

  begin
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  ETATS( FILE.SLOT ).MODE /= IN_FILE  then raise MODE_ERROR; end if;
    if  ETATS( FILE.SLOT ).AT_END_OF_FILE  then return TRUE; end if;
    if  ETATS( FILE.SLOT ).HAS_LOOK_AHEAD  then return FALSE; end if;
    -- Tenter de lire un caractere
    GET_RAW( FILE, CH );
    if  ETATS( FILE.SLOT ).AT_END_OF_FILE  then
      return TRUE;
    else
      ETATS( FILE.SLOT ).LOOK_AHEAD := CH;
      ETATS( FILE.SLOT ).HAS_LOOK_AHEAD := TRUE;
      return FALSE;
    end if;
```

**Bloc à insérer à la place**

```ada
  begin
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  ETATS( FILE.SLOT ).MODE /= IN_FILE  then raise MODE_ERROR; end if;
    if  TERMINE_A( FILE, 1 )  then return TRUE; end if;							-- LRM 14.3.4 : terminateur de ligne,
    if  CAR_A( FILE, 1 ) = ASCII.FF  then return TERMINE_A( FILE, 2 ); end if;			-- de page, puis de fichier ; ou
    return  CAR_A( FILE, 1 ) = ASCII.LF								-- terminateur de fichier
	and then  ( TERMINE_A( FILE, 2 )
		  or else  ( CAR_A( FILE, 2 ) = ASCII.FF  and then  TERMINE_A( FILE, 3 ) ) );
```

### SET_COL

**Ancre**

```ada
			-------
  procedure		SET_COL		( FILE :in FILE_TYPE; TO :in POSITIVE_COUNT )
  is			-------
```

**Bloc à insérer après l'ancre**

```ada

    CH		: CHARACTER;

```

### SET_COL

**Ancre**

```ada
        PUT_RAW( FILE, ' ' );
        ETATS( FILE.SLOT ).COL := ETATS( FILE.SLOT ).COL + 1;
      end loop;
```

**Bloc à remplacer**

```ada
    else
      -- Entree, LRM 14.3.4(32-33) : DIFFERE (restriction consignee).
      -- Le positionnement par lecture (saut de caracteres et de
      -- terminateurs jusqu'a la colonne TO, END_ERROR au terminateur
      -- de fichier) n'est pas implante ; on conserve l'affectation
      -- directe historique du compteur.
      ETATS( FILE.SLOT ).COL := TO;
```

**Bloc à insérer à la place**

```ada
    elsif  ETATS( FILE.SLOT ).COL /= TO  then
      -- Entree, LRM 14.3.4(32-33) : lit et jette caracteres et
      -- terminateurs jusqu'a ce que le prochain caractere soit a la
      -- colonne TO (les lignes trop courtes sont sautees) ; END_ERROR
      -- sur le terminateur de fichier.
      loop
        exit when  ETATS( FILE.SLOT ).COL = TO
	and then  not TERMINE_A( FILE, 1 )
	and then  CAR_A( FILE, 1 ) /= ASCII.LF
	and then  CAR_A( FILE, 1 ) /= ASCII.FF;
        if  TERMINE_A( FILE, 1 )  then raise END_ERROR; end if;
        GET_RAW( FILE, CH );
      end loop;
```

### SET_LINE

**Ancre**

```ada
			--------
  procedure		SET_LINE		( FILE :in FILE_TYPE; TO :in POSITIVE_COUNT )
  is			--------
```

**Bloc à insérer après l'ancre**

```ada

    CH		: CHARACTER;

```

### SET_LINE

**Ancre**

```ada
      while  ETATS( FILE.SLOT ).LINE < TO  loop
        NEW_LINE( FILE );
      end loop;
```

**Bloc à remplacer**

```ada
    else
      -- Entree, LRM 14.3.4(39-40) : DIFFERE (restriction consignee),
      -- meme regime que SET_COL en entree.
      ETATS( FILE.SLOT ).LINE := TO;
```

**Bloc à insérer à la place**

```ada
    elsif  ETATS( FILE.SLOT ).LINE /= TO  then
      -- Entree, LRM 14.3.4(39-40) : lit et jette caracteres et
      -- terminateurs jusqu'a la ligne TO ; END_ERROR sur le
      -- terminateur de fichier.
      loop											-- une ligne TO qui n'est qu'un LF suivi
        exit when  ETATS( FILE.SLOT ).LINE = TO						-- de FF n'existe pas : on continue
	and then  not TERMINE_A( FILE, 1 )
	and then  CAR_A( FILE, 1 ) /= ASCII.FF;
        if  TERMINE_A( FILE, 1 )  then raise END_ERROR; end if;
        GET_RAW( FILE, CH );
      end loop;
```

### COL

**Ancre**

```ada
  function		COL		( FILE :in FILE_TYPE )		return POSITIVE_COUNT
  is			---
  begin
```

**Bloc à insérer après l'ancre**

```ada
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
```

### LINE

**Ancre**

```ada
  function		LINE		( FILE :in FILE_TYPE )		return POSITIVE_COUNT
  is			----
  begin
```

**Bloc à insérer après l'ancre**

```ada
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
```

### PAGE

**Ancre**

```ada
  function		PAGE		( FILE :in FILE_TYPE )		return POSITIVE_COUNT
  is			----
  begin
```

**Bloc à insérer après l'ancre**

```ada
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
```

### GET

**Ancre**

```ada
    -- tenant LINE/COL/PAGE a jour ; leve END_ERROR sur le terminateur
    -- de fichier. La lecture physique est deleguee a GET_RAW.
    loop
```

**Bloc à remplacer**

```ada
      if  ETATS( FILE.SLOT ).AT_END_OF_FILE  then raise END_ERROR; end if;
      GET_RAW( FILE, CH );
      if  ETATS( FILE.SLOT ).AT_END_OF_FILE  then raise END_ERROR; end if;

      if  CH = ASCII.LF  then
        ETATS( FILE.SLOT ).LINE := ETATS( FILE.SLOT ).LINE + 1;
        ETATS( FILE.SLOT ).COL  := 1;
      elsif  CH = ASCII.FF  then
        ETATS( FILE.SLOT ).PAGE := ETATS( FILE.SLOT ).PAGE + 1;
        ETATS( FILE.SLOT ).LINE := 1;
        ETATS( FILE.SLOT ).COL  := 1;
      elsif  CH /= ASCII.CR  then							-- CR : moitie muette du terminateur CR LF
        ITEM := CH;
        ETATS( FILE.SLOT ).COL := ETATS( FILE.SLOT ).COL + 1;
        return;
      end if;
    end loop;
```

**Bloc à insérer à la place**

```ada
      if  TERMINE_A( FILE, 1 )  then raise END_ERROR; end if;
      GET_RAW( FILE, CH );									-- compteurs tenus par GET_RAW
      exit when  CH /= ASCII.LF  and then  CH /= ASCII.FF;
    end loop;
    ITEM := CH;
```

### GET_LINE

**Ancre**

```ada

    CH	: CHARACTER;
    POS	: NATURAL		:= ITEM'FIRST;
```

**Bloc à insérer après l'ancre**

```ada
    DERNIER	: INTEGER;										-- LAST est en mode out : non relu
```

### GET_LINE

**Ancre**

```ada
      ASM_OP_2'( OPCODE => La, LVL => 1, OFS => -16 );							-- push @ITEM descripteur (adresse du parametre out ITEM = descripteur string)
      ASM_OP_0'( OPCODE => SYS_GET_STR );								-- lit une ligne stdin avec echo, stocke longueur dans LAST
    else
```

**Bloc à remplacer**

```ada
      if  ETATS( FILE.SLOT ).AT_END_OF_FILE  then raise END_ERROR; end if;						-- LRM 14.3.6(12)
      LAST := ITEM'FIRST - 1;
      loop
        exit when  POS > ITEM'LAST;
        exit when  ETATS( FILE.SLOT ).AT_END_OF_FILE;
        GET_RAW( FILE, CH );
        exit when  ETATS( FILE.SLOT ).AT_END_OF_FILE;									-- fin de fichier = fin de ligne implicite
        if  CH = ASCII.LF  then									-- terminateur de ligne consomme
	ETATS( FILE.SLOT ).LINE := ETATS( FILE.SLOT ).LINE + 1;
	ETATS( FILE.SLOT ).COL  := 1;
	exit;
        end if;
        if  CH = ASCII.FF  then									-- terminateur de page consomme
	ETATS( FILE.SLOT ).PAGE := ETATS( FILE.SLOT ).PAGE + 1;
	ETATS( FILE.SLOT ).LINE := 1;
	ETATS( FILE.SLOT ).COL  := 1;
	exit;
        end if;
        if  CH /= ASCII.CR  then
	ITEM( POS ) := CH;
	LAST := POS;
	POS := POS + 1;
	ETATS( FILE.SLOT ).COL := ETATS( FILE.SLOT ).COL + 1;
        end if;
      end loop;
```

**Bloc à insérer à la place**

```ada
      DERNIER := ITEM'FIRST - 1;									-- chaine nulle : rien lu, pas d'END_ERROR
      loop
        exit when  POS > ITEM'LAST;									-- chaine pleine : terminateur non lu
        if  TERMINE_A( FILE, 1 )  then raise END_ERROR; end if;
        if  CAR_A( FILE, 1 ) = ASCII.LF  then								-- fin de ligne : SKIP_LINE( 1 )
	SKIP_LINE( FILE, 1 );
	exit;
        end if;
        if  CAR_A( FILE, 1 ) = ASCII.FF  then								-- terminateur de page isole
	GET_RAW( FILE, CH );
	exit;
        end if;
        GET_RAW( FILE, CH );
        ITEM( POS ) := CH;
        DERNIER := POS;
        POS := POS + 1;
      end loop;
      LAST := DERNIER;
```

### INTEGER_IO.GET : remise du caractère suivant

**Ancre**

```ada

        else
	if  WIDTH = 0  then
```

**Bloc à remplacer**

```ada
	  ETATS( FILE.SLOT ).LOOK_AHEAD	  := CH;
	  ETATS( FILE.SLOT ).HAS_LOOK_AHEAD := TRUE;
```

**Bloc à insérer à la place**

```ada
	  REMETTRE( FILE, CH );
```

### FLOAT_IO.GET : remise du caractère suivant (1)

**Ancre**

```ada
	end loop;
	if  WIDTH = 0  and then  not ETATS( FILE.SLOT ).AT_END_OF_FILE
		     and then  ( CH < '0'  or else  CH > '9' )  then
```

**Bloc à remplacer**

```ada
	  ETATS( FILE.SLOT ).LOOK_AHEAD	  := CH;
	  ETATS( FILE.SLOT ).HAS_LOOK_AHEAD := TRUE;
```

**Bloc à insérer à la place**

```ada
	  REMETTRE( FILE, CH );
```

### FLOAT_IO.GET : remise du caractère suivant (2)

**Ancre**

```ada

        else
	if  WIDTH = 0  then
```

**Bloc à remplacer**

```ada
	  ETATS( FILE.SLOT ).LOOK_AHEAD	  := CH;
	  ETATS( FILE.SLOT ).HAS_LOOK_AHEAD := TRUE;
```

**Bloc à insérer à la place**

```ada
	  REMETTRE( FILE, CH );
```

### FIXED_IO.GET : remise du caractère suivant (1)

**Ancre**

```ada
	end loop;
	if  WIDTH = 0  and then  not ETATS( FILE.SLOT ).AT_END_OF_FILE
		     and then  ( CH < '0'  or else  CH > '9' )  then
```

**Bloc à remplacer**

```ada
	  ETATS( FILE.SLOT ).LOOK_AHEAD	  := CH;
	  ETATS( FILE.SLOT ).HAS_LOOK_AHEAD := TRUE;
```

**Bloc à insérer à la place**

```ada
	  REMETTRE( FILE, CH );
```

### FIXED_IO.GET : remise du caractère suivant (2)

**Ancre**

```ada

        else
	if  WIDTH = 0  then
```

**Bloc à remplacer**

```ada
	  ETATS( FILE.SLOT ).LOOK_AHEAD	  := CH;
	  ETATS( FILE.SLOT ).HAS_LOOK_AHEAD := TRUE;
```

**Bloc à insérer à la place**

```ada
	  REMETTRE( FILE, CH );
```

### ENUMERATION_IO.GET, UNGET_CHAR

**Ancre**

```ada
      procedure	UNGET_CHAR	( CH :in CHARACTER )
      is		----------
      begin
```

**Bloc à remplacer**

```ada
        ETATS( FILE.SLOT ).LOOK_AHEAD     := CH;
        ETATS( FILE.SLOT ).HAS_LOOK_AHEAD := TRUE;
```

**Bloc à insérer à la place**

```ada
        REMETTRE( FILE, CH );
```

### Initialisation du paquetage : table ETATS, STD_INPUT / STD_OUTPUT

**Ancre**

```ada
  -- Initialisation EXPLICITE et complete des fichiers standard : la
  -- VARzone n'etant pas zeroee, aucun champ ne doit dependre des
  -- defauts de composants du record (dette consignee, ETAT_PILIERS).
```

**Bloc à remplacer**

```ada
  STD_INPUT.ID		:= -1;								-- -1 = console
  STD_INPUT.NAME_LEN	:= 0;
  STD_INPUT.MODE		:= IN_FILE;
  STD_INPUT.PAGE_LENGTH	:= 0;								-- LRM 14.3.3 : non borne
  STD_INPUT.LINE_LENGTH	:= 0;
  STD_INPUT.PAGE := 1;
  STD_INPUT.LINE := 1;
  STD_INPUT.COL  := 1;
  STD_INPUT.IS_OPENED	:= TRUE;
  STD_INPUT.IS_DEFAULT_IO	:= TRUE;
  STD_INPUT.LOOK_AHEAD	:= ASCII.NUL;
  STD_INPUT.HAS_LOOK_AHEAD	:= FALSE;
  STD_INPUT.AT_END_OF_FILE	:= FALSE;

  STD_OUTPUT.ID		:= -1;
  STD_OUTPUT.NAME_LEN	:= 0;
  STD_OUTPUT.MODE		:= OUT_FILE;
  STD_OUTPUT.PAGE_LENGTH	:= 0;
  STD_OUTPUT.LINE_LENGTH	:= 0;
  STD_OUTPUT.PAGE := 1;
  STD_OUTPUT.LINE := 1;
  STD_OUTPUT.COL  := 1;
  STD_OUTPUT.IS_OPENED	:= TRUE;
  STD_OUTPUT.IS_DEFAULT_IO	:= TRUE;
  STD_OUTPUT.LOOK_AHEAD	:= ASCII.NUL;
  STD_OUTPUT.HAS_LOOK_AHEAD	:= FALSE;
  STD_OUTPUT.AT_END_OF_FILE	:= FALSE;

  DEFAULT_INPUT		:= STD_INPUT;
  DEFAULT_OUTPUT		:= STD_OUTPUT;
```

**Bloc à insérer à la place**

```ada
  for  S in ETATS'RANGE  loop										-- tous fermes ; SLOT -1 le reste
    ETATS( S ).ID		:= -1;
    ETATS( S ).NAME_LEN	:= 0;
    ETATS( S ).IS_OPENED	:= FALSE;
    ETATS( S ).MODE		:= IN_FILE;
    ETATS( S ).PAGE_LENGTH	:= 0;								-- LRM 14.3.3 : non borne
    ETATS( S ).LINE_LENGTH	:= 0;
    ETATS( S ).PAGE		:= 1;
    ETATS( S ).LINE		:= 1;
    ETATS( S ).COL		:= 1;
    ETATS( S ).PREC_PAGE	:= 1;
    ETATS( S ).PREC_LINE	:= 1;
    ETATS( S ).PREC_COL	:= 1;
    ETATS( S ).IS_DEFAULT_IO	:= FALSE;
    ETATS( S ).NB_LOOK	:= 0;
    ETATS( S ).DERNIER	:= ASCII.NUL;
    ETATS( S ).FIN_PHYSIQUE	:= FALSE;
    ETATS( S ).AT_END_OF_FILE	:= FALSE;
    ETATS( S ).IS_TEMP	:= FALSE;
  end loop;
  PROCHAIN_SLOT := PREMIER_SLOT;

  ETATS( 0 ).IS_OPENED	:= TRUE;								-- entree standard : console
  ETATS( 0 ).IS_DEFAULT_IO	:= TRUE;
  ETATS( 1 ).IS_OPENED	:= TRUE;								-- sortie standard : console
  ETATS( 1 ).MODE		:= OUT_FILE;
  ETATS( 1 ).IS_DEFAULT_IO	:= TRUE;
  STD_INPUT.SLOT		:= 0;
  STD_OUTPUT.SLOT		:= 1;

  DEFAULT_INPUT		:= STD_INPUT;
  DEFAULT_OUTPUT		:= STD_OUTPUT;
```


## `text_io.ads`

### Partie privée : FILE_TYPE

**Ancre**

```ada

  subtype FILE_NAME_BUFFER	is STRING( 1 .. 256 );

```

**Bloc à remplacer**

```ada
  type FILE_TYPE		is record
			  ID		: INTEGER		:= -1;
			  NAME		: FILE_NAME_BUFFER;
			  NAME_LEN	: NATURAL;
			  IS_OPENED	: BOOLEAN		:= FALSE;
			  MODE		: FILE_MODE;
			  PAGE_LENGTH	: COUNT		:= UNBOUNDED;	-- LRM 14.3.3 : 0 = non borne
			  LINE_LENGTH	: COUNT		:= UNBOUNDED;
			  PAGE,
			  LINE,
			  COL		: POSITIVE_COUNT	:= 1;
			  IS_DEFAULT_IO	: BOOLEAN		:= FALSE;
			  LOOK_AHEAD	: CHARACTER	:= ASCII.NUL;
			  HAS_LOOK_AHEAD	: BOOLEAN		:= FALSE;
			  AT_END_OF_FILE	: BOOLEAN		:= FALSE;
			  IS_TEMP	: BOOLEAN		:= FALSE;	-- LRM 14.2.1 : CREATE sans nom, fichier temporaire
			end record;
```

**Bloc à insérer à la place**

```ada
  type FILE_TYPE		is record						-- LRM 14.2.1 : toutes les copies d'un FILE_TYPE
			  SLOT		: INTEGER		:= -1;	-- (CURRENT_OUTPUT...) designent le meme fichier ;
			end record;						-- l'etat est dans la table ETATS du corps
```

