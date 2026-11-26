# Lot 13 — contrôle des paramètres in : premier sous-type d'un type à intervalle propre

Forme : ancre (texte inchangé qui précède), bloc à remplacer, bloc à insérer ; tabulations du source.
Ordre : de haut en bas dans chaque fichier (les numéros de ligne bougent, d'où les ancres).


## `expander-expressions.adb`

### CODE_RANGE_CHECK — élision réservée aux sous-types vraiment anonymes

**Ancre**

```ada
    -- declaration d'objet. XD_SOURCE_NAME remonte au TYPE DE BASE : le check
    -- chargerait les bornes du bloc du base (pour les predefinies : bloc de
    -- STANDARD JAMAIS ELABORE -> faux positif deterministe). Le controle contre
    -- les bornes du base serait vide de toute facon : ELISION par comparaison des
    -- NOEUDS de nom. La contrainte anonyme reste NON CONTROLEE : dette consignee
    -- (NOTE_MODELE_CHECKS, restrictions).
```

**Bloc à remplacer**

```ada
    if  D( XD_SOURCE_NAME, TYPE_SPEC )
      = D( XD_SOURCE_NAME, D( SM_BASE_TYPE, TYPE_SPEC ) )  then
```

**Bloc à insérer à la place**

```ada
    -- Le PREMIER sous-type d'un type a intervalle propre (TYPE INT IS RANGE 1 .. 100)
    -- partage son XD_SOURCE_NAME avec sa base anonyme, mais il EST le sous-type
    -- designe par ce nom (SM_TYPE_SPEC du nom) : bornes _INT.FST/LST elaborees,
    -- controle du. Seul le sous-type vraiment anonyme est elide.
    if  D( XD_SOURCE_NAME, TYPE_SPEC )
      = D( XD_SOURCE_NAME, D( SM_BASE_TYPE, TYPE_SPEC ) )
      and then  ( D( XD_SOURCE_NAME, TYPE_SPEC ).TY not in CLASS_TYPE_NAME
		or else  D( SM_TYPE_SPEC, D( XD_SOURCE_NAME, TYPE_SPEC ) ) /= TYPE_SPEC )
    then
```

