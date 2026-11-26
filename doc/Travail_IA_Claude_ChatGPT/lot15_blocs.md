# Lot 15 — résultat des instances de fonctions génériques

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-declarations.adb`

### INSTANTIATION_SUBPROG_GENERIQUE — épilogue de l'enveloppe : rapatrier le résultat du modèle partagé (DROP de GFP si modèle sans paramètre)

**Ancre**

```ada
			--| concerne que les corps compiles depuis l'Ada (CODE_RETURN).
			--| Rien a rapatrier ici -- l'ex-"A VOIR" est elucide.
			--| AMENDEMENT C7 (01/08, oracle INSTF1) : la moitie PARTAGE de ce
			--| fossile ne tenait que si le prologue RELAIE le slot -- le LI 0
			--| d'origine donnait un slot nul au modele (segfault a son
			--| CODE_RETURN). Relais pose au prologue pour DN_ARRAY.
```

**Bloc à remplacer**

```ada
	    null;											--| INTENTIONNEL (cf. ci-dessus)
```

**Bloc à insérer à la place**

```ada
			--| AMENDEMENT (lot 15, temoin GEN1) : pour un resultat SCALAIRE
			--| ou d'ACCES d'un modele PARTAGE, le prologue pose LI 0 : le
			--| modele ecrit dans CE slot, laisse au sommet par son RTD
			--| prm_siz-8 -- il faut le rapatrier dans le result__ofs du
			--| wrapper, sinon la fonction instanciee rend 0.  Modele SANS
			--| parametre declare : son RTD est nu (NO_SUBP_PARAMS) et laisse
			--| aussi GFP au sommet -- DROP d'abord.  On ne touche pas a cet
			--| epilogue : CODE_RETURN d'un resultat TABLEAU ecrit a -8, soit
			--| dans le slot GFP, et compte sur ce RTD nu (ENUMERATION_IO).
	    declare
	      MODELE		: TREE		:= D( SM_DEFN, CODI.INSTANTIATION_MODEL_NAME );
	      RES_TYPE		: TREE		:= CODI.FULL_TYPE_VIEW( D( SM_TYPE_SPEC, D( SM_DEFN, D( AS_NAME, HEADER ) ) ) );
	    begin
	      if  not ( MODELE.TY = DN_GENERIC_ID
		    and then  PRINT_NAME( D( LX_SYMREP, MODELE ) ) = "UNCHECKED_CONVERSION" )
	        and then  ( RES_TYPE.TY in CLASS_SCALAR  or else  CODI.EST_ACCES( RES_TYPE ) )
	      then
	        if  IS_EMPTY( LIST( D( AS_PARAM_S, D( SM_SPEC, SOURCE_NAME ) ) ) )  then		--| modele SANS parametre declare : son
		PUT_LINE( tab & "DROP" );							--| RTD nu laisse GFP au-dessus du resultat
	        end if;
	        PUT( tab & 'S' & OPER_SIZ_CHAR( RES_TYPE ) & tab & LEVEL_NUM'IMAGE( CODI.CUR_LEVEL ) & ", -result__ofs" );
	        if  CODI.DEBUG  then PUT( tab50 & "; retour resultat du modele partage" ); end if;
	        NEW_LINE;
	      end if;
	    end;
```

