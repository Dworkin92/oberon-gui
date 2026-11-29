# Build de oberon-gui

## Pré-requis

- Compilateur Oberon installé dans `%OBERON_HOME%` (voir `docs/INSTALL_OBERON.md`)
- `SDL2.dll` et `oberon_gui.dll` dans `%OBERON_HOME%\lib` (dans le `PATH`)
- Winlibs MinGW (`gcc`) pour compiler la glue C : `C:\Local\Tools\mingw64-16.2.0\bin\gcc.exe`
- SDL2 dev : `C:\Local\Tools\SDL2` — Nuklear : `C:\Local\Tools\Nuklear`

## 1. Compiler la glue C (oberon_gui.dll)

```bash
cd oberon-gui
GCC=/c/Local/Tools/mingw64-16.2.0/bin/gcc.exe
$GCC -shared -O2 -o build/oberon_gui.dll src/oberon_gui.c \
  -I/c/Local/Tools/SDL2/include/SDL2 \
  -I/c/Local/Tools/Nuklear \
  -I/c/Local/Tools/Nuklear/demo/sdl_renderer \
  -L/c/Local/Tools/SDL2/lib -lSDL2 -mwindows \
  -luser32 -lgdi32 -lwinmm -limm32 -lole32 -loleaut32 -lversion -luuid -lshell32 -lsetupapi
cp build/oberon_gui.dll "$OBERON_HOME/lib/"
```

Linux : `gcc -shared -fPIC -O2 -o liboberon_gui.so src/oberon_gui.c $(sdl2-config --cflags --libs) -I nuklear -I nuklear/demo/sdl_renderer`

## 2. Compiler le binding Oberon (GUI.Mod)

```bash
export PATH="$OBERON_HOME/bin:$OBERON_HOME/lib:$PATH"
obc lib/GUI.Mod
cp lib/GUI.obc "$OBERON_HOME/lib/"
```

## 3. Compiler et lancer un exemple

```bash
obc examples/HelloGUI.Mod
obvm examples/HelloGUI.obc
```
