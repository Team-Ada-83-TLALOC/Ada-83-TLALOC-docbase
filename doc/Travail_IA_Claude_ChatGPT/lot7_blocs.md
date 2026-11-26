# Lot 7 — littéraux réels basés et soulignés (FLOAT_IO.GET), LONG_INTEGER'FIRST dans TARGET_CODE

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `text_io.adb`

### FLOAT_IO.GET (FROM : STRING) — commentaire d'en-tête et dimensionnement des BIG

**Ancre**

```ada
      -- Le nombre decimal est represente exactement par :
      --
      --              A
      --             ---
      --              B
      --
      -- puis on calcule la significande binaire par division entiere
      -- multiprecision, avec arrondi au plus proche, ties-to-even.
```

**Bloc à remplacer**

```ada
      ------------------------------------------------------------------

      BASE : constant INTEGER := 32768;       -- 2**15

      -- STATIQUE (nombre nomme) : le composant D du record BIG est
      -- ainsi contraint statiquement -- offsets record statiques.
      --
      -- Dimensionnement, au pire cas passant les gardes DEC_TOP :
      --   SIG <= 10**SIG_DIGITS_MAX                    ~ 2659 bits
      --   A   <= 10**1025                              ~ 3406 bits
      --   B   <= 10**(1074 + SIG_DIGITS_MAX)           ~ 6227 bits
      --   decalages 2**K de la localisation de E       ~ 6240 bits
      -- soit au plus ~420 limbs de 15 bits ; 600 laisse une marge.
```

**Bloc à insérer à la place**

```ada
      --
      -- Syntaxe acceptee (LRM 2.4, 14.3.8) : litteral decimal ou base
      -- (BASE#CHIFFRES[.CHIFFRES]#[EXPOSANT], BASE de 2 a 16, '#' ou
      -- son remplacant ':' -- LRM 2.10), chiffres etendus A..F ou
      -- a..f, soulignes isoles entre deux chiffres, E ou e. Dans un
      -- litteral base, l'exposant est une puissance de la BASE.
      -- Le traitement exact ci-dessous est ecrit pour une base RADIX
      -- quelconque : 10 pour un litteral decimal.
      ------------------------------------------------------------------

      BASE : constant INTEGER := 32768;       -- 2**15

      -- STATIQUE (nombre nomme) : le composant D du record BIG est
      -- ainsi contraint statiquement -- offsets record statiques.
      --
      -- Dimensionnement, au pire cas passant les gardes DEC_TOP
      -- (R = RADIX, L = LOG2_R = partie entiere de log2 R) :
      --   SIG <= R**SIG_DIGITS_MAX                     <= 3200 bits
      --   A   <= max( SIG, R**(1 + 1024/L) )           <= 3200 bits
      --   B   <= R**(SIG_DIGITS_MAX + 1075/L)          <= 4530 bits
      --   decalages 2**K de la localisation de E       <= 4600 bits
      -- soit au plus ~310 limbs de 15 bits ; 600 laisse une marge.
```

### FLOAT_IO.GET (FROM : STRING) — déclarations : RADIX, LOG2_R, BASED, DELIM, SCAN, BASE_VAL

**Ancre**

```ada
      EXP_HUGE        : BOOLEAN := FALSE;

      -- Si l'exposant depasse largement la longueur de la chaine,
      -- aucun nombre de chiffres de la mantisse ne peut le compenser.
      EXP_LIMIT       : constant INTEGER := FROM'LENGTH + 4096;

      DIG             : INTEGER;

```

**Bloc à insérer après l'ancre**

```ada
      -- Base du litteral : 10, ou BASE d'un litteral base. LOG2_R est
      -- la partie entiere de log2 RADIX (gardes DEC_TOP).
      RADIX           : INTEGER := 10;
      LOG2_R          : INTEGER := 3;
      BASED           : BOOLEAN := FALSE;
      DELIM           : CHARACTER := '#';
      SCAN            : INTEGER;
      BASE_VAL        : INTEGER := 0;

```

### FLOAT_IO.GET (FROM : STRING) — nouvelle fonction locale DIGIT_VALUE

**Ancre**

```ada

      Q               : LONG_INTEGER;

      TWO_P           : LONG_INTEGER;

      V               : NUM;

      ------------------------------------------------------------------
```

**Bloc à insérer après l'ancre**

```ada
      -- Valeur d'un chiffre etendu (LRM 2.4.2) ; 16 si C n'en est pas
      -- un. Un chiffre est valide dans la base RADIX si sa valeur est
      -- inferieure a RADIX.
      ------------------------------------------------------------------

      function DIGIT_VALUE ( C : CHARACTER ) return INTEGER
      is
      begin
        if C >= '0' and then C <= '9' then
          return CHARACTER'POS(C) - CHARACTER'POS('0');
        elsif C >= 'A' and then C <= 'F' then
          return CHARACTER'POS(C) - CHARACTER'POS('A') + 10;
        elsif C >= 'a' and then C <= 'f' then
          return CHARACTER'POS(C) - CHARACTER'POS('a') + 10;
        else
          return 16;
        end if;
      end DIGIT_VALUE;


      ------------------------------------------------------------------
```

### FLOAT_IO.GET (FROM : STRING) — ROUNDED_QUOTIENT : commentaire du bit sticky

**Ancre**

```ada
      -- exactement le round-to-nearest, ties-to-even.
      --
      -- Troncature a SIG_DIGITS_MAX chiffres : si STICKY, la valeur
      -- exacte est strictement au-dessus de la valeur tronquee, d'un
      -- ecart inferieur a une unite du dernier chiffre retenu ; comme
      -- SIG_DIGITS_MAX >= 768 (borne de Gay pour binary64), cet ecart
      -- ne peut pas faire franchir un demi-ulp binaire : seule
      -- l'egalite exacte C = 0 doit etre corrigee.
```

**Bloc à insérer après l'ancre**

```ada
      -- Pour une base puissance de 2, un point milieu s'ecrit en au
      -- plus 55 chiffres : meme conclusion. Pour les autres bases
      -- (3, 5 .. 7, 9, 11 .. 15), seul un litteral de plus de
      -- SIG_DIGITS_MAX chiffres significatifs pourrait etre mal arrondi.
```

### FLOAT_IO.GET (FROM : STRING) — corps : détection de la base, mantisse en base RADIX

**Ancre**

```ada
        elsif FROM(POS) = '+' then
          POS := POS + 1;
        end if;

      end if;


      ----------------------------------------------------------------
```

**Bloc à remplacer**

```ada
      -- Mantisse
      ----------------------------------------------------------------

      while POS <= FROM'LAST loop

        CH := FROM(POS);

        if CH >= '0' and then CH <= '9' then

          DIG := CHARACTER'POS(CH) - CHARACTER'POS('0');

          if SIG_COUNT < SIG_DIGITS_MAX then

            MUL_SMALL( SIG, 10 );
```

**Bloc à insérer à la place**

```ada
      -- Base eventuelle : numeral decimal (soulignes admis) suivi de
      -- '#' ou de ':'. BASE_VAL cesse de croitre au-dela de 16.
      ----------------------------------------------------------------

      SCAN := POS;

      while SCAN <= FROM'LAST loop

        CH := FROM(SCAN);

        if CH >= '0' and then CH <= '9' then

          if BASE_VAL <= 16 then
            BASE_VAL := BASE_VAL * 10 + DIGIT_VALUE( CH );
          end if;

          SCAN := SCAN + 1;

        elsif CH = '_'
          and then SCAN > POS
          and then SCAN < FROM'LAST
          and then DIGIT_VALUE( FROM(SCAN + 1) ) < 10
        then

          SCAN := SCAN + 1;

        else

          exit;

        end if;

      end loop;


      if SCAN > POS
        and then SCAN <= FROM'LAST
        and then ( FROM(SCAN) = '#' or else FROM(SCAN) = ':' )
      then

        if BASE_VAL >= 2 and then BASE_VAL <= 16 then

          BASED  := TRUE;
          RADIX  := BASE_VAL;
          DELIM  := FROM(SCAN);
          POS    := SCAN + 1;

          LOG2_R := 0;
          DIG    := RADIX;

          while DIG >= 2 loop
            LOG2_R := LOG2_R + 1;
            DIG    := DIG / 2;
          end loop;

        elsif FROM(SCAN) = '#' then

          -- Litteral base de base illegale.

          raise DATA_ERROR;

        end if;

      end if;


      ----------------------------------------------------------------
      -- Mantisse
      ----------------------------------------------------------------

      while POS <= FROM'LAST loop

        CH  := FROM(POS);
        DIG := DIGIT_VALUE( CH );

        if DIG < RADIX then

          if SIG_COUNT < SIG_DIGITS_MAX then

            MUL_SMALL( SIG, RADIX );
```

### FLOAT_IO.GET (FROM : STRING) — corps : chiffre au-delà de la capacité (commentaire)

**Ancre**

```ada

            if POINT_SEEN then
              FRAC_COUNT := FRAC_COUNT + 1;
            end if;

          else

            -- Chiffre au-dela de la capacite : il ne modifie ni SIG
```

**Bloc à remplacer**

```ada
            -- ni FRAC_COUNT. Avant le point il vaut un facteur 10 ;
```

**Bloc à insérer à la place**

```ada
            -- ni FRAC_COUNT. Avant le point il vaut un facteur RADIX ;
```

### FLOAT_IO.GET (FROM : STRING) — corps : souligné isolé, fin de mantisse, délimiteur fermant

**Ancre**

```ada

          end if;

          HAVE_DIGIT := TRUE;

          LAST := POS;
          POS  := POS + 1;

```

**Bloc à remplacer**

```ada
        elsif CH = '.' and then not POINT_SEEN then

          POINT_SEEN := TRUE;

          LAST := POS;
          POS  := POS + 1;


        elsif CH = 'E' or else CH = 'e' then

          exit;


        else

          exit;

        end if;

      end loop;


      if not HAVE_DIGIT then
        raise DATA_ERROR;
      end if;


      ----------------------------------------------------------------
```

**Bloc à insérer à la place**

```ada
        elsif CH = '_'
          and then POS > FROM'FIRST
          and then DIGIT_VALUE( FROM(POS - 1) ) < RADIX
          and then POS < FROM'LAST
          and then DIGIT_VALUE( FROM(POS + 1) ) < RADIX
        then

          -- Souligne isole entre deux chiffres : sans valeur.

          POS := POS + 1;

        elsif CH = '.' and then not POINT_SEEN then

          POINT_SEEN := TRUE;

          LAST := POS;
          POS  := POS + 1;

        else

          -- Fin de mantisse ('E', delimiteur de base, autre).

          exit;

        end if;

      end loop;


      if not HAVE_DIGIT then
        raise DATA_ERROR;
      end if;


      ----------------------------------------------------------------
      -- Delimiteur fermant d'un litteral base : le meme qu'a
      -- l'ouverture.
      ----------------------------------------------------------------

      if BASED then

        if POS > FROM'LAST or else FROM(POS) /= DELIM then
          raise DATA_ERROR;
        end if;

        LAST := POS;
        POS  := POS + 1;

      end if;


      ----------------------------------------------------------------
```

### FLOAT_IO.GET (FROM : STRING) — corps : soulignés dans l'exposant

**Ancre**

```ada

        end if;


        while POS <= FROM'LAST loop

          CH := FROM(POS);

```

**Bloc à insérer après l'ancre**

```ada
          -- Souligne isole entre deux chiffres de l'exposant.

          if CH = '_'
            and then EXP_DIGIT
            and then POS < FROM'LAST
            and then DIGIT_VALUE( FROM(POS + 1) ) < 10
          then
            POS := POS + 1;
            CH  := FROM(POS);
          end if;

```

### FLOAT_IO.GET (FROM : STRING) — corps : valeur exacte, gardes DEC_TOP à l'échelle de la base

**Ancre**

```ada
        else
          raise DATA_ERROR;
        end if;

      end if;


      ----------------------------------------------------------------
```

**Bloc à remplacer**

```ada
      -- Valeur decimale exacte :
      --
      --   SIG * 10**DEC_EXP
      ----------------------------------------------------------------

      if EXP_NEG then
        DEC_EXP := -EXP_ABS - FRAC_COUNT + DROPPED;
      else
        DEC_EXP :=  EXP_ABS - FRAC_COUNT + DROPPED;
      end if;


      ----------------------------------------------------------------
      -- Ordre de grandeur decimal.
      --
      -- Ce test est volontairement tres conservateur. Il evite
      -- seulement de construire des BIG absurdes.
      ----------------------------------------------------------------

      DEC_TOP := SIG_COUNT + DEC_EXP - 1;

      if DEC_TOP > MAX_NORMAL_E + 1 then
        raise DATA_ERROR;
      end if;

      if DEC_TOP < MIN_SUB_E - 1 then
```

**Bloc à insérer à la place**

```ada
      -- Valeur exacte (DEC_EXP est un exposant de la base RADIX) :
      --
      --   SIG * RADIX**DEC_EXP
      ----------------------------------------------------------------

      if EXP_NEG then
        DEC_EXP := -EXP_ABS - FRAC_COUNT + DROPPED;
      else
        DEC_EXP :=  EXP_ABS - FRAC_COUNT + DROPPED;
      end if;


      ----------------------------------------------------------------
      -- Ordre de grandeur dans la base RADIX :
      --
      --   RADIX**DEC_TOP <= |x| < RADIX**(DEC_TOP+1)
      --
      -- et 2**LOG2_R <= RADIX, d'ou, pour les puissances de 2 :
      --   DEC_TOP >= 0     : |x| >= 2**(LOG2_R*DEC_TOP)
      --   DEC_TOP + 1 <= 0 : |x| <  2**(LOG2_R*(DEC_TOP+1))
      --
      -- Ces tests sont volontairement conservateurs. Ils evitent
      -- seulement de construire des BIG absurdes.
      ----------------------------------------------------------------

      DEC_TOP := SIG_COUNT + DEC_EXP - 1;

      if LOG2_R * DEC_TOP > MAX_NORMAL_E + 1 then
        raise DATA_ERROR;
      end if;

      -- |x| < 2**(MIN_SUB_E-1) : moins d'un demi plus petit subnormal.

      if LOG2_R * ( DEC_TOP + 1 ) < MIN_SUB_E then
```

### FLOAT_IO.GET (FROM : STRING) — corps : construction de A/B en base RADIX

**Ancre**

```ada
      ----------------------------------------------------------------

      A := SIG;
      SET_ONE( B );

      if DEC_EXP > 0 then

        for I in 1 .. DEC_EXP loop
```

**Bloc à remplacer**

```ada
          MUL_SMALL( A, 10 );
        end loop;

      elsif DEC_EXP < 0 then

        for I in 1 .. -DEC_EXP loop
          MUL_SMALL( B, 10 );
```

**Bloc à insérer à la place**

```ada
          MUL_SMALL( A, RADIX );
        end loop;

      elsif DEC_EXP < 0 then

        for I in 1 .. -DEC_EXP loop
          MUL_SMALL( B, RADIX );
```


## `target_code-lex.adb`

### CLASSIFY — littéral entier : cumul négatif (LONG_INTEGER'FIRST)

**Ancre**

```ada
        end if;

        while  I <= B  loop
	if  LINE( I ) not in '0' .. '9'  then
	  FAULT( "litteral entier mal forme" );
	end if;
```

**Bloc à remplacer**

```ada
	V := V * 10 + LONG_INTEGER( CHARACTER'POS( LINE( I ) ) - CHARACTER'POS( '0' ) );
	I := I + 1;
        end loop;

        if  NEG  then
```

**Bloc à insérer à la place**

```ada
	V := V * 10 - LONG_INTEGER( CHARACTER'POS( LINE( I ) ) - CHARACTER'POS( '0' ) );		--| cumul NEGATIF : -2**63 representable,
	I := I + 1;											--| +2**63 non (LONG_INTEGER'FIRST emis
        end loop;											--| en -09223372036854775808)

        if  not NEG  then
```

