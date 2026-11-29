#!/bin/bash
# Lance la demo HelloGUI. Usage : ./run.sh   (depuis n'importe quel dossier)
# Pose automatiquement OBERON_HOME et le PATH (bin + lib pour les DLL).

OBERON_HOME="C:/Local/Tools/oberon"
export OBERON_HOME
export PATH="$OBERON_HOME/bin:$OBERON_HOME/lib:$PATH"

cd "$(dirname "$0")"

# compile si besoin
[ -f examples/HelloGUI.obc ] || obc examples/HelloGUI.Mod
[ -f lib/GUI.obc ] || obc lib/GUI.Mod

obvm examples/HelloGUI.obc "$@"
