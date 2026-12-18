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

if /I "%~1"=="OberonIDE" (set PROG=OberonIDE) else (set PROG=HelloGUI)

if not exist build\bin\%PROG%.obc obc examples\%PROG%.Mod -o build\bin\%PROG%.obc
if not exist build\lib\GUI.obc obc src\GUI.Mod -o build\lib\GUI.obc
if not exist build\lib\Syntax.obc obc src\Syntax.Mod -o build\lib\Syntax.obc

%OBERON_HOME%\bin\obvm.exe build\bin\%PROG%.obc %2 %3 %4 %5
