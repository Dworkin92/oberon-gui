# Dépendances et distribution des librairies

Le module `GUI.Mod` charge à l'exécution une DLL glue (`oberon_gui.dll`),
elle-même dépendante de **SDL2.dll**. Aucun chemin en dur n'est utilisé :
les librairies sont résolues par le mécanisme standard de chargement dynamique
de l'OS (répertoire de l'exécutable, puis `PATH`).

## Règle de distribution

Placer les DLL suivantes dans le répertoire **`%OBERON_HOME%\lib`**
(qui doit figurer dans le `PATH`, voir `INSTALL_OBERON.md` §3) :

| Fichier | Source | Rôle |
|---|---|---|
| `SDL2.dll` | `C:\Local\Tools\SDL2\bin\SDL2.dll` | fenêtre, événements, rendu |
| `oberon_gui.dll` | compilée depuis `src/oberon_gui.c` (voir `docs/BUILD.md`) | glue entre le FFI Oberon et SDL2+Nuklear |

> Alternative : placer ces DLL **à côté de l'exécutable** Oberon
> (`obvm.exe` ou binaire natif) — le répertoire de l'exe est exploré en premier.

## Pourquoi pas de chemin en dur ?

- Portabilité Windows / Linux / macOS : chaque OS a son propre mécanisme
  de recherche de librairies (`PATH`, `LD_LIBRARY_PATH`, `DYLD_LIBRARY_PATH`).
- L'utilisateur peut mettre à jour SDL2 sans recompiler quoi que ce soit.
- Cohérent avec le fonctionnement existant de `Sqlite.Mod` / `sqlite3.dll`.

## Vérification rapide

Depuis un terminal où `%OBERON_HOME%\lib` est dans le `PATH` :

```bat
where SDL2.dll
```

doit retourner `C:\Local\Tools\oberon\lib\SDL2.dll`.
