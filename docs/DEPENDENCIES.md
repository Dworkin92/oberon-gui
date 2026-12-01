# Dépendances et distribution des librairies

Le module `GUI.Mod` charge à l'exécution la DLL glue (`oberon_gui.dll`),
elle-même dépendante de **SDL2.dll**. Aucun chemin en dur : les librairies
sont résolues par le mécanisme standard de l'OS (répertoire de l'exécutable,
puis `PATH`).

## Deux façons de distribuer

### A. Via le projet (recommandé en développement)

`run.sh` ajoute automatiquement `build/bin` au `PATH` et `build/lib` à
`OBERON_PATH` :

```bash
./run.sh
```

Contenu de `build/bin` après compilation : `oberon_gui.dll`, `SDL2.dll`.
Contenu de `build/lib` : `GUI.Mod`, `GUI.obc`.

### B. Via %OBERON_HOME%\lib (installation système)

Copier les DLL dans `%OBERON_HOME%\lib` (qui doit figurer dans le `PATH`,
voir `INSTALL_OBERON.md` §3) :

```bat
copy build\bin\oberon_gui.dll "%OBERON_HOME%\lib\"
copy build\bin\SDL2.dll       "%OBERON_HOME%\lib\"
copy build\lib\GUI.Mod        "%OBERON_HOME%\lib\"
copy build\lib\GUI.obc        "%OBERON_HOME%\lib\"
```

> On ne copie **pas** l'installation Oberon elle-même dans ce projet :
> `OBERON_HOME` pointe directement sur `C:\Local\Tools\oberon`.

## Vérification

```bash
where SDL2.dll        # ou build/bin dans le PATH
where oberon_gui.dll
```
