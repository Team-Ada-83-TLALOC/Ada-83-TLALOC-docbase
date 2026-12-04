# Lot 39 — TEXT_IO : GET et PUT numériques et énumérés (LRM 14.3.5 à 14.3.9)

Un seul fichier change : `bin/text_io.adb`. Le patch `lot39.patch` s'applique sur l'état du lot 38 (`patch -p1`).
**Régénérer `bin/ADA__LIB`** ensuite. Le compilateur ne change pas. Note de conception validée :
`claude/conception_text_io_numeriques.md`. Nouveau témoin : `numio1`. Témoin modifié : `arrfi1` (voir « Ce qui change »,
point 4).

## Ce qui change

1. **Un analyseur commun, hors des génériques** (après `REMETTRE`).
   - `AVANCER` est un automate. Pour un genre de lexème (`LEX_ENTIER`, `LEX_REEL`, `LEX_ENUM`), il accepte ou
     refuse le caractère suivant.
   - L'automate impose les règles des littéraux (LRM 2.4 et 2.5) :
     - un souligné seulement entre deux chiffres ;
     - le délimiteur fermant identique à l'ouvrant (`#` ou `:`) ;
     - pour un réel, un point avant l'exposant et avant le `#` fermant, avec un chiffre de chaque côté.
   - `COMPLET` dit si le préfixe lu est un lexème entier.
   - Règle de lecture (LRM 14.3.5) : le plus long préfixe de la syntaxe. Le premier caractère qui ne le prolonge pas
     reste à lire. Si le préfixe n'est pas complet, `DATA_ERROR`, et les caractères lus restent consommés.
2. **Le `GET` sur fichier collecte, le `GET` sur chaîne convertit.**
   - `LIRE_LEXEME` lit le champ depuis le fichier.
     - Avec `WIDTH = 0`, il saute les blancs et les terminateurs (`END_ERROR` à la fin), puis lit le plus long
       préfixe.
     - Avec `WIDTH > 0`, il lit au plus `WIDTH` caractères, blancs de tête compris, sans franchir un terminateur de
       ligne.
   - Le `GET` générique sur fichier convertit ce champ par son `GET` sur chaîne. Il traduit `END_ERROR` (champ blanc)
     en `DATA_ERROR`, exige des blancs seulement après le lexème (`FIN_DE_CHAMP`), et n'affecte `ITEM` qu'en cas de
     succès.
   - `ANALYSER` est le pendant de `LIRE_LEXEME` pour le `GET` sur chaîne : il saute les blancs, avec `END_ERROR` si la
     chaîne n'a que des blancs, puis délimite le lexème. `LAST` désigne son dernier caractère.
   - Conversions :
     - entier : `VALEUR_ENTIERE` (base 2 .. 16, chiffres, dépassement, exposant négatif refusé), puis contrôle
       contre `NUM'FIRST .. NUM'LAST` ;
     - réel de `FLOAT_IO` : l'ancien `GET` exact, renommé `CONVERTIR`, appliqué au lexème déjà validé ;
     - réel de `FIXED_IO` : `VALEUR_REELLE`, qui accepte désormais bases et soulignés. Elle reste inexacte
       (accumulation en flottant), c'est à reprendre plus tard. La valeur est arrondie au multiple de `SMALL` le plus
       proche, car la conversion flottant → fixe tronque (le LRM 4.6 l'admet) ;
     - énuméré : lexème entier comparé aux images. Un préfixe ne suffit plus : `ROUGEATRE` ne donne pas `ROUGE`.
3. **`PUT` sur fichier : LAYOUT_ERROR et passage à la ligne** (LRM 14.3.5).
   - Sur une ligne bornée, `DEBUT_ELEMENT` fait capter les caractères de l'élément par le `PUT` de caractère.
   - `FIN_ELEMENT` lève `LAYOUT_ERROR` si l'élément est plus long que la ligne, appelle `NEW_LINE` s'il ne tient pas
     dans ce qui reste de la ligne, puis l'écrit.
   - En cas d'exception, `ABANDON_ELEMENT` : rien n'est écrit.
   - Sur une ligne non bornée, il n'y a aucune capture : c'est le cas des fichiers de TLALOC.
4. **Format des `PUT` réels** (LRM 14.3.8).
   - `EXP` compte le signe : `EXP => 3` donne `E+02`. On écrit au moins `EXP - 1` chiffres (`IMAGE_EXPOSANT`).
     Le témoin `arrfi1` attendait l'ancienne forme : ses appels passent à `EXP => 3` (et 4), et les chaînes attendues
     restent les mêmes.
   - `AFT => 0` donne un chiffre après le point (`AFT_EFF`).
5. **Divers.**
   - `INTEGER_IO.PUT` lève `CONSTRAINT_ERROR` si `ITEM` est hors de `NUM`.
   - `ENUMERATION_IO.PUT` avec `LOWER_CASE` écrit un littéral caractère tel quel.

**Laissé aux génériques** (consigné dans la passation) :
- `NUM'FIRST` et `NUM'LAST` d'un formel réel ne sont pas compilés dans le corps générique : ils rendent 0. Le contrôle
  « valeur hors de `NUM` » de `FLOAT_IO` et `FIXED_IO` (`DATA_ERROR` au `GET`, `CONSTRAINT_ERROR` au `PUT`) est
  donc différé (ce3804d/e, ce3806c/f).
- Contrôle au retour d'un `out` d'instance (ce3704c, ce3804f/p).
- En chemin : déclarer une variable locale de type formel fixe, puis la convertir (`LONG_FLOAT (X)`), fait planter
  l'expanseur (`expander-utils.adb:543`). Contourné ici par `LONG_FLOAT (NUM (VAL))`.

## Résultats

- Chapitre ce3 : 127 → 154 PASSED (+27). Les échecs qui restent relèvent des génériques (ce3704c, ce3804d/e/f/p,
  ce3806c/f) ou d'un TROU du compilateur (ce3801b, `CODE_FIRST_LAST` d'un fixe dérivé).
- Campagne complète : T1m 873 → 900, T2 876 → 903, aucune perte d'un côté ni de l'autre.
- Les 72 témoins passent sur T1 et sur T2, `numio1` compris, avec `arrfi1` et `reel2` corrigés.
- Point fixe T2 = T3 : 8 882 328 octets.


Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `text_io.adb`

### Déclarations du corps, après `PROCHAIN_SLOT` : capture d'un élément, automate lexical

**Ancre**

```ada
  PROCHAIN_SLOT		: INTEGER		:= PREMIER_SLOT;


```

**Bloc à insérer après l'ancre**

```ada
			-- Analyse lexicale des GET (hors LRM) : un automate commun aux
			-- quatre paquetages generiques, ecrit hors des generiques.
			-- LRM 14.3.5 : on lit le plus long prefixe de la syntaxe du
			-- lexeme ; le premier caractere qui ne le prolonge pas reste a
			-- lire. Si le prefixe n'est pas un lexeme complet : DATA_ERROR.

  MAX_LEXEME		:constant		:= 255;

  type GENRE_LEXEME		is ( LEX_ENTIER,							-- [signe] litteral entier (LRM 2.4)
			     LEX_REEL,							-- [signe] litteral reel : point obligatoire
			     LEX_ENUM );							-- identificateur ou litteral caractere

  type PHASE_LEXEME		is ( P_DEBUT, P_SIGNE,
			     P_ENT, P_ENT_SOUL,						-- chiffres decimaux (ou base avant #)
			     P_OUVERT, P_BASE, P_BASE_SOUL,					-- litteral base : apres # ou :
			     P_BASE_PT, P_BASE_FR, P_BASE_FR_SOUL,
			     P_FERME,							-- apres le delimiteur fermant
			     P_PT, P_FR, P_FR_SOUL,						-- partie fractionnaire decimale
			     P_EXP, P_EXP_SIGNE, P_EXP_CH, P_EXP_SOUL,
			     P_ID, P_ID_SOUL,						-- identificateur
			     P_CAR_OUVERT, P_CAR, P_CAR_FERME );				-- litteral caractere

			-- Element d'un PUT numerique ou enumere (LRM 14.3.5) : sur une
			-- ligne bornee, ses caracteres sont d'abord captes, pour connaitre
			-- sa longueur (LAYOUT_ERROR s'il depasse la ligne, NEW_LINE s'il ne
			-- tient pas dans ce qu'il en reste), puis ecrits. Ligne non bornee :
			-- aucune capture, ecriture directe.

  MAX_CAPTE		:constant		:= 4096;
  CAPTE_SLOT		: INTEGER		:= -2;						-- -2 : aucune capture en cours
  CAPTE		: STRING( 1 .. MAX_CAPTE );
  CAPTE_LEN		: NATURAL		:= 0;

  type AUTOMATE_LEXEME	is record
			  GENRE	: GENRE_LEXEME;
			  PHASE	: PHASE_LEXEME;
			  DELIM	: CHARACTER;						-- # ou : d'ouverture (LRM 2.10)
			  POINT	: BOOLEAN;
			end record;


```

### Après `end REMETTRE;` — nouveaux : AVANCER, COMPLET, LIRE_LEXEME, ANALYSER, FIN_DE_CHAMP, VALEUR_CHIFFRE, VALEUR_ENTIERE, VALEUR_REELLE, DEBUT_ELEMENT, FIN_ELEMENT, ABANDON_ELEMENT, IMAGE_EXPOSANT

**Ancre**

```ada


			-------
```

**Bloc à insérer après l'ancre**

```ada
  procedure		AVANCER		( A	   :in out AUTOMATE_LEXEME;			-- l'automate accepte-t-il CH ? S'il
					  CH	   :in CHARACTER;				-- l'accepte, il avance ; sinon il ne
					  ACCEPTE :out BOOLEAN				-- change pas
					)
  is			-------

    P		: PHASE_LEXEME	:= A.PHASE;
    OK		: BOOLEAN		:= TRUE;

    function	CHIFFRE	( C :CHARACTER )	return BOOLEAN
    is
    begin
      return  C >= '0'  and then  C <= '9';
    end	CHIFFRE;

    function	ETENDU	( C :CHARACTER )	return BOOLEAN			-- LRM 2.4.2 : chiffre etendu ; sa valeur
    is										-- est controlee a la conversion
    begin
      return  CHIFFRE( C )  or else  ( C >= 'A'  and then  C <= 'F' )
			or else  ( C >= 'a'  and then  C <= 'f' );
    end	ETENDU;

    function	LETTRE	( C :CHARACTER )	return BOOLEAN
    is
    begin
      return  ( C >= 'A'  and then  C <= 'Z' )  or else  ( C >= 'a'  and then  C <= 'z' );
    end	LETTRE;

    function	EXPOSANT	( C :CHARACTER )	return BOOLEAN
    is
    begin
      return  C = 'E'  or else  C = 'e';
    end	EXPOSANT;

  begin
    case  A.PHASE  is
      when P_DEBUT =>
        if  A.GENRE = LEX_ENUM  then
	if    LETTRE( CH )  then P := P_ID;
	elsif CH = '''    then P := P_CAR_OUVERT;
	else			   OK := FALSE;
	end if;
        elsif  CH = '+'  or else  CH = '-'  then P := P_SIGNE;
        elsif  CHIFFRE( CH )		    then P := P_ENT;
        else					 OK := FALSE;
        end if;
      when P_SIGNE =>
        if  CHIFFRE( CH )  then P := P_ENT; else OK := FALSE; end if;
      when P_ENT =>
        if    CHIFFRE( CH )			  then null;
        elsif CH = '_'			  then P := P_ENT_SOUL;
        elsif CH = '#'  or else  CH = ':'	  then P := P_OUVERT;
        elsif CH = '.'  and then  A.GENRE = LEX_REEL then P := P_PT;
        elsif EXPOSANT( CH )  and then  A.GENRE = LEX_ENTIER then P := P_EXP;			-- reel : point avant l'exposant
        else					       OK := FALSE;
        end if;
      when P_ENT_SOUL =>
        if  CHIFFRE( CH )  then P := P_ENT; else OK := FALSE; end if;
      when P_OUVERT =>
        if  ETENDU( CH )  then P := P_BASE; else OK := FALSE; end if;
      when P_BASE =>
        if    ETENDU( CH )			  then null;
        elsif CH = '_'			  then P := P_BASE_SOUL;
        elsif CH = A.DELIM  and then  A.GENRE = LEX_ENTIER then P := P_FERME;			-- reel : point avant le # fermant
        elsif CH = '.'  and then  A.GENRE = LEX_REEL then P := P_BASE_PT;
        else					       OK := FALSE;
        end if;
      when P_BASE_SOUL =>
        if  ETENDU( CH )  then P := P_BASE; else OK := FALSE; end if;
      when P_BASE_PT =>
        if  ETENDU( CH )  then P := P_BASE_FR; else OK := FALSE; end if;
      when P_BASE_FR =>
        if    ETENDU( CH )	then null;
        elsif CH = '_'	then P := P_BASE_FR_SOUL;
        elsif CH = A.DELIM	then P := P_FERME;
        else		     OK := FALSE;
        end if;
      when P_BASE_FR_SOUL =>
        if  ETENDU( CH )  then P := P_BASE_FR; else OK := FALSE; end if;
      when P_FERME =>
        if  EXPOSANT( CH )  then P := P_EXP; else OK := FALSE; end if;
      when P_PT =>
        if  CHIFFRE( CH )  then P := P_FR; else OK := FALSE; end if;
      when P_FR =>
        if    CHIFFRE( CH )	then null;
        elsif CH = '_'	then P := P_FR_SOUL;
        elsif EXPOSANT( CH )	then P := P_EXP;
        else		     OK := FALSE;
        end if;
      when P_FR_SOUL =>
        if  CHIFFRE( CH )  then P := P_FR; else OK := FALSE; end if;
      when P_EXP =>										-- LRM 2.4.1 : le signe - d'un exposant
        if    CH = '+'  or else  CH = '-'	then P := P_EXP_SIGNE;					-- d'entier est refuse a la conversion
        elsif CHIFFRE( CH )		then P := P_EXP_CH;
        else				     OK := FALSE;
        end if;
      when P_EXP_SIGNE =>
        if  CHIFFRE( CH )  then P := P_EXP_CH; else OK := FALSE; end if;
      when P_EXP_CH =>
        if    CHIFFRE( CH )  then null;
        elsif CH = '_'     then P := P_EXP_SOUL;
        else		  OK := FALSE;
        end if;
      when P_EXP_SOUL =>
        if  CHIFFRE( CH )  then P := P_EXP_CH; else OK := FALSE; end if;
      when P_ID =>
        if    LETTRE( CH )  or else  CHIFFRE( CH )  then null;
        elsif CH = '_'				then P := P_ID_SOUL;
        else					     OK := FALSE;
        end if;
      when P_ID_SOUL =>
        if  LETTRE( CH )  or else  CHIFFRE( CH )  then P := P_ID; else OK := FALSE; end if;
      when P_CAR_OUVERT =>									-- LRM 2.5 : caractere graphique
        if  CHARACTER'POS( CH ) >= 32  and then  CHARACTER'POS( CH ) <= 126  then P := P_CAR;
        else										     OK := FALSE;
        end if;
      when P_CAR =>
        if  CH = '''  then P := P_CAR_FERME; else OK := FALSE; end if;
      when P_CAR_FERME =>
        OK := FALSE;
    end case;

    if  OK  then
      if  P = P_OUVERT  then A.DELIM := CH; end if;
      if  P = P_PT  or else  P = P_BASE_PT  then A.POINT := TRUE; end if;
      A.PHASE := P;
    end if;
    ACCEPTE := OK;

  end	AVANCER;
	-------


			-------
  function		COMPLET		( A :in AUTOMATE_LEXEME )	return BOOLEAN		-- le prefixe lu est un lexeme entier
  is			-------
  begin
    case  A.GENRE  is
      when LEX_ENTIER =>
        return  not A.POINT  and then
	  ( A.PHASE = P_ENT  or else  A.PHASE = P_FERME  or else  A.PHASE = P_EXP_CH );
      when LEX_REEL =>
        return  A.POINT  and then
	  ( A.PHASE = P_FR  or else  A.PHASE = P_FERME  or else  A.PHASE = P_EXP_CH );
      when LEX_ENUM =>
        return  A.PHASE = P_ID  or else  A.PHASE = P_CAR_FERME;
    end case;

  end	COMPLET;
	-------


			-----------
  procedure		LIRE_LEXEME	( FILE   :in FILE_TYPE;				-- GET sur fichier, LRM 14.3.5 : collecte
					  WIDTH  :in FIELD;					-- le champ dans TAMPON( 1 .. LONG )
					  GENRE  :in GENRE_LEXEME;
					  TAMPON :out STRING;
					  LONG   :out NATURAL
					)
  is			-----------

    A		: AUTOMATE_LEXEME	:= ( GENRE => GENRE, PHASE => P_DEBUT, DELIM => '#', POINT => FALSE );
    CH		: CHARACTER;
    OK		: BOOLEAN;
    L		: NATURAL		:= 0;
    TROP		: BOOLEAN		:= FALSE;

  begin
    if  WIDTH = 0  then
      loop											-- blancs et terminateurs sautes ;
        if  TERMINE_A( FILE, 1 )  then raise END_ERROR; end if;					-- END_ERROR sur le terminateur de fichier
        CH := CAR_A( FILE, 1 );
        exit when  CH /= ' '  and then  CH /= ASCII.HT
		and then  CH /= ASCII.LF  and then  CH /= ASCII.FF;
        GET_RAW( FILE, CH );
      end loop;
      loop											-- plus long prefixe de la syntaxe
        exit when  TERMINE_A( FILE, 1 );
        AVANCER( A, CAR_A( FILE, 1 ), OK );
        exit when  not OK;
        GET_RAW( FILE, CH );
        if  L < TAMPON'LENGTH  then L := L + 1; TAMPON( TAMPON'FIRST + L - 1 ) := CH;
        else			      TROP := TRUE;
        end if;
      end loop;
    else
      if  TERMINE_A( FILE, 1 )  then raise END_ERROR; end if;
      loop											-- WIDTH caracteres au plus, sans franchir
        exit when  L >= WIDTH;										-- un terminateur de ligne (blancs de tete
        exit when  TERMINE_A( FILE, 1 )								-- compris)
	or else  CAR_A( FILE, 1 ) = ASCII.LF  or else  CAR_A( FILE, 1 ) = ASCII.FF;
        GET_RAW( FILE, CH );
        if  L < TAMPON'LENGTH  then L := L + 1; TAMPON( TAMPON'FIRST + L - 1 ) := CH;
        else			      TROP := TRUE; exit;
        end if;
      end loop;
    end if;
    if  TROP  then raise DATA_ERROR; end if;							-- lexeme plus long que MAX_LEXEME
    LONG := L;

  end	LIRE_LEXEME;
	-----------


			--------
  procedure		ANALYSER		( FROM  :in STRING;					-- GET sur chaine, LRM 14.3.5 : blancs
					  GENRE :in GENRE_LEXEME;				-- sautes (END_ERROR s'il n'y a qu'eux),
					  DEBUT :out INTEGER;				-- puis lexeme FROM( DEBUT .. FIN )
					  FIN   :out INTEGER
					)
  is			--------

    A		: AUTOMATE_LEXEME	:= ( GENRE => GENRE, PHASE => P_DEBUT, DELIM => '#', POINT => FALSE );
    P		: INTEGER		:= FROM'FIRST;
    K		: INTEGER;
    OK		: BOOLEAN;

  begin
    while  P <= FROM'LAST  and then  ( FROM( P ) = ' '  or else  FROM( P ) = ASCII.HT )  loop
      P := P + 1;
    end loop;
    if  P > FROM'LAST  then raise END_ERROR; end if;
    K := P;
    while  K <= FROM'LAST  loop
      AVANCER( A, FROM( K ), OK );
      exit when  not OK;
      K := K + 1;
    end loop;
    if  not COMPLET( A )  then raise DATA_ERROR; end if;
    DEBUT := P;
    FIN   := K - 1;

  end	ANALYSER;
	--------


			-----------
  procedure		FIN_DE_CHAMP	( CHAMP :in STRING; DERNIER :in INTEGER )			-- WIDTH > 0 : apres le lexeme, des
  is			-----------								-- blancs seulement
  begin
    for  I in DERNIER + 1 .. CHAMP'LAST  loop
      if  CHAMP( I ) /= ' '  and then  CHAMP( I ) /= ASCII.HT  then raise DATA_ERROR; end if;
    end loop;

  end	FIN_DE_CHAMP;
	-----------


			--------------
  function		VALEUR_CHIFFRE	( C :CHARACTER )		return INTEGER		-- chiffre etendu ; 99 sinon
  is			--------------
  begin
    if    C >= '0'  and then  C <= '9'  then return CHARACTER'POS( C ) - CHARACTER'POS( '0' );
    elsif C >= 'A'  and then  C <= 'F'  then return CHARACTER'POS( C ) - CHARACTER'POS( 'A' ) + 10;
    elsif C >= 'a'  and then  C <= 'f'  then return CHARACTER'POS( C ) - CHARACTER'POS( 'a' ) + 10;
    end if;
    return 99;

  end	VALEUR_CHIFFRE;
	--------------


			--------------
  function		VALEUR_ENTIERE	( S :in STRING )		return LONG_INTEGER	-- lexeme LEX_ENTIER complet ; DATA_ERROR
  is			--------------							-- si base, chiffre ou valeur hors limites

    LIM		:constant LONG_INTEGER	:= LONG_INTEGER'LAST;
    I		: INTEGER		:= S'FIRST;
    NEG		: BOOLEAN		:= FALSE;
    BASE		: LONG_INTEGER	:= 10;
    V		: LONG_INTEGER	:= 0;
    D		: LONG_INTEGER;
    E		: LONG_INTEGER	:= 0;

  begin
    if  S( I ) = '-'  then NEG := TRUE; I := I + 1;
    elsif  S( I ) = '+'  then I := I + 1;
    end if;
    while  I <= S'LAST  and then  ( S( I ) in '0' .. '9'  or else  S( I ) = '_' )  loop		-- numeral decimal
      if  S( I ) /= '_'  then
        D := LONG_INTEGER( VALEUR_CHIFFRE( S( I ) ) );
        if  V > ( LIM - D ) / 10  then raise DATA_ERROR; end if;
        V := 10 * V + D;
      end if;
      I := I + 1;
    end loop;
    if  I <= S'LAST  and then  ( S( I ) = '#'  or else  S( I ) = ':' )  then				-- litteral base : V est la base
      if  V < 2  or else  V > 16  then raise DATA_ERROR; end if;					-- LRM 2.4.2
      BASE := V;
      V := 0;
      I := I + 1;
      while  S( I ) /= '#'  and then  S( I ) /= ':'  loop
        if  S( I ) /= '_'  then
	D := LONG_INTEGER( VALEUR_CHIFFRE( S( I ) ) );
	if  D >= BASE  then raise DATA_ERROR; end if;
	if  V > ( LIM - D ) / BASE  then raise DATA_ERROR; end if;
	V := BASE * V + D;
        end if;
        I := I + 1;
      end loop;
      I := I + 1;
    end if;
    if  I <= S'LAST  then										-- exposant
      I := I + 1;
      if  S( I ) = '-'  then raise DATA_ERROR; end if;						-- LRM 2.4.1 : pas d'exposant negatif
      if  S( I ) = '+'  then I := I + 1; end if;
      while  I <= S'LAST  loop
        if  S( I ) /= '_'  then
	D := LONG_INTEGER( VALEUR_CHIFFRE( S( I ) ) );
	if  E > 10_000  then E := 10_000; else E := 10 * E + D; end if;
        end if;
        I := I + 1;
      end loop;
      if  V /= 0  then
        for  N in 1 .. E  loop
	if  V > LIM / BASE  then raise DATA_ERROR; end if;
	V := V * BASE;
        end loop;
      end if;
    end if;
    if  NEG  then return -V; end if;
    return V;

  end	VALEUR_ENTIERE;
	--------------


			-------------
  function		VALEUR_REELLE	( S :in STRING )		return LONG_FLOAT	-- lexeme LEX_REEL complet, pour FIXED_IO :
  is			-------------							-- accumulation en flottant (inexacte,
											-- comme avant le lot 39 ; a reprendre)
    I		: INTEGER		:= S'FIRST;
    NEG		: BOOLEAN		:= FALSE;
    BASE		: INTEGER		:= 10;
    B		: INTEGER		:= 0;
    V		: LONG_FLOAT	:= 0.0;
    D		: INTEGER;
    FRAC		: INTEGER		:= 0;
    APRES_POINT	: BOOLEAN		:= FALSE;
    E		: INTEGER		:= 0;
    E_NEG		: BOOLEAN		:= FALSE;
    BASEE		: BOOLEAN		:= FALSE;

  begin
    if  S( I ) = '-'  then NEG := TRUE; I := I + 1;
    elsif  S( I ) = '+'  then I := I + 1;
    end if;
    declare
      J	: INTEGER	:= I;
    begin
      while  J <= S'LAST  and then  ( S( J ) in '0' .. '9'  or else  S( J ) = '_' )  loop
        if  S( J ) /= '_'  and then  B <= 16  then B := 10 * B + VALEUR_CHIFFRE( S( J ) ); end if;
        J := J + 1;
      end loop;
      if  J <= S'LAST  and then  ( S( J ) = '#'  or else  S( J ) = ':' )  then
        if  B < 2  or else  B > 16  then raise DATA_ERROR; end if;					-- LRM 2.4.2
        BASE  := B;
        BASEE := TRUE;
        I := J + 1;
      end if;
    end;
    while  I <= S'LAST  loop										-- mantisse
      exit when  S( I ) = '#'  or else  S( I ) = ':'
	or else  ( not BASEE  and then  ( S( I ) = 'E'  or else  S( I ) = 'e' ) );
      if  S( I ) = '.'  then
        APRES_POINT := TRUE;
      elsif  S( I ) /= '_'  then
        D := VALEUR_CHIFFRE( S( I ) );
        if  D >= BASE  then raise DATA_ERROR; end if;
        V := V * LONG_FLOAT( BASE ) + LONG_FLOAT( D );
        if  APRES_POINT  then FRAC := FRAC + 1; end if;
      end if;
      I := I + 1;
    end loop;
    if  BASEE  then I := I + 1; end if;								-- delimiteur fermant
    if  I <= S'LAST  then										-- exposant : puissance de la base
      I := I + 1;
      if    S( I ) = '-'  then E_NEG := TRUE; I := I + 1;
      elsif S( I ) = '+'  then I := I + 1;
      end if;
      while  I <= S'LAST  loop
        if  S( I ) /= '_'  then
	if  E < 10_000  then E := 10 * E + VALEUR_CHIFFRE( S( I ) ); end if;
        end if;
        I := I + 1;
      end loop;
    end if;
    if  E_NEG  then E := -E; end if;
    E := E - FRAC;
    if  V /= 0.0  then
      if  E > 0  then
        for  N in 1 .. E  loop
	if  V > LONG_FLOAT'LAST / LONG_FLOAT( BASE )  then raise DATA_ERROR; end if;
	V := V * LONG_FLOAT( BASE );
        end loop;
      else
        for  N in 1 .. -E  loop
	V := V / LONG_FLOAT( BASE );
        end loop;
      end if;
    end if;
    if  NEG  then return -V; end if;
    return V;

  end	VALEUR_REELLE;
	-------------


			-------------
  procedure		DEBUT_ELEMENT	( FILE :in FILE_TYPE )					-- ligne bornee : capter l'element
  is			-------------
  begin
    if  ETATS( FILE.SLOT ).IS_OPENED  and then  ETATS( FILE.SLOT ).MODE = OUT_FILE
      and then  ETATS( FILE.SLOT ).LINE_LENGTH /= 0
    then
      CAPTE_SLOT := FILE.SLOT;
      CAPTE_LEN  := 0;
    end if;

  end	DEBUT_ELEMENT;
	-------------


			-----------
  procedure		FIN_ELEMENT		( FILE :in FILE_TYPE )					-- LRM 14.3.5 : l'element capte est ecrit
  is			-----------								-- s'il tient dans une ligne
  begin
    if  CAPTE_SLOT = FILE.SLOT  then
      CAPTE_SLOT := -2;
      if  COUNT( CAPTE_LEN ) > ETATS( FILE.SLOT ).LINE_LENGTH  then raise LAYOUT_ERROR; end if;
      if  ETATS( FILE.SLOT ).COL + COUNT( CAPTE_LEN ) - 1 > ETATS( FILE.SLOT ).LINE_LENGTH  then
        NEW_LINE( FILE );										-- pas la place dans le reste de la ligne
      end if;
      PUT( FILE, CAPTE( 1 .. CAPTE_LEN ) );
    end if;

  end	FIN_ELEMENT;
	-----------


			---------------
  procedure		ABANDON_ELEMENT							-- exception pendant l'element : rien
  is			---------------							-- n'est ecrit
  begin
    CAPTE_SLOT := -2;

  end	ABANDON_ELEMENT;
	---------------


			--------------
  function		IMAGE_EXPOSANT	( E :in NATURAL; EXP :in FIELD )	return STRING		-- LRM 14.3.8 : exposant de EXP - 1
  is			--------------							-- chiffres au moins (EXP compte le signe)
    B		: STRING( 1 .. 40 )	:= ( others => '0' );
    P		: INTEGER		:= B'LAST + 1;
    V		: NATURAL		:= E;
  begin
    loop
      P := P - 1;
      B( P ) := CHARACTER'VAL( CHARACTER'POS( '0' ) + V mod 10 );
      V := V / 10;
      exit when  V = 0;
    end loop;
    while  B'LAST - P + 1 < EXP - 1  and then  P > B'FIRST  loop					-- zeros de tete
      P := P - 1;
    end loop;
    return  B( P .. B'LAST );

  end	IMAGE_EXPOSANT;
	--------------


			-------
```

### PUT (caractère, fichier) : capture d'un élément

**Ancre**

```ada
    if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
    if  ETATS( FILE.SLOT ).MODE /= OUT_FILE  then raise MODE_ERROR; end if;

```

**Bloc à insérer après l'ancre**

```ada
    if  CAPTE_SLOT = FILE.SLOT  then									-- element en cours de capture
      if  CAPTE_LEN >= MAX_CAPTE  then
        CAPTE_SLOT := -2;
        raise LAYOUT_ERROR;										-- plus long que toute ligne bornee admise
      end if;
      CAPTE_LEN := CAPTE_LEN + 1;
      CAPTE( CAPTE_LEN ) := ITEM;
      return;
    end if;

```

### INTEGER_IO.GET (fichier)

**Ancre**

```ada
					)
    is

```

**Bloc à remplacer**

```ada
      CH			: CHARACTER;
      VAL			: LONG_INTEGER	:= 0;	-- accumulation en 64 bits
      NEG			: BOOLEAN		:= FALSE;
      CHARS_READ		: NATURAL		:= 0;
      DONE		: BOOLEAN		:= FALSE;
      BASE		: LONG_INTEGER	:= 10;	-- base courante
      IN_BASED		: BOOLEAN		:= FALSE;
      HAVE_DIGIT	: BOOLEAN		:= FALSE;
      DIG		: LONG_INTEGER;

    begin
      if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
      if  ETATS( FILE.SLOT ).MODE /= IN_FILE  then raise MODE_ERROR; end if;

      if  WIDTH = 0  then
        loop
	exit when  ETATS( FILE.SLOT ).AT_END_OF_FILE;
	GET_RAW( FILE, CH );
	exit when  ETATS( FILE.SLOT ).AT_END_OF_FILE;
	exit when  CH /= ' '  and then  CH /= ASCII.HT
			and then  CH /= ASCII.LF
			and then  CH /= ASCII.CR
			and then  CH /= ASCII.FF;
        end loop;
      else
        GET_RAW( FILE, CH );
        CHARS_READ := 0;
      end if;
      if  ETATS( FILE.SLOT ).AT_END_OF_FILE  then raise END_ERROR; end if;				-- LRM 14.3.7(?) fin de fichier avant l'item

      -- Signe optionnel
      if  not ETATS( FILE.SLOT ).AT_END_OF_FILE  and then  CH = '-'  then
        NEG := TRUE;
        if  WIDTH > 0  then
	CHARS_READ := CHARS_READ + 1;
	if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	else  GET_RAW( FILE, CH );
	end if;
        else
	GET_RAW( FILE, CH );
        end if;
      elsif  not ETATS( FILE.SLOT ).AT_END_OF_FILE  and then  CH = '+'  then
        if  WIDTH > 0  then
	CHARS_READ := CHARS_READ + 1;
	if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	else  GET_RAW( FILE, CH );
	end if;
        else
	GET_RAW( FILE, CH );
        end if;
      end if;

      loop
        exit when  DONE  or else  ETATS( FILE.SLOT ).AT_END_OF_FILE;
        if  WIDTH > 0  and then  CHARS_READ >= WIDTH  then  exit;  end if;

        if  CH >= '0'  and then  CH <= '9'  then
	DIG := LONG_INTEGER( CHARACTER'POS( CH ) - CHARACTER'POS( '0' ) );
	if  IN_BASED  and then  DIG >= BASE  then
	  raise DATA_ERROR;								-- chiffre incompatible avec la base
	end if;
	VAL := BASE * VAL + DIG;		        -- base courante (10 ou base#)
	HAVE_DIGIT := TRUE;
	if  WIDTH > 0  then
	  CHARS_READ := CHARS_READ + 1;
	  if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	  else  GET_RAW( FILE, CH );
	  end if;
	else
	  GET_RAW( FILE, CH );
	end if;

        elsif  ( CH = 'A'  or else  CH = 'B'  or else  CH = 'C'
	    or else  CH = 'D'  or else  CH = 'E'  or else  CH = 'F'
	    or else  CH = 'a'  or else  CH = 'b'  or else  CH = 'c'
	    or else  CH = 'd'  or else  CH = 'e'  or else  CH = 'f' )
	    and then  IN_BASED  then
	if  CH >= 'a'  then
	  DIG := LONG_INTEGER( CHARACTER'POS( CH ) - CHARACTER'POS( 'a' ) + 10 );
	else
	  DIG := LONG_INTEGER( CHARACTER'POS( CH ) - CHARACTER'POS( 'A' ) + 10 );
	end if;
	if  DIG >= BASE  then
	  raise DATA_ERROR;								-- chiffre incompatible avec la base
	end if;
	VAL := BASE * VAL + DIG;
	HAVE_DIGIT := TRUE;
	if  WIDTH > 0  then
	  CHARS_READ := CHARS_READ + 1;
	  if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	  else  GET_RAW( FILE, CH );
	  end if;
	else
	  GET_RAW( FILE, CH );
	end if;

        elsif  CH = '#'  and then  not IN_BASED  then
	BASE     := VAL;			        -- VAL contient la base
	VAL      := 0;
	IN_BASED := TRUE;
	if  WIDTH > 0  then
	  CHARS_READ := CHARS_READ + 1;
	  if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	  else  GET_RAW( FILE, CH );
	  end if;
	else
	  GET_RAW( FILE, CH );
	end if;

        elsif  CH = '#'  and then  IN_BASED  then
	if  WIDTH > 0  then  CHARS_READ := CHARS_READ + 1;  end if;
	DONE := TRUE;

        else
	if  WIDTH = 0  then
	  REMETTRE( FILE, CH );
	end if;
	DONE := TRUE;
        end if;
      end loop;

      if  not HAVE_DIGIT  then raise DATA_ERROR; end if;					-- LRM 14.3.7 image invalide

      if  NEG  then  ITEM := -NUM( VAL );
      else	 ITEM := NUM(  VAL );
      end if;
```

**Bloc à insérer à la place**

```ada
      TAMPON		: STRING( 1 .. MAX_LEXEME );
      LONG		: NATURAL;
      V			: NUM;
      DERNIER		: POSITIVE;

    begin
      if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
      if  ETATS( FILE.SLOT ).MODE /= IN_FILE  then raise MODE_ERROR; end if;

      LIRE_LEXEME( FILE, WIDTH, LEX_ENTIER, TAMPON, LONG );						-- LRM 14.3.7 : lexeme du fichier,
      begin												-- converti par le GET sur chaine
        GET( TAMPON( 1 .. LONG ), V, DERNIER );
      exception
        when END_ERROR =>  raise DATA_ERROR;								-- champ blanc ou vide
      end;
      FIN_DE_CHAMP( TAMPON( 1 .. LONG ), DERNIER );
      ITEM := V;											-- ITEM intact en cas d'erreur
```

### INTEGER_IO.PUT (fichier), début

**Ancre**

```ada
      TLEN		: NATURAL;

    begin
```

**Bloc à insérer après l'ancre**

```ada
      if  ITEM < NUM'FIRST  or else  ITEM > NUM'LAST  then						-- LRM 6.4.1 : ITEM hors du sous-type NUM
        raise CONSTRAINT_ERROR;									-- (controle que l'appel d'une instance omet)
      end if;
      DEBUT_ELEMENT( FILE );										-- LRM 14.3.5 : LAYOUT_ERROR, NEW_LINE
```

### INTEGER_IO.PUT (fichier), fin

**Ancre**

```ada

      if  BASE /= 10  then  PUT( FILE, '#' );  end if;

```

**Bloc à insérer après l'ancre**

```ada

      FIN_ELEMENT( FILE );

    exception
      when others =>												-- rien n'est ecrit
        ABANDON_ELEMENT;
        raise;
```

### INTEGER_IO.GET (chaîne)

**Ancre**

```ada
					)
    is			---

```

**Bloc à remplacer**

```ada
      POS			: POSITIVE	:= FROM'FIRST;
      VAL			: INTEGER		:= 0;
      NEG			: BOOLEAN		:= FALSE;
      DONE		: BOOLEAN		:= FALSE;
      BASE		: INTEGER		:= 10;
      IN_BASED		: BOOLEAN		:= FALSE;
      CH			: CHARACTER;
      HAVE_DIGIT	: BOOLEAN		:= FALSE;
      DIG		: INTEGER;

    begin

      -- Saut des separateurs initiaux (blancs et horizontaux)
      -- LRM 14.3.7 : meme regle que GET fichier WIDTH=0,
      -- mais seuls les blancs sont sautes (pas les LF --
      -- un STRING ne contient pas de line terminators au sens TEXT_IO).
      while  POS <= FROM'LAST  and then
	   ( FROM( POS ) = ' '  or else  FROM( POS ) = ASCII.HT )  loop
        POS := POS + 1;
      end loop;

      -- Signe optionnel
      if  POS <= FROM'LAST  then
        CH := FROM( POS );
        if  CH = '-'  then
	NEG := TRUE;
	POS := POS + 1;
        elsif  CH = '+'  then
	POS := POS + 1;
        end if;
      end if;

      -- Chiffres, based literals
      loop
        exit when  DONE  or else  POS > FROM'LAST;
        CH := FROM( POS );

        if  CH >= '0'  and then  CH <= '9'  then
	DIG := INTEGER( CHARACTER'POS( CH ) - CHARACTER'POS( '0' ) );
	if  IN_BASED  and then  DIG >= BASE  then
	  raise DATA_ERROR;								-- chiffre incompatible avec la base
	end if;
	VAL := BASE * VAL + DIG;
	HAVE_DIGIT := TRUE;
	LAST := POS;
	POS  := POS + 1;

        elsif  ( CH = 'A'  or else  CH = 'B'  or else  CH = 'C'
	    or else  CH = 'D'  or else  CH = 'E'  or else  CH = 'F'
	    or else  CH = 'a'  or else  CH = 'b'  or else  CH = 'c'
	    or else  CH = 'd'  or else  CH = 'e'  or else  CH = 'f' )
	    and then  IN_BASED  then
	if  CH >= 'a'  then
	  DIG := INTEGER( CHARACTER'POS( CH ) - CHARACTER'POS( 'a' ) + 10 );
	else
	  DIG := INTEGER( CHARACTER'POS( CH ) - CHARACTER'POS( 'A' ) + 10 );
	end if;
	if  DIG >= BASE  then
	  raise DATA_ERROR;								-- chiffre incompatible avec la base
	end if;
	VAL := BASE * VAL + DIG;
	HAVE_DIGIT := TRUE;
	LAST := POS;
	POS  := POS + 1;

        elsif  CH = '#'  and then  not IN_BASED  then
	-- Premier '#' : VAL contient la base
	BASE     := VAL;
	VAL      := 0;
	IN_BASED := TRUE;
	LAST     := POS;
	POS      := POS + 1;

        elsif  CH = '#'  and then  IN_BASED  then
	-- Second '#' : fin du based literal
	LAST := POS;
	DONE := TRUE;

        else
	-- Caractere hors-token : on s'arrete, LAST reste sur le precedent
	DONE := TRUE;
        end if;
      end loop;

      if  not HAVE_DIGIT  then raise DATA_ERROR; end if;					-- LRM 14.3.7(16) image invalide

      if  NEG  then  ITEM := -NUM( VAL );
      else	 ITEM :=  NUM( VAL );
      end if;
```

**Bloc à insérer à la place**

```ada
      DEBUT, FIN		: INTEGER;
      VAL		: LONG_INTEGER;

    begin
      ANALYSER( FROM, LEX_ENTIER, DEBUT, FIN );							-- END_ERROR, DATA_ERROR (syntaxe)
      VAL := VALEUR_ENTIERE( FROM( DEBUT .. FIN ) );							-- DATA_ERROR (base, chiffre, valeur)
      if  VAL < LONG_INTEGER( NUM'FIRST )  or else  VAL > LONG_INTEGER( NUM'LAST )  then
        raise DATA_ERROR;										-- LRM 14.3.7 : hors du sous-type NUM
      end if;
      ITEM := NUM( VAL );
      LAST := FIN;
```

### FLOAT_IO.GET (fichier)

**Ancre**

```ada
					)
    is			---

```

**Bloc à remplacer**

```ada
      CH		: CHARACTER;
      VAL		: NUM		:= 0.0;
      FRAC	: NUM		:= 0.1;
      NEG		: BOOLEAN		:= FALSE;
      IN_FRAC	: BOOLEAN		:= FALSE;
      EXP_VAL	: INTEGER		:= 0;
      EXP_NEG	: BOOLEAN		:= FALSE;
      CHARS_READ	: NATURAL		:= 0;
      DONE	: BOOLEAN		:= FALSE;
      HAVE_DIGIT	: BOOLEAN		:= FALSE;

    begin
      if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
      if  ETATS( FILE.SLOT ).MODE /= IN_FILE  then raise MODE_ERROR; end if;

      if  WIDTH = 0  then
        loop
	exit when  ETATS( FILE.SLOT ).AT_END_OF_FILE;
	GET_RAW( FILE, CH );
	exit when  ETATS( FILE.SLOT ).AT_END_OF_FILE;
	exit when  CH /= ' '  and then  CH /= ASCII.HT
			and then  CH /= ASCII.LF
			and then  CH /= ASCII.CR
			and then  CH /= ASCII.FF;
        end loop;
      else
        GET_RAW( FILE, CH );
        CHARS_READ := 0;
      end if;
      if  ETATS( FILE.SLOT ).AT_END_OF_FILE  then raise END_ERROR; end if;				-- LRM 14.3.7(?) fin de fichier avant l'item

      -- Signe optionnel
      if  not ETATS( FILE.SLOT ).AT_END_OF_FILE  and then  CH = '-'  then
        NEG := TRUE;
        if  WIDTH > 0  then
	CHARS_READ := CHARS_READ + 1;
	if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	else  GET_RAW( FILE, CH );
	end if;
        else
	GET_RAW( FILE, CH );
        end if;
      elsif  not ETATS( FILE.SLOT ).AT_END_OF_FILE  and then  CH = '+'  then
        if  WIDTH > 0  then
	CHARS_READ := CHARS_READ + 1;
	if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	else  GET_RAW( FILE, CH );
	end if;
        else
	GET_RAW( FILE, CH );
        end if;
      end if;

      -- Mantisse et exposant
      loop
        exit when  DONE  or else  ETATS( FILE.SLOT ).AT_END_OF_FILE;
        if  WIDTH > 0  and then  CHARS_READ >= WIDTH  then  exit;  end if;

        if  CH = '.'  then
	IN_FRAC := TRUE;
	if  WIDTH > 0  then
	  CHARS_READ := CHARS_READ + 1;
	  if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	  else  GET_RAW( FILE, CH );
	  end if;
	else
	  GET_RAW( FILE, CH );
	end if;

        elsif  CH = 'E'  or else  CH = 'e'  then
	if  WIDTH > 0  then
	  CHARS_READ := CHARS_READ + 1;
	  if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	  else  GET_RAW( FILE, CH );
	  end if;
	else
	  GET_RAW( FILE, CH );
	end if;
	if  not DONE  and then  not ETATS( FILE.SLOT ).AT_END_OF_FILE  then
	  if  CH = '-'  then
	    EXP_NEG := TRUE;
	    if  WIDTH > 0  then
	      CHARS_READ := CHARS_READ + 1;
	      if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	      else  GET_RAW( FILE, CH );
	      end if;
	    else
	      GET_RAW( FILE, CH );
	    end if;
	  elsif  CH = '+'  then
	    if  WIDTH > 0  then
	      CHARS_READ := CHARS_READ + 1;
	      if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	      else  GET_RAW( FILE, CH );
	      end if;
	    else
	      GET_RAW( FILE, CH );
	    end if;
	  end if;
	end if;
	-- Chiffres de l'exposant
	loop
	  exit when  DONE  or else  ETATS( FILE.SLOT ).AT_END_OF_FILE;
	  exit when  CH < '0'  or else  CH > '9';
	  EXP_VAL := 10 * EXP_VAL
		       + CHARACTER'POS( CH ) - CHARACTER'POS( '0' );
	  if  WIDTH > 0  then
	    CHARS_READ := CHARS_READ + 1;
	    if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	    else  GET_RAW( FILE, CH );
	    end if;
	  else
	    GET_RAW( FILE, CH );
	  end if;
	end loop;
	if  WIDTH = 0  and then  not ETATS( FILE.SLOT ).AT_END_OF_FILE
		     and then  ( CH < '0'  or else  CH > '9' )  then
	  REMETTRE( FILE, CH );
	end if;
	DONE := TRUE;

        elsif  CH >= '0'  and then  CH <= '9'  then
	if  IN_FRAC  then
	  VAL  := VAL + FRAC
		    * NUM( CHARACTER'POS( CH ) - CHARACTER'POS( '0' ) );
	  FRAC := FRAC / 10.0;
	else
	  VAL  := 10.0 * VAL
		    + NUM( CHARACTER'POS( CH ) - CHARACTER'POS( '0' ) );
	end if;
	HAVE_DIGIT := TRUE;
	if  WIDTH > 0  then
	  CHARS_READ := CHARS_READ + 1;
	  if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	  else  GET_RAW( FILE, CH );
	  end if;
	else
	  GET_RAW( FILE, CH );
	end if;

        else
	if  WIDTH = 0  then
	  REMETTRE( FILE, CH );
	end if;
	DONE := TRUE;
        end if;
      end loop;

      if  not HAVE_DIGIT  then raise DATA_ERROR; end if;					-- LRM 14.3.8 image invalide

      if  EXP_NEG  then
        for  J in 1 .. EXP_VAL  loop  VAL := VAL / 10.0;  end loop;
      else
        for  J in 1 .. EXP_VAL  loop  VAL := VAL * 10.0;  end loop;
      end if;

      if  NEG  then  ITEM := -VAL;
      else	 ITEM :=  VAL;
      end if;
```

**Bloc à insérer à la place**

```ada
      TAMPON		: STRING( 1 .. MAX_LEXEME );
      LONG		: NATURAL;
      V			: NUM;
      DERNIER		: POSITIVE;

    begin
      if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
      if  ETATS( FILE.SLOT ).MODE /= IN_FILE  then raise MODE_ERROR; end if;

      LIRE_LEXEME( FILE, WIDTH, LEX_REEL, TAMPON, LONG );						-- LRM 14.3.8 : lexeme du fichier,
      begin												-- converti par le GET sur chaine
        GET( TAMPON( 1 .. LONG ), V, DERNIER );
      exception
        when END_ERROR =>  raise DATA_ERROR;								-- champ blanc ou vide
      end;
      FIN_DE_CHAMP( TAMPON( 1 .. LONG ), DERNIER );
      ITEM := V;											-- ITEM intact en cas d'erreur
```

### FLOAT_IO.PUT (fichier) (1) : AFT_EFF

**Ancre**

```ada
					)
    is			---

```

**Bloc à insérer après l'ancre**

```ada
      AFT_EFF		: FIELD		:= AFT + BOOLEAN'POS( AFT = 0 );		-- LRM 14.3.8 : un chiffre au moins apres le point

```

### FLOAT_IO.PUT (fichier) (2) : DEBUT_ELEMENT

**Ancre**

```ada
      FORE_LEN	: NATURAL;

    begin
```

**Bloc à insérer après l'ancre**

```ada
      DEBUT_ELEMENT( FILE );										-- LRM 14.3.5 : LAYOUT_ERROR, NEW_LINE
```

### FLOAT_IO.PUT (fichier) (3) : arrondi à AFT_EFF chiffres

**Ancre**

```ada
      declare
        ROUNDING	: NUM	:= 0.5;
      begin
```

**Bloc à remplacer**

```ada
        for  I in  1 .. AFT  loop
```

**Bloc à insérer à la place**

```ada
        for  I in  1 .. AFT_EFF  loop
```

### FLOAT_IO.PUT (fichier) (4) : chiffres après le point

**Ancre**

```ada
      PUT( FILE, '.' );

      -- Chiffres apres le point
```

**Bloc à remplacer**

```ada
      for  I in 1 .. AFT  loop
```

**Bloc à insérer à la place**

```ada
      for  I in 1 .. AFT_EFF  loop
```

### FLOAT_IO.PUT (fichier) (5) : exposant, FIN_ELEMENT

**Ancre**

```ada
        else
	PUT( FILE, '+' );
        end if;
```

**Bloc à remplacer**

```ada
        -- Ecrire l'exposant avec EXP chiffres (padding zero a gauche)
        declare
	EXP_STR	: STRING( 1 .. EXP );
	POS	: NATURAL := EXP;
	EVAL	: INTEGER := E;
        begin
	for  I in reverse 1 .. EXP  loop
	  EXP_STR( I ) := CHARACTER'VAL( CHARACTER'POS( '0' ) + EVAL mod 10 );
	  EVAL := EVAL / 10;
	end loop;
	PUT( FILE, EXP_STR );
        end;
      end if;

```

**Bloc à insérer à la place**

```ada
        PUT( FILE, IMAGE_EXPOSANT( E, EXP ) );								-- LRM 14.3.8 : EXP compte le signe
      end if;


      FIN_ELEMENT( FILE );

    exception
      when others =>												-- rien n'est ecrit
        ABANDON_ELEMENT;
        raise;
```

### FLOAT_IO : l'ancien GET (chaîne) devient CONVERTIR

**Ancre**

```ada


			---
```

**Bloc à remplacer**

```ada
    procedure		GET		( FROM :in STRING; ITEM :out NUM; LAST :out POSITIVE )
```

**Bloc à insérer à la place**

```ada
    procedure		CONVERTIR		( FROM :in STRING; ITEM :out NUM; LAST :out POSITIVE )	-- litteral reel exact
```

### FLOAT_IO : fin de CONVERTIR — nouveau : GET (chaîne)

**Ancre**

```ada
        -- arriver.
        raise DATA_ERROR;

```

**Bloc à insérer après l'ancre**

```ada
    end	CONVERTIR;
	---------


			---
    procedure		GET		( FROM :in STRING; ITEM :out NUM; LAST :out POSITIVE )		-- LRM 14.3.8
    is			---

      DEBUT, FIN		: INTEGER;
      V			: NUM;
      L			: POSITIVE;

    begin
      ANALYSER( FROM, LEX_REEL, DEBUT, FIN );							-- END_ERROR, DATA_ERROR (syntaxe)
      CONVERTIR( FROM( DEBUT .. FIN ), V, L );							-- DATA_ERROR (base, chiffre)
        if  L /= FIN  then raise DATA_ERROR; end if;
      -- LRM 14.3.8 : DATA_ERROR si V est hors du sous-type NUM. NUM'FIRST et
      -- NUM'LAST d'un formel reel ne sont pas compiles dans le corps generique
      -- (ils rendent 0) : controle differe a la session des generiques.
      ITEM := V;
      LAST := FIN;

```

### FLOAT_IO.PUT (chaîne) (1) : AFT_EFF

**Ancre**

```ada
					)
    is			---

```

**Bloc à insérer après l'ancre**

```ada
      AFT_EFF		: FIELD		:= AFT + BOOLEAN'POS( AFT = 0 );		-- LRM 14.3.8 : un chiffre au moins apres le point

```

### FLOAT_IO.PUT (chaîne) (2) : EMIT_FRACTION

**Ancre**

```ada
        F : LONG_FLOAT := FRACTION;
        D : INTEGER;
      begin
```

**Bloc à remplacer**

```ada
        for  K in 1 .. AFT  loop
```

**Bloc à insérer à la place**

```ada
        for  K in 1 .. AFT_EFF  loop
```

### FLOAT_IO.PUT (chaîne) (3)

**Ancre**

```ada
      if  EXP <= 0  then

        -- Arrondi global avant extraction des chiffres.
```

**Bloc à remplacer**

```ada
        for  K in 1 .. AFT  loop
```

**Bloc à insérer à la place**

```ada
        for  K in 1 .. AFT_EFF  loop
```

### FLOAT_IO.PUT (chaîne) (4)

**Ancre**

```ada
        -- Arrondir la mantisse a AFT chiffres.
        ROUNDING := 0.5;

```

**Bloc à remplacer**

```ada
        for  K in 1 .. AFT  loop
```

**Bloc à insérer à la place**

```ada
        for  K in 1 .. AFT_EFF  loop
```

### FLOAT_IO.PUT (chaîne) (5) : exposant

**Ancre**

```ada
        end if;

        declare
```

**Bloc à remplacer**

```ada
	EXP_STR	: STRING( 1 .. EXP );
	EVAL		: INTEGER := E;
	CHECK		: INTEGER := E;
        begin
	-- Verifier que l'exposant tient dans EXP chiffres.
	for  K in 1 .. EXP  loop
	  CHECK := CHECK / 10;
	end loop;

	if  CHECK /= 0  then
	  BAD_LAYOUT := TRUE;
	end if;

	-- Image de l'exposant avec zeros de tete.
	for  K in reverse 1 .. EXP  loop
	  EXP_STR( K ) :=
	    CHARACTER'VAL
	      ( CHARACTER'POS( '0' ) + EVAL mod 10 );
	  EVAL := EVAL / 10;
	end loop;

	for  K in 1 .. EXP  loop
```

**Bloc à insérer à la place**

```ada
	EXP_STR	:constant STRING	:= IMAGE_EXPOSANT( E, EXP );				-- LRM 14.3.8 : EXP compte le signe
        begin
	for  K in EXP_STR'RANGE  loop
```

### FIXED_IO.GET (fichier)

**Ancre**

```ada
					)
    is			---

```

**Bloc à remplacer**

```ada
      CH		: CHARACTER;
      VAL		: LONG_FLOAT	:= 0.0;
      FRAC	: LONG_FLOAT	:= 0.1;
      NEG		: BOOLEAN		:= FALSE;
      IN_FRAC	: BOOLEAN		:= FALSE;
      EXP_VAL	: INTEGER		:= 0;
      EXP_NEG	: BOOLEAN		:= FALSE;
      CHARS_READ	: NATURAL		:= 0;
      DONE	: BOOLEAN		:= FALSE;
      HAVE_DIGIT	: BOOLEAN		:= FALSE;

    begin
      if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
      if  ETATS( FILE.SLOT ).MODE /= IN_FILE  then raise MODE_ERROR; end if;

      if  WIDTH = 0  then
        loop
	exit when  ETATS( FILE.SLOT ).AT_END_OF_FILE;
	GET_RAW( FILE, CH );
	exit when  ETATS( FILE.SLOT ).AT_END_OF_FILE;
	exit when  CH /= ' '  and then  CH /= ASCII.HT
			and then  CH /= ASCII.LF
			and then  CH /= ASCII.CR
			and then  CH /= ASCII.FF;
        end loop;
      else
        GET_RAW( FILE, CH );
        CHARS_READ := 0;
      end if;
      if  ETATS( FILE.SLOT ).AT_END_OF_FILE  then raise END_ERROR; end if;				-- LRM 14.3.7(?) fin de fichier avant l'item

      -- Signe optionnel
      if  not ETATS( FILE.SLOT ).AT_END_OF_FILE  and then  CH = '-'  then
        NEG := TRUE;
        if  WIDTH > 0  then
	CHARS_READ := CHARS_READ + 1;
	if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	else  GET_RAW( FILE, CH );
	end if;
        else
	GET_RAW( FILE, CH );
        end if;
      elsif  not ETATS( FILE.SLOT ).AT_END_OF_FILE  and then  CH = '+'  then
        if  WIDTH > 0  then
	CHARS_READ := CHARS_READ + 1;
	if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	else  GET_RAW( FILE, CH );
	end if;
        else
	GET_RAW( FILE, CH );
        end if;
      end if;

      -- Mantisse et exposant
      loop
        exit when  DONE  or else  ETATS( FILE.SLOT ).AT_END_OF_FILE;
        if  WIDTH > 0  and then  CHARS_READ >= WIDTH  then  exit;  end if;

        if  CH = '.'  then
	IN_FRAC := TRUE;
	if  WIDTH > 0  then
	  CHARS_READ := CHARS_READ + 1;
	  if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	  else  GET_RAW( FILE, CH );
	  end if;
	else
	  GET_RAW( FILE, CH );
	end if;

        elsif  CH = 'E'  or else  CH = 'e'  then
	if  WIDTH > 0  then
	  CHARS_READ := CHARS_READ + 1;
	  if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	  else  GET_RAW( FILE, CH );
	  end if;
	else
	  GET_RAW( FILE, CH );
	end if;
	if  not DONE  and then  not ETATS( FILE.SLOT ).AT_END_OF_FILE  then
	  if  CH = '-'  then
	    EXP_NEG := TRUE;
	    if  WIDTH > 0  then
	      CHARS_READ := CHARS_READ + 1;
	      if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	      else  GET_RAW( FILE, CH );
	      end if;
	    else
	      GET_RAW( FILE, CH );
	    end if;
	  elsif  CH = '+'  then
	    if  WIDTH > 0  then
	      CHARS_READ := CHARS_READ + 1;
	      if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	      else  GET_RAW( FILE, CH );
	      end if;
	    else
	      GET_RAW( FILE, CH );
	    end if;
	  end if;
	end if;
	loop
	  exit when  DONE  or else  ETATS( FILE.SLOT ).AT_END_OF_FILE;
	  exit when  CH < '0'  or else  CH > '9';
	  EXP_VAL := 10 * EXP_VAL
		       + CHARACTER'POS( CH ) - CHARACTER'POS( '0' );
	  if  WIDTH > 0  then
	    CHARS_READ := CHARS_READ + 1;
	    if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	    else  GET_RAW( FILE, CH );
	    end if;
	  else
	    GET_RAW( FILE, CH );
	  end if;
	end loop;
	if  WIDTH = 0  and then  not ETATS( FILE.SLOT ).AT_END_OF_FILE
		     and then  ( CH < '0'  or else  CH > '9' )  then
	  REMETTRE( FILE, CH );
	end if;
	DONE := TRUE;

        elsif  CH >= '0'  and then  CH <= '9'  then
	if  IN_FRAC  then
	  VAL  := VAL + FRAC
		    * LONG_FLOAT( CHARACTER'POS( CH ) - CHARACTER'POS( '0' ) );
	  FRAC := FRAC / 10.0;
	else
	  VAL  := 10.0 * VAL
		    + LONG_FLOAT( CHARACTER'POS( CH ) - CHARACTER'POS( '0' ) );
	end if;
	HAVE_DIGIT := TRUE;
	if  WIDTH > 0  then
	  CHARS_READ := CHARS_READ + 1;
	  if  CHARS_READ >= WIDTH  then  DONE := TRUE;
	  else  GET_RAW( FILE, CH );
	  end if;
	else
	  GET_RAW( FILE, CH );
	end if;

        else
	if  WIDTH = 0  then
	  REMETTRE( FILE, CH );
	end if;
	DONE := TRUE;
        end if;
      end loop;

      if  not HAVE_DIGIT  then raise DATA_ERROR; end if;					-- LRM 14.3.8 image invalide

      if  EXP_NEG  then
        for  J in 1 .. EXP_VAL  loop  VAL := VAL / 10.0;  end loop;
      else
        for  J in 1 .. EXP_VAL  loop  VAL := VAL * 10.0;  end loop;
      end if;

      if  NEG  then  ITEM := NUM( -VAL );
      else	 ITEM := NUM(  VAL );
      end if;
```

**Bloc à insérer à la place**

```ada
      TAMPON		: STRING( 1 .. MAX_LEXEME );
      LONG		: NATURAL;
      V			: NUM;
      DERNIER		: POSITIVE;

    begin
      if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
      if  ETATS( FILE.SLOT ).MODE /= IN_FILE  then raise MODE_ERROR; end if;

      LIRE_LEXEME( FILE, WIDTH, LEX_REEL, TAMPON, LONG );						-- LRM 14.3.8 : lexeme du fichier,
      begin												-- converti par le GET sur chaine
        GET( TAMPON( 1 .. LONG ), V, DERNIER );
      exception
        when END_ERROR =>  raise DATA_ERROR;								-- champ blanc ou vide
      end;
      FIN_DE_CHAMP( TAMPON( 1 .. LONG ), DERNIER );
      ITEM := V;											-- ITEM intact en cas d'erreur
```

### FIXED_IO.PUT (fichier) (1) : AFT_EFF

**Ancre**

```ada
					)
    is			---

```

**Bloc à insérer après l'ancre**

```ada
      AFT_EFF		: FIELD		:= AFT + BOOLEAN'POS( AFT = 0 );		-- LRM 14.3.8 : un chiffre au moins apres le point

```

### FIXED_IO.PUT (fichier) (2) : EMIT_FRACTION

**Ancre**

```ada
        F : LONG_FLOAT := FRACTION;
        D : INTEGER;
      begin
```

**Bloc à remplacer**

```ada
        for  K in 1 .. AFT  loop
```

**Bloc à insérer à la place**

```ada
        for  K in 1 .. AFT_EFF  loop
```

### FIXED_IO.PUT (fichier) (3) : DEBUT_ELEMENT

**Ancre**

```ada


    begin
```

**Bloc à insérer après l'ancre**

```ada
      DEBUT_ELEMENT( FILE );										-- LRM 14.3.5 : LAYOUT_ERROR, NEW_LINE
```

### FIXED_IO.PUT (fichier) (4)

**Ancre**

```ada
      if  EXP = 0  then

        -- Arrondir a AFT chiffres avant extraction.
```

**Bloc à remplacer**

```ada
        for  K in 1 .. AFT  loop
```

**Bloc à insérer à la place**

```ada
        for  K in 1 .. AFT_EFF  loop
```

### FIXED_IO.PUT (fichier) (5)

**Ancre**

```ada

        PUT( FILE, '.' );

```

**Bloc à remplacer**

```ada
        for  K in 1 .. AFT  loop
```

**Bloc à insérer à la place**

```ada
        for  K in 1 .. AFT_EFF  loop
```

### FIXED_IO.PUT (fichier) (6)

**Ancre**

```ada
        -- Arrondir la mantisse a AFT chiffres.
        ROUNDING := 0.5;

```

**Bloc à remplacer**

```ada
        for  K in 1 .. AFT  loop
```

**Bloc à insérer à la place**

```ada
        for  K in 1 .. AFT_EFF  loop
```

### FIXED_IO.PUT (fichier) (7) : exposant, FIN_ELEMENT

**Ancre**

```ada
	PUT( FILE, '+' );
        end if;

```

**Bloc à remplacer**

```ada
        declare
	EXP_STR	: STRING( 1 .. EXP );
	EVAL		: INTEGER := E;
	CHECK		: INTEGER := E;
        begin
	-- Verifier que l'exposant tient dans EXP chiffres.
	for  K in 1 .. EXP  loop
	  CHECK := CHECK / 10;
	end loop;

	if  CHECK /= 0  then
	  BAD_LAYOUT := TRUE;
	end if;

	-- Image de l'exposant avec zeros de tete.
	for  K in reverse 1 .. EXP  loop
	  EXP_STR( K ) :=
	    CHARACTER'VAL
	      ( CHARACTER'POS( '0' ) + EVAL mod 10 );
	  EVAL := EVAL / 10;
	end loop;

	for  K in 1 .. EXP  loop
	  PUT( FILE, EXP_STR( K ) );
	end loop;
        end;

       end if;

```

**Bloc à insérer à la place**

```ada
        PUT( FILE, IMAGE_EXPOSANT( E, EXP ) );								-- LRM 14.3.8 : EXP compte le signe

       end if;


      FIN_ELEMENT( FILE );

    exception
      when others =>												-- rien n'est ecrit
        ABANDON_ELEMENT;
        raise;
```

### FIXED_IO.GET (chaîne)

**Ancre**

```ada
					)
    is			---

```

**Bloc à remplacer**

```ada
      I			: INTEGER		:= FROM'FIRST;
      VAL			: LONG_FLOAT	:= 0.0;
      FRAC		: LONG_FLOAT	:= 0.1;
      NEG			: BOOLEAN		:= FALSE;
      IN_FRAC		: BOOLEAN		:= FALSE;
      HAVE_DIGIT		: BOOLEAN		:= FALSE;
      HAVE_FRAC_DIGIT	: BOOLEAN		:= FALSE;
      EXP_SEEN		: BOOLEAN		:= FALSE;
      EXP_VAL		: INTEGER		:= 0;
      EXP_NEG		: BOOLEAN		:= FALSE;
      HAVE_EXP_DIGIT	: BOOLEAN		:= FALSE;
      BAD_IMAGE		: BOOLEAN		:= FALSE;

begin

  -- Ignorer les espaces initiaux.
  while  I <= FROM'LAST
    and then
      ( FROM( I ) = ' '  or else  FROM( I ) = ASCII.HT )
  loop
    I := I + 1;
  end loop;

  -- Signe optionnel.
  if  I <= FROM'LAST  and then  FROM( I ) = '-'  then
    NEG := TRUE;
    I := I + 1;

  elsif  I <= FROM'LAST  and then  FROM( I ) = '+'  then
    I := I + 1;
  end if;

  -- Mantisse decimale.
  while  I <= FROM'LAST  loop

    if  FROM( I ) >= '0'  and then  FROM( I ) <= '9'  then

      HAVE_DIGIT := TRUE;

      if  IN_FRAC  then
        HAVE_FRAC_DIGIT := TRUE;

        VAL :=
	VAL
	+ FRAC
	* LONG_FLOAT
	    ( CHARACTER'POS( FROM( I ) )
	      - CHARACTER'POS( '0' ) );

        FRAC := FRAC / 10.0;

      else
        VAL :=
	10.0 * VAL
	+ LONG_FLOAT
	    ( CHARACTER'POS( FROM( I ) )
	      - CHARACTER'POS( '0' ) );
      end if;

      I := I + 1;

    elsif  FROM( I ) = '.'  and then  not IN_FRAC  then

      IN_FRAC := TRUE;
      I := I + 1;

    elsif  ( FROM( I ) = 'E'  or else  FROM( I ) = 'e' )
      and then  HAVE_DIGIT
    then

      EXP_SEEN := TRUE;
      I := I + 1;

      -- Signe optionnel de l'exposant.
      if  I <= FROM'LAST  and then  FROM( I ) = '-'  then
        EXP_NEG := TRUE;
        I := I + 1;

      elsif  I <= FROM'LAST  and then  FROM( I ) = '+'  then
        I := I + 1;
      end if;

      -- Chiffres de l'exposant.
      while  I <= FROM'LAST
        and then  FROM( I ) >= '0'
        and then  FROM( I ) <= '9'
      loop
        HAVE_EXP_DIGIT := TRUE;

        EXP_VAL :=
	10 * EXP_VAL
	+ CHARACTER'POS( FROM( I ) )
	- CHARACTER'POS( '0' );

        I := I + 1;
      end loop;

      exit;

    else
      exit;
    end if;

  end loop;

  -- Controle lexical minimal.
  BAD_IMAGE :=
    not HAVE_DIGIT
    or else  ( IN_FRAC  and then  not HAVE_FRAC_DIGIT )
    or else  ( EXP_SEEN  and then  not HAVE_EXP_DIGIT );

  if  BAD_IMAGE  then
    raise DATA_ERROR;									-- LRM 14.3.8(?) image invalide
  end if;

  -- Appliquer l'exposant decimal.
  if  EXP_NEG  then
    for  J in 1 .. EXP_VAL  loop
      VAL := VAL / 10.0;
    end loop;
  else
    for  J in 1 .. EXP_VAL  loop
      VAL := VAL * 10.0;
    end loop;
  end if;

  -- I designe le premier caractere non consomme.
  LAST := POSITIVE( I - 1 );

  -- Conversion unique LONG_FLOAT -> type fixed reel de l'instance.
  if  NEG  then
    ITEM := NUM( -VAL );
  else
    ITEM := NUM( VAL );
  end if;
```

**Bloc à insérer à la place**

```ada
      DEBUT, FIN		: INTEGER;
      VAL		: LONG_FLOAT;
      R			: LONG_FLOAT;

    begin
      ANALYSER( FROM, LEX_REEL, DEBUT, FIN );							-- END_ERROR, DATA_ERROR (syntaxe)
      VAL := VALEUR_REELLE( FROM( DEBUT .. FIN ) );							-- DATA_ERROR (base, chiffre, valeur)
      -- LRM 14.3.8 : DATA_ERROR si V est hors du sous-type NUM. NUM'FIRST et
      -- NUM'LAST d'un formel reel ne sont pas compiles dans le corps generique
      -- (ils rendent 0) : controle differe a la session des generiques.
      R := VAL - LONG_FLOAT( NUM( VAL ) );								-- la conversion tronque (LRM 4.6 l'admet) ;
											-- valeur du litteral : multiple de SMALL
      ITEM := NUM( VAL + R );										-- le plus proche (VAL + R = X + 2R)
      LAST := FIN;
```

### FIXED_IO.PUT (chaîne) (1) : AFT_EFF

**Ancre**

```ada
					)
    is			---

```

**Bloc à insérer après l'ancre**

```ada
      AFT_EFF		: FIELD		:= AFT + BOOLEAN'POS( AFT = 0 );		-- LRM 14.3.8 : un chiffre au moins apres le point

```

### FIXED_IO.PUT (chaîne) (2) : EMIT_FRACTION

**Ancre**

```ada
        F : LONG_FLOAT := FRACTION;
        D : INTEGER;
      begin
```

**Bloc à remplacer**

```ada
        for  K in 1 .. AFT  loop
```

**Bloc à insérer à la place**

```ada
        for  K in 1 .. AFT_EFF  loop
```

### FIXED_IO.PUT (chaîne) (3)

**Ancre**

```ada
      if  EXP <= 0  then

        -- Arrondi global avant extraction des chiffres.
```

**Bloc à remplacer**

```ada
        for  K in 1 .. AFT  loop
```

**Bloc à insérer à la place**

```ada
        for  K in 1 .. AFT_EFF  loop
```

### FIXED_IO.PUT (chaîne) (4)

**Ancre**

```ada
        -- Arrondir la mantisse a AFT chiffres.
        ROUNDING := 0.5;

```

**Bloc à remplacer**

```ada
        for  K in 1 .. AFT  loop
```

**Bloc à insérer à la place**

```ada
        for  K in 1 .. AFT_EFF  loop
```

### FIXED_IO.PUT (chaîne) (5) : exposant

**Ancre**

```ada
        end if;

        declare
```

**Bloc à remplacer**

```ada
	EXP_STR	: STRING( 1 .. EXP );
	EVAL		: INTEGER := E;
	CHECK		: INTEGER := E;
        begin
	-- Verifier que l'exposant tient dans EXP chiffres.
	for  K in 1 .. EXP  loop
	  CHECK := CHECK / 10;
	end loop;

	if  CHECK /= 0  then
	  BAD_LAYOUT := TRUE;
	end if;

	-- Image de l'exposant avec zeros de tete.
	for  K in reverse 1 .. EXP  loop
	  EXP_STR( K ) :=
	    CHARACTER'VAL
	      ( CHARACTER'POS( '0' ) + EVAL mod 10 );
	  EVAL := EVAL / 10;
	end loop;

	for  K in 1 .. EXP  loop
```

**Bloc à insérer à la place**

```ada
	EXP_STR	:constant STRING	:= IMAGE_EXPOSANT( E, EXP );				-- LRM 14.3.8 : EXP compte le signe
        begin
	for  K in EXP_STR'RANGE  loop
```

### ENUMERATION_IO.PUT (fichier) (1) : DEBUT_ELEMENT

**Ancre**

```ada
	---------------

    begin
```

**Bloc à insérer après l'ancre**

```ada
      DEBUT_ELEMENT( FILE );										-- LRM 14.3.5 : LAYOUT_ERROR, NEW_LINE
```

### ENUMERATION_IO.PUT (fichier) (2) : casse des littéraux caractères

**Ancre**

```ada
	  IMG_START := I + 2;
	  -- Ecrire les caracteres de l'image
	  for  J in 0 .. LEN - 1  loop
```

**Bloc à remplacer**

```ada
	    if  SET = LOWER_CASE  then
	      declare
```

**Bloc à insérer à la place**

```ada
	    if  SET = LOWER_CASE  and then  IMAGES_STR( IMG_START ) /= '''  then			-- LRM 14.3.9 : un litteral caractere
	      declare										-- s'ecrit tel quel
```

### ENUMERATION_IO.PUT (fichier) (3) : FIN_ELEMENT

**Ancre**

```ada
	      PUT( FILE, ' ' );
	    end loop;
	  end if;
```

**Bloc à remplacer**

```ada
	  return;
	end if;
	I := I + 2 + LEN;
        end loop;
      end;

```

**Bloc à insérer à la place**

```ada
	  FIN_ELEMENT( FILE );
	  return;
	end if;
	I := I + 2 + LEN;
        end loop;
      end;


      FIN_ELEMENT( FILE );

    exception
      when others =>												-- rien n'est ecrit
        ABANDON_ELEMENT;
        raise;
```

### ENUMERATION_IO.GET (fichier)

**Ancre**

```ada
    procedure		GET		( FILE :in FILE_TYPE; ITEM :out ENUM)
    is			---

```

**Bloc à remplacer**

```ada
      TOKEN	: STRING( 1 .. 80 );
      TOK_LEN	: NATURAL		:= 0;
      TOK_TOO_LONG  : BOOLEAN		:= FALSE;

      CH		: CHARACTER;
      DONE	: BOOLEAN		:= FALSE;

      I		: POSITIVE;
      REP		: INTEGER;
      IMG_LEN	: INTEGER;
      IMG_START	: POSITIVE;
      FOUND	: BOOLEAN		:= FALSE;
      OK		: BOOLEAN;
      HAS_QUOTE	: BOOLEAN;
      IMG_CH	: CHARACTER;
      TOK_CH	: CHARACTER;

		---------------
      function	GET_ENUM_IMAGES			return STRING
      is		---------------
      begin
        ASM_OP_2'( OPCODE => La,   LVL => 1, OFS => -24 );							-- empiler @GFP_disp
        ASM_OP_3'( OPCODE => LIVa, DISP => -8, OFS => 16 );							-- deref __u_ofs -> IMAGES
        ASM_OP_2'( OPCODE => Sa,   LVL => 2, OFS => -8 );							-- stocker dans result_ofs

      end GET_ENUM_IMAGES;
	---------------


		-----
      function	UPPER		( CH : CHARACTER ) return CHARACTER
      is		-----
      begin
        if  CH >= 'a'  and then  CH <= 'z'  then
	return CHARACTER'VAL( CHARACTER'POS( CH ) - 32 );
        else
	return CH;
        end if;

      end UPPER;
	-----

		------------
      function	IS_SEPARATOR	( CH : CHARACTER ) return BOOLEAN
      is		------------
      begin
        return
	CH = ' '
	or else CH = ASCII.HT
	or else CH = ASCII.LF
	or else CH = ASCII.CR
	or else CH = ASCII.FF;

      end IS_SEPARATOR;
	------------

		-------------
      function	IS_IDENT_CHAR	( CH : CHARACTER ) return BOOLEAN
      is		-------------
      begin
        return
	( CH >= 'A'  and then  CH <= 'Z' )
	or else
	( CH >= 'a'  and then  CH <= 'z' )
	or else
	( CH >= '0'  and then  CH <= '9' )
	or else
	CH = '_';

      end IS_IDENT_CHAR;
	-------------


		----------
      procedure	UNGET_CHAR	( CH :in CHARACTER )
      is		----------
      begin
        REMETTRE( FILE, CH );

      end UNGET_CHAR;
	----------
    begin
      declare
        IMAGES_STR  : constant STRING	:= GET_ENUM_IMAGES;

      begin
      if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
      if  ETATS( FILE.SLOT ).MODE /= IN_FILE  then raise MODE_ERROR; end if;

SKIP_BLANKS:
        loop
        exit when  ETATS( FILE.SLOT ).AT_END_OF_FILE;
	GET_RAW( FILE, CH );
        exit when  ETATS( FILE.SLOT ).AT_END_OF_FILE;
        exit when not IS_SEPARATOR( CH );
      end loop  SKIP_BLANKS;
      if  ETATS( FILE.SLOT ).AT_END_OF_FILE  then raise END_ERROR; end if;				-- fin de fichier avant l'item

      ------------------------------------------------------------
      -- 2. Lire l'image du literal enumere.
      --
      --	  Cas courant : identificateur Ada, donc lettres/chiffres/'_'.
      --	  Cas CHARACTER : image de forme 'X', lue jusqu'au second
      --	  apostrophe inclus.
      --
      --	  Le premier caractere lu qui n'appartient plus au token est
      --	  remis en anticipation.
      ------------------------------------------------------------

      if  CH = '''  then

        -- Literal caractere : recopier l'apostrophe initiale.
        TOK_LEN := 1;
        TOKEN( 1 ) := CH;

        loop
	GET_RAW( FILE, CH );

	if  TOK_LEN < TOKEN'LAST  then
	  TOK_LEN := TOK_LEN + 1;
	  TOKEN( TOK_LEN ) := CH;
	else
	  TOK_TOO_LONG := TRUE;
	end if;

	exit when CH = ''';
        end loop;

      else											-- Identificateur enumere.
        loop
	if  IS_IDENT_CHAR( CH )  then

	  if  TOK_LEN < TOKEN'LAST  then
	    TOK_LEN := TOK_LEN + 1;
	    TOKEN( TOK_LEN ) := CH;
	  else
	    TOK_TOO_LONG := TRUE;
	  end if;

	  GET_RAW( FILE, CH );

	else
	  UNGET_CHAR( CH );
	  DONE := TRUE;
	end if;

	exit when DONE;
        end loop;

      end if;

      ------------------------------------------------------------
      -- 3. Chercher l'image correspondante dans IMAGES_STR.
      --	  Les identificateurs sont compares sans tenir compte de
      --	  la casse. Les images contenant une apostrophe sont
      --	  comparees exactement, pour ne pas confondre 'a' et 'A'.
      ------------------------------------------------------------

      if  TOK_LEN = 0  or else  TOK_TOO_LONG  then
        raise DATA_ERROR;								-- LRM 14.3.9(8)
      end if;

      I := IMAGES_STR'FIRST;

      while  I <= IMAGES_STR'LAST  loop

        REP       := CHARACTER'POS( IMAGES_STR( I ) );
        IMG_LEN   := CHARACTER'POS( IMAGES_STR( I + 1 ) );
        IMG_START := I + 2;

        if  IMG_LEN = TOK_LEN  then

	HAS_QUOTE := FALSE;

	for  J in 0 .. IMG_LEN - 1  loop
	  if  IMAGES_STR( IMG_START + J ) = '''  then
	    HAS_QUOTE := TRUE;
	  end if;
	end loop;

	OK := TRUE;

	for  J in 0 .. IMG_LEN - 1  loop
	  IMG_CH := IMAGES_STR( IMG_START + J );
	  TOK_CH := TOKEN( J + 1 );

	  if  HAS_QUOTE  then
	    -- Images de caracteres : comparaison exacte.
	    if  TOK_CH /= IMG_CH  then
	      OK := FALSE;
	    end if;
	  else
	    -- Identificateurs : insensibles a la casse.
	    if  UPPER( TOK_CH ) /= UPPER( IMG_CH )  then
	      OK := FALSE;
	    end if;
	  end if;
	end loop;

	if  OK  then
	  if  REP < ENUM'POS( ENUM'FIRST )  or else  REP > ENUM'POS( ENUM'LAST )  then
	    raise DATA_ERROR;									-- LRM 14.3.9(8) : hors du sous-type ENUM (lot 29)
	  end if;
	  ITEM := ENUM'VAL( REP );
	  return;
	end if;

        end if;

        I := I + 2 + IMG_LEN;
      end loop;

      ------------------------------------------------------------
      -- 4. Aucune image trouvee.
      ------------------------------------------------------------

      raise DATA_ERROR;									-- LRM 14.3.9(8) image inconnue
      end;
```

**Bloc à insérer à la place**

```ada
      TAMPON		: STRING( 1 .. MAX_LEXEME );
      LONG		: NATURAL;
      V			: ENUM;
      DERNIER		: POSITIVE;

    begin
      if  ETATS( FILE.SLOT ).IS_OPENED = FALSE  then raise STATUS_ERROR; end if;
      if  ETATS( FILE.SLOT ).MODE /= IN_FILE  then raise MODE_ERROR; end if;

      LIRE_LEXEME( FILE, 0, LEX_ENUM, TAMPON, LONG );						-- LRM 14.3.9 : identificateur ou
      begin												-- litteral caractere, reconnu par le
        GET( TAMPON( 1 .. LONG ), V, DERNIER );							-- GET sur chaine
      exception
        when END_ERROR =>  raise DATA_ERROR;								-- aucun caractere ne commence un lexeme
      end;
      ITEM := V;
```

### ENUMERATION_IO.GET (chaîne) (1)

**Ancre**

```ada
					)
    is			---

```

**Bloc à remplacer**

```ada
      I			: INTEGER		:= FROM'FIRST;
      P			: INTEGER;
      REP			: INTEGER;
      LEN			: INTEGER;
      IMG_START		: INTEGER;

      MATCH_FOUND		: BOOLEAN		:= FALSE;
      MATCH_REP		: INTEGER		:= 0;
      MATCH_LEN		: INTEGER		:= 0;

```

**Bloc à insérer à la place**

```ada
      DEBUT, FIN		: INTEGER;
      P			: INTEGER;
      REP			: INTEGER;
      LEN			: INTEGER;
      IMG_START		: INTEGER;
```

### ENUMERATION_IO.GET (chaîne) (2)

**Ancre**

```ada
      end UPPER;
	-----

```

**Bloc à remplacer**

```ada
		---------
      function	SAME_CHAR		( LEFT, RIGHT : CHARACTER )	return BOOLEAN
      is		---------
      begin
        return  UPPER( LEFT ) = UPPER( RIGHT );

      end SAME_CHAR;
	---------

    begin
      declare
        IMAGES_STR		: constant STRING	:= GET_ENUM_IMAGES;

      begin
IGNORE_BLANKS:
        while  I <= FROM'LAST  and then
	( FROM( I ) = ' '
	  or else FROM( I ) = ASCII.HT
	  or else FROM( I ) = ASCII.LF
	  or else FROM( I ) = ASCII.FF )
        loop
	I := I + 1;
        end loop  IGNORE_BLANKS;

```

**Bloc à insérer à la place**

```ada
    begin
      ANALYSER( FROM, LEX_ENUM, DEBUT, FIN );							-- LRM 14.3.9 : END_ERROR, DATA_ERROR
      declare
        IMAGES_STR		: constant STRING	:= GET_ENUM_IMAGES;

      begin
```

### ENUMERATION_IO.GET (chaîne) (3)

**Ancre**

```ada

	REP := CHARACTER'POS( IMAGES_STR( P ) );
	LEN := CHARACTER'POS( IMAGES_STR( P + 1 ) );
```

**Bloc à remplacer**

```ada

	IMG_START := P + 2;

	if  I + LEN - 1 <= FROM'LAST  then
	  OK := TRUE;

	  for  J in 0 .. LEN - 1  loop
	    if  not SAME_CHAR( FROM( I + J ), IMAGES_STR( IMG_START + J ) )  then
	      OK := FALSE;
	    end if;
	  end loop;

	  if  OK  then
	  -- Retenir la plus longue image correspondante.
	  -- C'est utile si deux images ont un prefixe commun.
	    if  not MATCH_FOUND  or else  LEN > MATCH_LEN  then
	      MATCH_FOUND := TRUE;
	      MATCH_REP   := REP;
	      MATCH_LEN   := LEN;
	    end if;
	  end if;

	end if;

	P := P + 2 + LEN;
        end loop;

        if  MATCH_FOUND  then
	if  MATCH_REP < ENUM'POS( ENUM'FIRST )  or else  MATCH_REP > ENUM'POS( ENUM'LAST )  then
	  raise DATA_ERROR;									-- LRM 14.3.9(12) : hors du sous-type ENUM (lot 29)
	end if;
	ITEM := ENUM'VAL( MATCH_REP );
	LAST := POSITIVE( I + MATCH_LEN - 1 );

        else
	raise DATA_ERROR;								-- LRM 14.3.9(12)
        end if;
```

**Bloc à insérer à la place**

```ada
	IMG_START := P + 2;

	if  LEN = FIN - DEBUT + 1  then							-- le lexeme entier, pas un prefixe
	  OK := TRUE;
	  for  J in 0 .. LEN - 1  loop
	    if  FROM( DEBUT ) = '''  then							-- litteral caractere : exact
	      if  FROM( DEBUT + J ) /= IMAGES_STR( IMG_START + J )  then OK := FALSE; end if;
	    elsif  UPPER( FROM( DEBUT + J ) ) /= UPPER( IMAGES_STR( IMG_START + J ) )  then	-- identificateur : sans casse
	      OK := FALSE;
	    end if;
	  end loop;

	  if  OK  then
	    if  REP < ENUM'POS( ENUM'FIRST )  or else  REP > ENUM'POS( ENUM'LAST )  then
	      raise DATA_ERROR;								-- LRM 14.3.9(12) : hors du sous-type ENUM (lot 29)
	    end if;
	    ITEM := ENUM'VAL( REP );
	    LAST := FIN;
	    return;
	  end if;
	end if;

	P := P + 2 + LEN;
        end loop;

        raise DATA_ERROR;								-- LRM 14.3.9(12) : image inconnue
```

