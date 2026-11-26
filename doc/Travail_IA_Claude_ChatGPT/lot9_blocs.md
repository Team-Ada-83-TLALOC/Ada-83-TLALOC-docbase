# Lot 9 — constantes différées : CD_LEVEL recopié sur la déclaration visible (SM_FIRST), pour toutes les sortes de type

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations.adb`

### CODE_VC_NAME.COMPILE_RECORD_VAR — retrait de la recopie propre aux records

**Ancre**

```ada

        PUT( tab & "LVA" & tab & LVL_STR & ", " );
        REGIONS_PATH( TYPE_NAME );
        PUT_LINE( TYPE_NAME_STR & ".SIZ__" );
        PUT_LINE( tab & "SA" & tab & LVL_STR & ", " & VC_STR & "__u" );

```

**Bloc à remplacer**

```ada
        DI( CD_LEVEL, VC_NAME, INTEGER( LVL ) );

        if  VC_NAME.TY = DN_CONSTANT_ID  and then  D( SM_FIRST, VC_NAME ) /= VC_NAME  then			-- Cas de differe
	DI( CD_LEVEL, D( SM_FIRST, VC_NAME ), INTEGER( LVL ) );
        end if;
        DB( CD_COMPILED,  VC_NAME, TRUE );
```

**Bloc à insérer à la place**

```ada
        DI( CD_LEVEL, VC_NAME, INTEGER( LVL ) );									--| constante differee : recopie sur SM_FIRST
        DB( CD_COMPILED,  VC_NAME, TRUE );										--| a la fin de CODE_VC_NAME (toutes sortes)
```

### CODE_VC_NAME — recopie centrale après le choix de la sorte de type

**Ancre**

```ada
      when DN_CONSTRAINED_ARRAY
	| DN_ARRAY		=> COMPILE_ARRAY_VAR(		VC_NAME, TYPE_SPEC );
      when others =>
        PUT_LINE( "; ERREUR CODE_VC_NAME, TYPE_SPEC.TY = " & NODE_NAME'IMAGE( TYPE_SPEC.TY ) );
        raise PROGRAM_ERROR;
      end case;
```

**Bloc à insérer après l'ancre**

```ada

      if  VC_NAME.TY = DN_CONSTANT_ID  and then  D( SM_FIRST, VC_NAME ) /= VC_NAME  then				--| constante DIFFEREE (LRM 7.4.3) : les usages
        DI( CD_LEVEL, D( SM_FIRST, VC_NAME ), DI( CD_LEVEL, VC_NAME ) );						--| designent la declaration de la partie
        DB( CD_COMPILED, D( SM_FIRST, VC_NAME ), TRUE );							--| visible (SM_FIRST de la declaration
      end if;													--| complete) : meme niveau, meme nom
```

