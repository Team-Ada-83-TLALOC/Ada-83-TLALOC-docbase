# Scripts du quickstart — ajout du 9 décembre 2026 (compilation croisée)

*Complément de `claude/outils/scripts_doc_quickstart.md`. Après les corrections de TARGET_CODE (`FAS_EXT` : `.ARM64LFAS`, `.RISCV64LFAS` ; `LEXCMP` riscv64 : un seul `E_PUSH_RAX`), commit `9e194ac`, le guide a reçu une étape 8 « Build for another processor ». Toutes les sessions ont été rejouées sur ce commit.*

## `capture.sh` : à ajouter à la fin

```bash
# 9 other processors
printf 'PROJECT /home/ada/hello\nMAKE /TARGET_CPU=ARM64 HELLO\nMAKE /TARGET_CPU=RISCV64 HELLO\nEXIT\n' > $CAP/s9.in; ses s9
(cd /home/ada/hello; file ADA__LIB/HELLO.arm64exe ADA__LIB/HELLO.riscv64exe > $CAP/s9.file 2>&1)
```

## `build.py` : modifications

1. Couverture : `(commit b834a12)` devient `(commit 9e194ac)`.
2. Avant la ligne `A('<div class="pb fret"></div><h2 class="plain">The orders on one page</h2>')`, insérer :

```python
A(step('Build for another processor'))
A('<p>TLALOC on your PC can also write programs for 64-bit ARM (AArch64) and 64-bit RISC-V machines running Linux. Add <code>/TARGET_CPU=ARM64</code> or <code>/TARGET_CPU=RISCV64</code> to <code>MAKE</code>. '
  'Nothing is compiled again: the compiled units are the same for all processors, only the last step changes.</p>')
A(term(sh('./TLALOC.x86exe') + '<b>PROMPT</b>\n' + session('s9', start=False)))
A('<p>The programs are next to the x86-64 one, as <code>HELLO.arm64exe</code> and <code>HELLO.riscv64exe</code>. Copy the file to the ARM or RISC-V machine and run it there.</p>')
A(term(sh('cd ~/hello') + sh('file ADA__LIB/HELLO.arm64exe ADA__LIB/HELLO.riscv64exe') + out(rd('s9.file'))))
```

3. Aide-mémoire, ligne `MAKE unit` : ajouter après « stops before writing the executable. » la phrase
   `<code>/TARGET_CPU=ARM64</code> or <code>RISCV64</code> builds for another processor.`
4. « Where to go next » : retirer « and the other target processors ».

## Non vérifié

Les exécutables ARM64 et RISC-V produits dans la session n'ont pas été exécutés (pas d'émulateur) ; seule leur nature ELF est contrôlée par `file`.
