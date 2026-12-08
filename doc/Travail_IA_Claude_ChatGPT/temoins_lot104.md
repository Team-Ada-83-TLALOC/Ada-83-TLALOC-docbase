# Témoins du lot 104

*6 décembre 2026. Lot 104 : harnais élargi aux tests à lettre de section, nouvelle référence ; domaine d'un case sur un type privé.*

`tous_temoins.sh` : **192 / 202** avec T1 (`C=camp_104l`) et avec T2 (`C=camp_104lt2`). Aucun témoin n'est ajouté ni modifié.

Le défaut corrigé (c54a04a, `case` sur un objet d'un type privé complété par un sous-type discret) est couvert par le test ACVC lui-même, désormais lancé par le harnais élargi. Le témoin `legal102` exerce déjà les autres formes de `case` (sous-type statique, expression qualifiée, `OTHERS`).
