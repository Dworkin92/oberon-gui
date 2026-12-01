# oberon-gui

Providing a graphical user interface to the Oberon compiler, **written in Oberon itself**.

## Architecture

```
┌──────────────────────────────────────┐
│  User program (pure Oberon)          │
│  IMPORT GUI;                         │
│  IF GUI.Button("Compile") THEN ...   │
├──────────────────────────────────────┤
│  src/GUI.Mod  (pure Oberon, FFI)     │  ← like Sqlite.Mod: LOADLIB/SYMBOL/CALLC
├──────────────────────────────────────┤
│  build/bin/oberon_gui.dll (C glue)   │  ← encapsulates SDL2 + Nuklear
├──────────────────────────────────────┤
│  SDL2.dll + Nuklear (portable C)     │  ← Windows / Linux / macOS
└──────────────────────────────────────┘
```

The GUI is **created by Oberon code**, not by an external tool. The C layer
is only a thin bridge exposing a callback-free, polling-based API compatible
with Oberon's FFI limitations (no C→Oberon callbacks).

## Layout

```
├── src/          C glue (oberon_gui.c) + Oberon binding (GUI.Mod)
├── examples/     Oberon programs using GUI (HelloGUI.Mod)
├── build/
│   ├── bin/      oberon_gui.dll, SDL2.dll, compiled .obc
│   ├── lib/      GUI.Mod, GUI.obc (distribution)
│   └── include/  headers if any
└── docs/         BUILD.md, DEPENDENCIES.md, INSTALL_OBERON.md, OC.Mod, VM.Mod
```

`OBERON_HOME` points to the Oberon installation (`C:\Local\Tools\oberon`);
nothing of Oberon is copied into this repo.

## Quick start

```bash
./run.sh        # sets OBERON_HOME/PATH/OBERON_PATH, builds if needed, runs HelloGUI
```

## Dependencies & build

See [docs/DEPENDENCIES.md](docs/DEPENDENCIES.md) and [docs/BUILD.md](docs/BUILD.md).
