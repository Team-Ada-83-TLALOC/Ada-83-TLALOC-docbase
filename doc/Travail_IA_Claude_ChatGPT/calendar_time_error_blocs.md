# CALENDAR : TIME_ERROR (c96005d, c96005e, c96007a)

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `bin/calendar.adb`

### constantes, nouvelle fonction `CHECKED`

**Ancre**

```ada
  DAYS_1900	:constant LONG_INTEGER	:= 693_901;						-- Décalage en jours : 1900-01-01 depuis l'epoch Hinnant (0000-03-01)
  SECONDS_PER_DAY	:constant LONG_INTEGER	:= 86_400;
  NS_PER_SEC	:constant LONG_INTEGER	:= 1_000_000_000;
```

**Bloc à insérer après l'ancre**

```ada
  FIRST_SECOND	:constant LONG_INTEGER	:= 365 * SECONDS_PER_DAY;					-- 1901-01-01 00:00:00 (1900 n'est pas bissextile)
  END_SECOND	:constant LONG_INTEGER	:= 73_049 * SECONDS_PER_DAY;					-- 2100-01-01 00:00:00 : 200 ans, dont 49 bissextiles (1904 .. 2096)


			-------
  function		CHECKED		( T :DURATION )			return TIME			-- LRM 9.6 : TIME_ERROR si l'année du résultat sort de YEAR_NUMBER
  is			-------
  begin
    if  T < DURATION( FIRST_SECOND )  or else  T >= DURATION( END_SECOND )  then
      raise TIME_ERROR;
    end if;
    return  TIME( T );

  end	CHECKED;
	-------
```

### `TIME_OF`

**Ancre**

```ada
    DAYS_FROM_HINNANT	: LONG_INTEGER
			  := DAYS_FROM_CIVIL( LONG_INTEGER( YEAR ), LONG_INTEGER( MONTH ), LONG_INTEGER( DAY ) );
    DAYS_FROM_1900_LOCAL	: LONG_INTEGER	:= DAYS_FROM_HINNANT - DAYS_1900;
```

**Bloc à remplacer**

```ada

  begin
    return TIME( DAYS_FROM_1900_LOCAL * SECONDS_PER_DAY ) + SECONDS;
```

**Bloc à insérer à la place**

```ada
    DAYS_IN_MONTH		: DAY_NUMBER	:= 31;

  begin
    if  MONTH = 4  or  MONTH = 6  or  MONTH = 9  or  MONTH = 11  then
      DAYS_IN_MONTH := 30;
    elsif  MONTH = 2  then
      if  YEAR mod 4 = 0  then									-- suffit de 1901 à 2099 (2000 est bissextile)
        DAYS_IN_MONTH := 29;
      else
        DAYS_IN_MONTH := 28;
      end if;
    end if;
    if  DAY > DAYS_IN_MONTH  then									-- LRM 9.6 : les paramètres ne forment pas une date
      raise TIME_ERROR;
    end if;
    return  CHECKED( DURATION( DAYS_FROM_1900_LOCAL * SECONDS_PER_DAY ) + SECONDS );			-- 2099-12-31 à 86_400.0 s : année 2100, TIME_ERROR
```

### `"+" ( TIME, DURATION )`

**Ancre**

```ada
  function		"+"		( LEFT :TIME; RIGHT :DURATION )	return TIME
  is			---
  begin
```

**Bloc à remplacer**

```ada
    return  TIME( DURATION( LEFT ) + RIGHT );
```

**Bloc à insérer à la place**

```ada
    return  CHECKED( DURATION( LEFT ) + RIGHT );

  exception
    when CONSTRAINT_ERROR | NUMERIC_ERROR =>								-- débordement de DURATION
      raise TIME_ERROR;
```

### `"+" ( DURATION, TIME )`

**Ancre**

```ada
  function		"+"		( LEFT :DURATION; RIGHT :TIME )	return TIME
  is			---
  begin
```

**Bloc à remplacer**

```ada
    return  TIME( LEFT + DURATION( RIGHT ) );
```

**Bloc à insérer à la place**

```ada
    return  CHECKED( LEFT + DURATION( RIGHT ) );

  exception
    when CONSTRAINT_ERROR | NUMERIC_ERROR =>								-- débordement de DURATION
      raise TIME_ERROR;
```

### `"-" ( TIME, DURATION )`

**Ancre**

```ada
  function		"-"		( LEFT :TIME; RIGHT :DURATION )	return TIME
  is			---
  begin
```

**Bloc à remplacer**

```ada
    return  TIME( DURATION( LEFT ) - RIGHT );
```

**Bloc à insérer à la place**

```ada
    return  CHECKED( DURATION( LEFT ) - RIGHT );

  exception
    when CONSTRAINT_ERROR | NUMERIC_ERROR =>								-- débordement de DURATION
      raise TIME_ERROR;
```

### `"-" ( TIME, TIME )`

**Ancre**

```ada
  begin
    return  DURATION( LEFT ) - DURATION( RIGHT );

```

**Bloc à insérer après l'ancre**

```ada
  exception
    when CONSTRAINT_ERROR | NUMERIC_ERROR =>								-- débordement de DURATION
      raise TIME_ERROR;

```


## `tests_TLALOC/calendrier1.ada`

### fichier nouveau

**Ancre**

```ada
(rien)
```

**Bloc à insérer après l'ancre**

```ada
-- calendrier1.ada : CALENDAR leve TIME_ERROR (LRM 9.6) ; les dates limites restent admises.
-- 1. TIME_OF : jour hors du mois, annee bissextile ou non
-- 2. TIME_OF, "+", "-" : annee du resultat hors de 1901 .. 2099
-- 3. debordement de DURATION : TIME_ERROR et non CONSTRAINT_ERROR
-- 4. les bornes : 1901-01-01 0.0, 2099-12-31 86_399.0, SPLIT les redonne
with REPORT, CALENDAR;
use  REPORT, CALENDAR;
procedure CALENDRIER1 is

  T, U	: TIME;
  D	: DURATION;
  Y	: YEAR_NUMBER;
  M	: MONTH_NUMBER;
  J	: DAY_NUMBER;
  S	: DAY_DURATION;

  procedure REFUS ( AN, MOIS, JOUR : INTEGER; SEC : DAY_DURATION := 0.0 ) is
  begin
    T := TIME_OF (AN, MOIS, JOUR, SEC);
    FAILED ("PAS DE TIME_ERROR :" & INTEGER'IMAGE (AN) & INTEGER'IMAGE (MOIS) & INTEGER'IMAGE (JOUR));
  exception
    when TIME_ERROR =>  null;
    when others     =>  FAILED ("AUTRE EXCEPTION :" & INTEGER'IMAGE (AN) & INTEGER'IMAGE (MOIS) & INTEGER'IMAGE (JOUR));
  end REFUS;

begin
  TEST ("CALENDRIER1", "CALENDAR : TIME_ERROR");

  -- 1. jour hors du mois
  REFUS (1984, 2, 30);
  REFUS (1983, 2, 29);
  REFUS (1984, 4, 31);
  REFUS (1984, 11, 31);
  T := TIME_OF (1984, 2, 29);
  T := TIME_OF (2000, 2, 29);
  T := TIME_OF (1984, 12, 31);

  -- 2. annee du resultat
  REFUS (2099, 12, 31, 86_400.0);
  begin
    T := TIME_OF (2099, 12, 31, 86_399.0);
    U := T + 10.5;
    FAILED ("2 : PAS DE TIME_ERROR, T + D");
  exception
    when TIME_ERROR =>  null;
  end;
  begin
    U := 10.5 + T;
    FAILED ("2 : PAS DE TIME_ERROR, D + T");
  exception
    when TIME_ERROR =>  null;
  end;
  begin
    T := TIME_OF (1901, 1, 1, 1.0);
    U := T - 10.5;
    FAILED ("2 : PAS DE TIME_ERROR, T - D");
  exception
    when TIME_ERROR =>  null;
  end;

  -- 3. debordement de DURATION
  begin
    T := TIME_OF (1984, 8, 13);
    U := (T + DURATION'LAST) + 1.0;
    FAILED ("3 : PAS DE TIME_ERROR, DURATION'LAST");
  exception
    when TIME_ERROR =>  null;
    when others     =>  FAILED ("3 : AUTRE EXCEPTION, DURATION'LAST");
  end;
  begin
    U := (T + DURATION'FIRST) - 1.0;
    FAILED ("3 : PAS DE TIME_ERROR, DURATION'FIRST");
  exception
    when TIME_ERROR =>  null;
    when others     =>  FAILED ("3 : AUTRE EXCEPTION, DURATION'FIRST");
  end;

  -- 4. les bornes
  T := TIME_OF (1901, 1, 1, 0.0);
  SPLIT (T, Y, M, J, S);
  if Y /= 1901 or M /= 1 or J /= 1 or S /= 0.0 then
    FAILED ("4 : 1901-01-01");
  end if;
  U := TIME_OF (2099, 12, 31, 86_399.0);
  SPLIT (U, Y, M, J, S);
  if Y /= 2099 or M /= 12 or J /= 31 or S /= 86_399.0 then
    FAILED ("4 : 2099-12-31");
  end if;
  D := U - T;
  if T + D /= U or U - D /= T or D < 86_400.0 * 365 * 198 then
    FAILED ("4 : DIFFERENCE DES BORNES");
  end if;
  if YEAR (CLOCK) < 2026 then
    FAILED ("4 : CLOCK");
  end if;

  RESULT;
end CALENDRIER1;
```

