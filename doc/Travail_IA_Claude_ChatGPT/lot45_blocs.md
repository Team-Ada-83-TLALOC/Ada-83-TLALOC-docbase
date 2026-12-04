# Lot 45 — Small d'un delta puissance de 2 (LRM 3.5.9(5))

Deux fichiers changent : `src/sem_phase/idl-sem_phase-def_walk.adb` (frontal, une ligne) et
`src/expander/expander-expressions.adb` (une condition). Le patch `lot45.patch` s'applique sur l'état du lot 44
(`patch -p1`). Nouveau témoin : `smallp1`.

## Ce qui change

1. **Frontal, `COMPUTE_IMPL_SMALL`.**
   - Le small est désormais la plus grande puissance de 2 **non supérieure** au delta (LRM 3.5.9(5)), comme
     l'annonçait déjà le commentaire.
   - Avant, la boucle s'arrêtait sur `ACCURACY <= 2·SMALL`, donc le small était strictement inférieur au delta :
     `DELTA 2.0` donnait 1.0 et `DELTA 2.0**(-4)` donnait 2⁻⁵.
   - Effets :
     - `T'SMALL` était faux pour ces types ;
     - un type de mantisse maximale (`DELTA 2.0 RANGE ±2**64`, c35902d) sortait de 64 bits ;
     - les représentations étaient deux fois trop fines.
   - Seuls les deltas puissances de 2 changent ; un delta 0.1 garde le small 0.0625.
2. **Expanseur, `CODE_FOLDED_ATTRIBUTE`.**
   - Un attribut réel plié dans un contexte `universal_real` (`D2'SMALL /= 2.0`) levait PROGRAM_ERROR (« contexte non
     traité »).
   - Il est maintenant codé en flottant, comme toute expression `universal_real`. Seul du code qui plantait change.
   - Je l'ai vu en écrivant `smallp1`.

## Résultats

- T1m : 929 → **933**, T2 : 929 → **933**. 0 perdu ; mêmes verdicts sur les deux.
  - Gagnés : c35902a, c35902d, c35903a, cd1009l.
- Changements de catégorie, d'échec à échec :
  - c45331a et c45331d ne plantent plus à la compilation et échouent (`F'SMALL` d'un **sous-type** à contrainte de
    delta ; voir la passation) ;
  - c35902b atteint un TROU explicite ;
  - c64103a passe d'une exception inattendue à SIGFPE. La conversion de `COARSE_FIXED` vers `FINE_FIXED` déborde ;
    avant le lot, les deux smalls étaient ramenés à 2⁻⁶³, donc égaux, et la conversion était l'identité. Le
    débordement à l'exécution relève de la question [Q4].
- Les 80 témoins passent avec T1 et avec T2 (`smallp1` compris ; il plante au lot 44).
- Point fixe T2 = T3 : 9 105 088 octets.

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `src/expander/expander-expressions.adb`

### CODE_FOLDED_ATTRIBUTE : attribut réel plié en contexte universal_real

**Ancre**

```ada
      elsif  EXP_TYPE /= TREE_VOID  and then  EXP_TYPE.TY = DN_FIXED  then					-- rationnel, contexte fixed
        CODE_STATIC_FIXED_VALUE( VAL, EXP_TYPE );

```

**Bloc à remplacer**

```ada
      elsif  EXP_TYPE /= TREE_VOID  and then  EXP_TYPE.TY = DN_FLOAT  then					-- rationnel, contexte FLOTTANT
	-- A83041C : FLT := D'DELTA -- l'attribut fixed consomme en flottant.
	-- Meme idiome que CODE_SMALL (rationnel -> LONG_FLOAT -> LIF).
        declare
```

**Bloc à insérer à la place**

```ada
      elsif  EXP_TYPE /= TREE_VOID  and then  ( EXP_TYPE.TY = DN_FLOAT  or else  EXP_TYPE.TY = DN_UNIVERSAL_REAL )  then	-- rationnel, contexte FLOTTANT ou universel
	--| lot 45 : contexte universal_real (T'SMALL /= 2.0), code en flottant comme toute
	--| expression universal_real ; levait PROGRAM_ERROR (contexte non traite).
	-- A83041C : FLT := D'DELTA -- l'attribut fixed consomme en flottant.
	-- Meme idiome que CODE_SMALL (rationnel -> LONG_FLOAT -> LIF).
        declare
```


## `src/sem_phase/idl-sem_phase-def_walk.adb` (frontal, fichier en CRLF)

### EVAL_TYPE_DEF (définition de type fixe), COMPUTE_IMPL_SMALL

**Ancre**

```ada
	TYPE_IMPL_SMALL := U_REAL( U_VAL( 1 ) , POWER_MAX_MANTISSA );
	loop
	  TEST_SMALL := U_VAL( 2 ) * TYPE_IMPL_SMALL;
```

**Bloc à remplacer**

```ada
	  exit when  ACCURACY <= TEST_SMALL;
```

**Bloc à insérer à la place**

```ada
	  exit when  not ( TEST_SMALL <= ACCURACY );							-- LOT 45 : SMALL <= DELTA (LRM 3.5.9(5)), EGAL SI PUISSANCE DE 2
```

