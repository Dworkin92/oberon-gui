#!/bin/bash
# Lance la demo HelloGUI. Usage : ./run.sh   (depuis n'importe quel dossier)
# OBERON_HOME pointe sur l'installation Oberon (C:\Local\Tools\oberon).
# Les DLL du projet (oberon_gui.dll, SDL2.dll) sont dans build/bin,
# le module GUI dans build/lib : on les ajoute au PATH / OBERON_PATH.

ROOT="$(cd "$(dirname "$0")" && pwd)"

export OBERON_HOME="/c/Local/Tools/oberon"
# build/bin AVANT OBERON_HOME/lib : la DLL du projet prioritaire sur une vieille copie
export PATH="$ROOT/build/bin:$OBERON_HOME/bin:$OBERON_HOME/lib:$PATH"
export OBERON_PATH="$ROOT/build/lib"

cd "$ROOT"

# compile si besoin : DLL absente OU plus vieille que la source
[ -f build/bin/oberon_gui.dll ] && [ build/bin/oberon_gui.dll -nt src/oberon_gui.c ] || {
  GCC=/c/Local/Tools/mingw64-16.2.0/bin/gcc.exe
  $GCC -shared -O2 -o build/bin/oberon_gui.dll src/oberon_gui.c \
    -I/c/Local/Tools/SDL2/include/SDL2 -I/c/Local/Tools/Nuklear \
    -I/c/Local/Tools/Nuklear/demo/sdl_renderer \
    -L/c/Local/Tools/SDL2/lib -lSDL2 -mwindows \
    -luser32 -lgdi32 -lwinmm -limm32 -lole32 -loleaut32 -lversion -luuid -lshell32 -lsetupapi
  cp /c/Local/Tools/SDL2/bin/SDL2.dll build/bin/
}
# toujours recompiler les .Mod (evite les .obc perimes)
obc src/GUI.Mod -o build/lib/GUI.obc
obc src/Syntax.Mod -o build/lib/Syntax.obc 2>/dev/null
PROG="${1:-HelloGUI}"
obc "examples/$PROG.Mod" -o "build/bin/$PROG.obc"

obvm "build/bin/$PROG.obc"
