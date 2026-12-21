# Roadmap — décision du 19/12/2026

## Décision stratégique

Le projet `oberon-gui` (SDL2 + Nuklear via FFI Oberon) reste un **kit bas
niveau fonctionnel** (fenêtres, widgets, éditeur, aperçu coloré, menus,
compile/run intégrés) mais Nuklear en immediate-mode rend pénibles les
dialogues riches (menus, sélecteurs de fichiers, contraintes de layout).

**L'interface IDE finale sera développée dans un autre projet en C++ avec
wxWidgets**, qui fournit nativement :
- menus avec items raccordés à des callbacks,
- fenêtres de texte,
- affichage d'images (wxImage : PNG, JPEG, BMP, GIF, TIFF),
- boutons/sliders avec callbacks,
- contraintes de disposition (wxSizer) dans les boîtes de dialogue,
- et plus tard d'autres devices.

Côté Oberon, le FFI ne supporte pas les callbacks C→Oberon : un kit événementiel
"pur Oberon" aurait de toute façon nécessité une glue C par événement.

## Ce qui reste utilisable ici (kit OG_*/GUI.*)

- `GUI.Init/Shutdown/ShouldClose/BeginFrame/EndFrame`
- fenêtres `WindowBegin/End`, layout `LayoutRowStatic/LayoutRowBegin-Push-End`
- widgets : Button, Label(LabelColored/LabelWrap), Checkbox, SliderInt,
  Progress, EditString, TextEdit (multiligne), Combo, Selectable, menus
  (RootBegin + MenuBar + MenuBegin/Item), Group (scrollable), ListDir
- `Syntax.Mod` : tokenizer Oberon (coloration)
- `SYSTEM.CAPTURE/PIPE/RUN` (du projet oberon) pour lancer obc/obvm
- distribution sans chemin en dur : `build/bin` dans le PATH

## Prochain projet (à créer)

`oberon-ide` (C++ / wxWidgets) : éditeur, menus Fichier/Projet avec callbacks,
sélecteur de fichiers natif, console intégrée, lancement du compilateur
Oberon en sous-processus.
