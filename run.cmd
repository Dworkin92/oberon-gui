@echo off
REM Lance une demo oberon-gui depuis cmd.exe.
REM Usage : run.cmd            -> HelloGUI
REM         run.cmd OberonIDE  -> l'IDE
REM Pose OBERON_HOME, PATH (build\bin en premier pour les DLL) et OBERON_PATH.

set OBERON_HOME=C:\Local\Tools\oberon
set ROOT=%~dp0
set PATH=%ROOT%build\bin;%OBERON_HOME%\bin;%OBERON_HOME%\lib;%PATH%
set OBERON_PATH=%ROOT%build\lib

cd /d %ROOT%

if "%~1"=="" (set PROG=HelloGUI) else (set PROG=%~1)

rem Toujours recompiler la DLL glue (rapide, evite une DLL obsolete qui segfault)
set GCC=C:\Local\Tools\mingw64-16.2.0\bin\gcc.exe
%GCC% -shared -O2 -o build\bin\oberon_gui.dll src\oberon_gui.c -IC:\Local\Tools\SDL2\include\SDL2 -IC:\Local\Tools\Nuklear -IC:\Local\Tools\Nuklear\demo\sdl_renderer -LC:\Local\Tools\SDL2\lib -lSDL2 -mwindows -luser32 -lgdi32 -lwinmm -limm32 -lole32 -loleaut32 -lversion -luuid -lshell32 -lsetupapi
if not exist build\bin\SDL2.dll copy C:\Local\Tools\SDL2\bin\SDL2.dll build\bin\
if not exist build\bin\%PROG%.obc obc examples\%PROG%.Mod -o build\bin\%PROG%.obc
if not exist build\lib\GUI.obc obc src\GUI.Mod -o build\lib\GUI.obc
if not exist build\lib\Syntax.obc obc src\Syntax.Mod -o build\lib\Syntax.obc

%OBERON_HOME%\bin\obvm.exe build\bin\%PROG%.obc %2 %3 %4 %5
