# Lot 103 : reprise après erreur de syntaxe, en vérification seule

*6 décembre 2026. Proposition de `conception_lot102.md` § 6, validée par l'utilisateur (« d'accord pour un système de reprise "vérification seule" sans toucher à la grammaire ; une reprise plus complète, à la manière d'Ada Minus (Delft, thèse de Van Katwijk), viendra peut-être plus tard »). Un seul fichier change : `src/par_phase/idl-par_phase.adb`.*

## 1. Bilan

| Verdict B (T1) | Lot 102 | Lot 103 |
|---|---|---|
| B_PASSED + B_PASSED_PLUS | 945 + 23 | **980 + 25** |
| B_ARRET_SYNTAXE | 61 | 38 |
| B_MANQUE | 189 | 175 |
| B_REFUS_OK | 0 | 0 |
| COMPIL_PLANTE, COMPIL_DELAI | 0 | 0 |
| Lignes `ERROR` manquées | 538 | 523 |
| Lignes jamais examinées (après une erreur de syntaxe) | 678 | **257** |

Transitions :
- 31 B_ARRET_SYNTAXE et 6 B_MANQUE deviennent B_PASSED ;
- 8 B_MANQUE deviennent B_ARRET_SYNTAXE : leurs lignes syntaxiques sont maintenant toutes trouvées, et seules restent celles que l'analyse sémantique, qui ne tourne pas après une erreur de syntaxe, aurait dû signaler ;
- 2 B_PASSED deviennent B_PASSED_PLUS (b67001i/k : une seconde erreur dans la même déclaration, sur une ligne de suite non marquée).

`compare_b.py` : critère tenu.

Les 37 tests gagnés : b22003b, b22004b, b22004c, b23004a, b23004b, b29001a, b32104a, b33201b, b33202b, b33203b, b35101a, b36002a, b37106a, b44001a, b45205a, b51001a, b53003a, b61005a, b64001b, b64006a, b67001h, b71001q, b71001w, b74003a, b91001h, b95001d, b95004a, b95063a, b95079a, bb1006b, bb3005a, bc1102a, bc1201a, bc2001d, bc3003a, bc3003b, bc3013a.

## 2. Principe

Rien ne change tant qu'il n'y a pas d'erreur. À la première erreur de syntaxe (action 0 des tables LALR), on entre en mode reprise :

1. **Plus d'arbre.** Les actions sémantiques (`BUILD_TREE`) sont sautées : on n'avance que le pointeur de table, de deux pas pour `G_INFIX` et `G_UNARY`, qui ont un opérande. Les lexèmes ne vont plus sur la pile sémantique, et les réductions n'y touchent plus. En fin de texte, l'arbre n'est pas sauvé : comme avant, une erreur de syntaxe interdit l'analyse sémantique.
2. **Synchronisation.** On saute les lexèmes jusqu'après un `;`, ou jusqu'à un mot clé de structure : `BEGIN`, `END`, `EXCEPTION`, `ELSE`, `ELSIF`, `WHEN` ou `PRIVATE`.
3. **Pile.** La pile d'états est remise à la **borne** : la copie prise quand a été déplacé le premier lexème de la construction fautive. Ce lexème suit `;`, `BEGIN`, `IS`, `THEN`, `ELSE`, `LOOP`, `DO`, `PRIVATE`, `DECLARE`, `RECORD`, `GENERIC` ou `=>`. La copie est nécessaire : avant de détecter l'erreur, l'analyseur LALR a pu faire des réductions par défaut qui ont dépilé la liste où elle est apparue. Exemple, bc1202e : un `SUBTYPE` dans une partie formelle générique fermait la partie formelle, et la reprise suivante se faisait au niveau des déclarations ordinaires, avec une erreur sur une ligne `-- OK`.
4. **Reprise.** On cherche, du haut de la pile vers le bas, un état qui a une action explicite (non erreur) pour le lexème courant (`ACCEPTE` ; une réduction par défaut ne compte pas). L'analyse reprend dans cet état. Si aucun ne convient, le lexème est sauté et l'on revient au point 2.
5. **Signalement.**
   - Une erreur est signalée si au moins trois lexèmes ont été déplacés depuis la reprise.
   - Ne sont pas signalés : la fin de texte, un `END` qui suit un `;`, le nom qui suit un `END`. Ce sont des cascades de l'imbrication perdue.
   - Une seconde erreur sur le lexème même de la reprise, sans déplacement entre les deux, fait sauter ce lexème : cela garantit la progression.

Les tables (`parse.bin`) et la grammaire ne changent pas. Le harnais B ne change pas non plus : les lignes manquées au-delà de la première erreur de syntaxe restent comptées « non examinées », puisque l'analyse sémantique n'a pas tourné.

## 3. Essai

```ada
PROCEDURE SYN1 IS
     A : INTEGER := 1__0;             -- ERREUR LEXICALE
     B : INTEGER;
     C : INTEGER := ;                 -- EXPRESSION MANQUANTE
     PROCEDURE P (X : INTEGER) IS
     BEGIN
          IF X > 0 THEN
               B := X
          END IF;                     -- ";" MANQUANT
          B := 2;
     END P;
BEGIN
     B := 3 +;                        -- OPERANDE MANQUANT
     P (B);
END SYN1;
```

Les quatre erreurs sont signalées (lignes 2, 4, 9, 13), aucune autre.

## 4. Cascades restantes

Au-delà de la première erreur de syntaxe, le harnais ne compte pas en B_PASSED_PLUS les erreurs sur des lignes non marquées. Elles ont été relevées à part : 12 lignes dans 7 tests (b25002b, b37301i, b97104c, bc1013a, bc2001b/c/e), aucune sur une ligne `-- OK`. Au premier essai, sans borne ni filtre des `END`, il y en avait 56 dans 47 tests (surtout le `END` final de l'unité, après une imbrication perdue).

## 5. Mise au point

1. **Premier essai** : reprise sur l'état le plus haut de la pile qui accepte le lexème.
   - b95079a et bc1202e passent en B_REFUS_OK : la reprise retombe dans l'expression fautive, `NULL` y étant un littéral accepté.
   - Trois plantages viennent de l'opérande de `G_INFIX`/`G_UNARY` lu comme une action (`PARSE_TABLE_ERROR`).
2. **Borne** posée au début de chaque construction : b95079a est corrigé, bc1202e reste refusé à tort (réductions par défaut).
3. **Copie de la pile à la borne** : bc1202e est corrigé, mais deux plantages apparaissent (b91001d/e : erreur sur le tout premier lexème, copie non initialisée), corrigés.
4. **Filtre des `END`.**
   - Une première forme taisait tout `END` après une reprise, et perdait b29001a (`TYPE END IS NEW INTEGER`).
   - La forme livrée ne tait que l'`END` qui suit un `;` et le nom qui suit un `END`.

## 6. Validation

Critère d'acceptation, avec T1 `T1_103f` (gnat) et T2 `T2_103f`, contre le lot 102 (`camp_102l`, `camp_102lt2`, `camp_102l_a`, `resultats_b_lot102.tsv`, point fixe 11 918 696).

| Contrôle | Résultat |
|---|---|
| Série C, T1 (`camp_103l`) | 1 614 / 1 614, 0 perdu |
| Série C, T2 (`camp_103lt2`) | 1 614 / 1 614, 0 perdu |
| Série A (`camp_103l_a`) | 94 / 99, 0 perdu |
| Série B (`camp_103f`, `--jobs 2`) | 980 + 25 justes, 0 plantage, 0 refus à tort ; `compare_b.py` : critère tenu |
| Série B, T2 (chapitres 2, 9, c : 411 tests) | mêmes verdicts que T1, sauf b25002b : meilleur avec T2 (lignes à caractères de contrôle comptées autrement par le `GET_LINE` de gnat) |
| Témoins | 192 / 202 avec T1 et avec T2 |
| Point fixe T2 = T3 | 11 932 336 octets (+13 640) |
| Deux compilateurs | `T_a` = T2t, `T_b` = T2t |
| fasmg `-p50` | 11 942 072 octets, 23 passes |

Aucun témoin nouveau : les témoins sont des programmes légaux, que la reprise ne concerne pas. L'essai du § 3 en tient lieu.

## 7. Suite

- **Harnais** (`conception_lot102.md` § 7) : 314 tests C et 154 tests B ne sont jamais lancés ; la décision reste à prendre.
- **Reprise plus complète.** Analyse sémantique des parties saines, et correction de l'erreur par insertion ou suppression de lexèmes (à la manière d'Ada Minus, Delft). Elle débloquerait les 257 lignes encore masquées, mais touche à la construction de l'arbre.
- **Série B.** 3.7.1, chapitre 10, 9.7.1, 7.4.2 ; 175 B_MANQUE.
