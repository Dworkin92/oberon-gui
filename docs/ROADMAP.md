# Roadmap — état au 01/12/2026 (projet temporairement suspendu)

## Livré et fonctionnel

- `src/oberon_gui.c` → `build/bin/oberon_gui.dll` : glue C SDL2+Nuklear, 20 fonctions `OG_*`, API polling sans callback (compatible FFI Oberon)
- `src/GUI.Mod` → `build/lib/GUI.obc` : binding pur Oberon (pattern `Sqlite.Mod`), out-params via `SYSTEM.ADR`
- Widgets OK : Button, Label, LabelColored, Checkbox, SliderInt, Progress (draggable), EditString (mono-ligne), Combo
- `examples/HelloGUI.Mod` + `./run.sh` : démo qui compile et tourne
- Distribution sans chemin en dur : `build/bin` dans le `PATH`, `build/lib` dans `OBERON_PATH`

## En attente — décision du 01/12 : faire évoluer OBERON d'abord

Avant d'ajouter `OG_Run` (lancer un process depuis la GUI), préférer :

1. **Contrôle de processus dans le langage Oberon** lui-même :
   module `Process.Mod` ou builtins `SYSTEM.*` (à côté de `ADR`/`GET`/`PUT`) :
   spawn, wait, exit code, pipes stdout/stderr
2. Puis éventuellement : **coroutines**, **mémoire partagée entre co-processes**, **sémaphores**
3. Ensuite seulement : `GUI.Run(cmd, VAR outBuf)` dans la glue, qui s'appuiera sur ces primitives

## Éditeur de code (quand le projet reprend)

- `GUI.TextEdit` multiligne basé sur `nk_edit_string` + `NK_EDIT_MULTILINE`/`NK_EDIT_BOX`
- **Coloration syntaxique Oberon** : Nuklear ne la fait pas nativement → surcharger le rendu de l'edit (tokenizer Oberon côté Oberon, couleurs par token)
- Console intégrée : `nk_group_scrolled_begin` pour afficher erreurs `obc` / sortie `obvm`

## Architecture cible IDE

```
OberonIDE.Mod (pur Oberon)
  éditeur (TextEdit + coloration) + boutons Compiler/Lancer + console
GUI.Mod  += TextEdit, Log, Menu, ...
Process.Mod (dans oberon, à créer) → spawn obc/obvm, capture sortie
```
