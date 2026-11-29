# oberon-gui

Providing a graphical user interface to the Oberon compiler, **written in Oberon itself**.

## Architecture

```
┌──────────────────────────────────────┐
│  User program (pure Oberon)          │
│  IMPORT GUI;                         │
│  IF GUI.Button("Compile") THEN ...   │
├──────────────────────────────────────┤
│  lib/GUI.Mod  (pure Oberon, FFI)     │  ← like Sqlite.Mod: LOADLIB/SYMBOL/CALLC
├──────────────────────────────────────┤
│  oberon_gui.dll  (thin C glue)       │  ← encapsulates SDL2 + Nuklear
├──────────────────────────────────────┤
│  SDL2.dll + Nuklear (portable C)     │  ← Windows / Linux / macOS
└──────────────────────────────────────┘
```

The GUI is **created by Oberon code**, not by an external tool. The C layer
is only a thin bridge exposing a callback-free, polling-based API compatible
with Oberon's FFI limitations (no C→Oberon callbacks).

## Layout

```
├── src/          C sources: oberon_gui.c (the glue DLL)
├── lib/          GUI.Mod (pure Oberon binding, installed to %OBERON_HOME%\lib)
├── docs/         DEPENDENCIES.md, BUILD.md, INSTALL_OBERON.md, OC.Mod, VM.Mod
└── examples/     Oberon programs using GUI
```

## Dependencies

See [docs/DEPENDENCIES.md](docs/DEPENDENCIES.md). In short: `SDL2.dll` and
`oberon_gui.dll` must be in `%OBERON_HOME%\lib` (which must be in `PATH`).

## Build

See [docs/BUILD.md](docs/BUILD.md).
