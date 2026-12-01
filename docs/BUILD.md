# Build de oberon-gui

## Layout

```
├── src/           sources : oberon_gui.c (glue C), GUI.Mod (binding Oberon)
├── examples/      programmes de demo
├── build/
│   ├── bin/       binaires + DLL : oberon_gui.dll, SDL2.dll, HelloGUI.obc
│   ├── lib/       distribution : GUI.Mod, GUI.obc
│   └── include/   headers eventuels
└── docs/
```

`OBERON_HOME` pointe sur l'installation Oberon (`C:\Local\Tools\oberon`) —
aucune copie d'Oberon dans ce projet.

## Pré-requis

- Oberon installé dans `%OBERON_HOME%` (voir `docs/INSTALL_OBERON.md`)
- Winlibs MinGW : `C:\Local\Tools\mingw64-16.2.0\bin\gcc.exe`
- SDL2 dev : `C:\Local\Tools\SDL2` — Nuklear : `C:\Local\Tools\Nuklear`

## Tout compiler d'un coup

```bash
./run.sh        # compile si besoin, puis lance la demo
```

Ou manuellement :

```bash
export OBERON_HOME=/c/Local/Tools/oberon
export PATH="$OBERON_HOME/bin:$OBERON_HOME/lib:$PATH"

# 1. glue C -> build/bin/oberon_gui.dll
GCC=/c/Local/Tools/mingw64-16.2.0/bin/gcc.exe
$GCC -shared -O2 -o build/bin/oberon_gui.dll src/oberon_gui.c \
  -I/c/Local/Tools/SDL2/include/SDL2 -I/c/Local/Tools/Nuklear \
  -I/c/Local/Tools/Nuklear/demo/sdl_renderer \
  -L/c/Local/Tools/SDL2/lib -lSDL2 -mwindows \
  -luser32 -lgdi32 -lwinmm -limm32 -lole32 -loleaut32 -lversion -luuid -lshell32 -lsetupapi
cp /c/Local/Tools/SDL2/bin/SDL2.dll build/bin/

# 2. binding Oberon -> build/lib/GUI.obc
obc src/GUI.Mod -o build/lib/GUI.obc
cp src/GUI.Mod build/lib/

# 3. exemple -> build/bin/HelloGUI.obc
export OBERON_PATH="$PWD/build/lib"
obc examples/HelloGUI.Mod -o build/bin/HelloGUI.obc
```

## Lancer

```bash
export PATH="$OBERON_HOME/bin:$OBERON_HOME/lib:$PWD/build/bin:$PATH"
export OBERON_PATH="$PWD/build/lib"
obvm build/bin/HelloGUI.obc
```

Linux : remplacer la DLL par `liboberon_gui.so` :
`gcc -shared -fPIC -O2 -o build/bin/liboberon_gui.so src/oberon_gui.c $(sdl2-config --cflags --libs) -I nuklear -I nuklear/demo/sdl_renderer`
