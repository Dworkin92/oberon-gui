MODULE GUI;
(* ============================================================================
 * GUI.Mod — binding PUR Oberon de oberon_gui.dll (SDL2 + Nuklear) via le FFI.
 *
 * Patron (identique a Sqlite.Mod) :
 *   1. au chargement du module, SYSTEM.LOADLIB("oberon_gui.dll") puis
 *      SYSTEM.SYMBOL(lib, "OG_...") pour chaque fonction exportee ;
 *   2. chaque procedure GUI.* appelle la fonction C par SYSTEM.CALLC
 *      (max 8 args, entiers/pointeurs 64 bits, retour = RAX).
 *
 * Conventions :
 *   - chaines  -> SYSTEM.CSTR (copie C, a liberer avec FREE apres l'appel) ;
 *   - VAR scalaire -> cellule C MALLOC(8) + POKE/PEEK (PAS SYSTEM.ADR : ADR
 *     retourne une adresse taguee interne de la VM, non dereferenceable par C) ;
 *   - champ de texte -> PAS d'ADR possible : un CHAR Oberon fait 32 bits en
 *     memoire, un char C en fait 8. On passe donc par un buffer C temporaire
 *     et un transfert octet par octet (WriteByte/ReadByte) ;
 *   - couleurs -> LONGINT 0xRRGGBBAA, construit avec RGB(r,g,b) ;
 *   - fenetres -> flags = combinaison des constantes WINDOW_* (valeurs Nuklear).
 *
 * Boucle principale type :
 *   IF GUI.Init(640, 480, "Titre") = 0 THEN
 *     WHILE ~GUI.ShouldClose() DO
 *       GUI.BeginFrame();
 *       IF GUI.WindowBegin("Panneau", 40, 40, 320, 260, GUI.WINDOW_TITLE) THEN
 *         IF GUI.Button("OK") THEN ... END;
 *       END;
 *       GUI.WindowEnd();
 *       GUI.EndFrame()
 *     END;
 *     GUI.Shutdown()
 *   END.
 *
 * Dependances runtime : oberon_gui.dll + SDL2.dll dans le PATH (build/bin ou
 * %OBERON_HOME%\lib) — voir docs/DEPENDENCIES.md.
 * ========================================================================== *)

IMPORT SYSTEM, Out;

CONST
  (* flags de fenetre (valeurs Nuklear NK_WINDOW_xxx) *)
  WINDOW_BORDER*       = 1;   (* bordure autour de la fenetre *)
  WINDOW_MOVABLE*      = 2;   (* deplacable a la souris *)
  WINDOW_SCALABLE*     = 4;   (* redimensionnable *)
  WINDOW_CLOSABLE*     = 8;   (* croix de fermeture *)
  WINDOW_MINIMIZABLE*  = 16;  (* bouton reduire *)
  WINDOW_NO_SCROLLBAR* = 32;  (* pas de barre de defilement *)
  WINDOW_TITLE*        = 64;  (* barre de titre forcee *)

VAR
  lib: LONGINT;
  pInit, pShutdown, pShouldClose, pBeginFrame, pEndFrame, pSetBgColor: LONGINT;
  pWindowBegin, pWindowEnd, pLayoutRow, pSpacing: LONGINT;
  pRowBegin, pRowPush, pRowEnd, pTextWidth: LONGINT;
  pButton, pLabel, pLabelColored, pCheckbox, pSliderInt, pProgress: LONGINT;
  pEditString, pTextEdit, pLabelWrap: LONGINT;
  pComboBegin, pComboItem, pComboEnd: LONGINT;
  pMenuBarBegin, pMenuBarEnd, pMenuBegin, pMenuItem, pMenuEnd: LONGINT;
  pRootBegin, pRootEnd: LONGINT;
  pListDir, pSelectable, pGroupBegin, pGroupEnd: LONGINT;

(* ---- helpers memoire C : acces octet par octet (PEEK/POKE = 8 octets) -------
 * Utilises uniquement pour le transfert texte Oberon (CHAR 32 bits) <-> C. *)

PROCEDURE WriteByte(a, code: LONGINT);
VAR base, sh: LONGINT;
BEGIN
  base := a - a MOD 8;
  sh := (a MOD 8) * 8;
  SYSTEM.POKE(base, SYSTEM.BOR(SYSTEM.BAND(SYSTEM.PEEK(base), SYSTEM.BNOT(SYSTEM.LSH(255, sh))),
                               SYSTEM.LSH(code, sh)))
END WriteByte;

PROCEDURE ReadByte(a: LONGINT): LONGINT;
VAR base, sh: LONGINT;
BEGIN
  base := a - a MOD 8;
  sh := (a MOD 8) * 8;
  RETURN SYSTEM.BAND(SYSTEM.ROT(SYSTEM.PEEK(base), -sh), 255)
END ReadByte;

(* ---- couleur 0xRRGGBBAA --------------------------------------------------- *)

PROCEDURE RGB*(r, g, b: INTEGER): LONGINT;
BEGIN
  RETURN SYSTEM.LSH(r, 24) + SYSTEM.LSH(g, 16) + SYSTEM.LSH(b, 8) + 255
END RGB;

(* ---- cycle de vie --------------------------------------------------------- *)

(* Cree la fenetre SDL de width x height avec le titre donne.
 * Retourne 0 si OK, code d'erreur sinon. *)
PROCEDURE Init*(width, height: INTEGER; title: ARRAY OF CHAR): INTEGER;
VAR cp, rc: LONGINT;
BEGIN
  cp := SYSTEM.CSTR(title);
  rc := SYSTEM.CALLC(pInit, 3, width, height, cp, 0, 0, 0, 0, 0);
  SYSTEM.FREE(cp);
  RETURN SYSTEM.L2I(rc)
END Init;

PROCEDURE Shutdown*;
BEGIN
  SYSTEM.CALLC(pShutdown, 0, 0, 0, 0, 0, 0, 0, 0, 0)
END Shutdown;

(* TRUE si l'utilisateur a ferme la fenetre (a tester dans la boucle). *)
PROCEDURE ShouldClose*(): BOOLEAN;
BEGIN
  RETURN SYSTEM.CALLC(pShouldClose, 0, 0, 0, 0, 0, 0, 0, 0, 0) # 0
END ShouldClose;

(* A appeler en debut de chaque iteration : pompe les evenements SDL. *)
PROCEDURE BeginFrame*;
BEGIN
  SYSTEM.CALLC(pBeginFrame, 0, 0, 0, 0, 0, 0, 0, 0, 0)
END BeginFrame;

(* A appeler en fin de chaque iteration : rend la frame a l'ecran. *)
PROCEDURE EndFrame*;
BEGIN
  SYSTEM.CALLC(pEndFrame, 0, 0, 0, 0, 0, 0, 0, 0, 0)
END EndFrame;

PROCEDURE SetBgColor*(rgba: LONGINT);
BEGIN
  SYSTEM.CALLC(pSetBgColor, 1, rgba, 0, 0, 0, 0, 0, 0, 0)
END SetBgColor;

(* ---- fenetres ------------------------------------------------------------- *)

(* Ouvre une fenetre Nuklear. Retourne TRUE si elle est visible cette frame.
 * Ex : IF GUI.WindowBegin("Config", 40, 40, 300, 200,
 *                         GUI.WINDOW_BORDER + GUI.WINDOW_TITLE) THEN ... *)
PROCEDURE WindowBegin*(name: ARRAY OF CHAR; x, y, w, h, flags: INTEGER): BOOLEAN;
VAR cp: LONGINT;
BEGIN
  cp := SYSTEM.CSTR(name);
  RETURN SYSTEM.CALLC(pWindowBegin, 6, cp, x, y, w, h, flags, 0, 0) # 0
END WindowBegin;

PROCEDURE WindowEnd*;
BEGIN
  SYSTEM.CALLC(pWindowEnd, 0, 0, 0, 0, 0, 0, 0, 0, 0)
END WindowEnd;

(* ---- layout --------------------------------------------------------------- *)

(* Ligne de widgets de hauteur fixe : LayoutRowStatic(30, 280, 1) = 1 widget
 * de 280 px de large sur une ligne de 30 px de haut. *)
PROCEDURE LayoutRowStatic*(height, itemWidth, cols: INTEGER);
BEGIN
  SYSTEM.CALLC(pLayoutRow, 3, height, itemWidth, cols, 0, 0, 0, 0, 0)
END LayoutRowStatic;

PROCEDURE Spacing*(cols: INTEGER);
BEGIN
  SYSTEM.CALLC(pSpacing, 1, cols, 0, 0, 0, 0, 0, 0, 0)
END Spacing;

(* Ligne dynamique : plusieurs widgets de largeurs differentes sur UNE ligne.
 * cols = nombre de widgets de la ligne (l'espace utilisable diminue avec cols).
 * Largeur de chaque widget : preferer GUI.TextWidth(s) au lieu d'une estimation.
 * Ex : GUI.LayoutRowBegin(16, 2);
 *      GUI.LayoutRowPush(GUI.TextWidth("if") + 2); GUI.LabelColored("if", bleu);
 *      GUI.LayoutRowPush(GUI.TextWidth(" x") + 2); GUI.LabelColored(" x", blanc);
 *      GUI.LayoutRowEnd() *)
PROCEDURE LayoutRowBegin*(height, cols: INTEGER);
BEGIN SYSTEM.CALLC(pRowBegin, 2, height, cols, 0, 0, 0, 0, 0, 0) END LayoutRowBegin;

PROCEDURE LayoutRowPush*(width: INTEGER);
BEGIN SYSTEM.CALLC(pRowPush, 1, width, 0, 0, 0, 0, 0, 0, 0) END LayoutRowPush;

PROCEDURE LayoutRowEnd*;
BEGIN SYSTEM.CALLC(pRowEnd, 0, 0, 0, 0, 0, 0, 0, 0, 0) END LayoutRowEnd;

(* Largeur en pixels du texte avec la font courante.
 * A utiliser pour LayoutRowPush : GUI.LayoutRowPush(GUI.TextWidth(s)) *)
PROCEDURE TextWidth*(text: ARRAY OF CHAR): INTEGER;
VAR cp: LONGINT;
BEGIN
  cp := SYSTEM.CSTR(text);
  RETURN SYSTEM.L2I(SYSTEM.CALLC(pTextWidth, 1, cp, 0, 0, 0, 0, 0, 0, 0))
END TextWidth;

(* ---- widgets -------------------------------------------------------------- *)

(* Bouton. Retourne TRUE uniquement dans la frame du clic.
 * Ex : IF GUI.Button("Compiler") THEN ... END *)
PROCEDURE Button*(label: ARRAY OF CHAR): BOOLEAN;
VAR cp: LONGINT;
BEGIN
  cp := SYSTEM.CSTR(label);
  RETURN SYSTEM.CALLC(pButton, 1, cp, 0, 0, 0, 0, 0, 0, 0) # 0
END Button;

PROCEDURE Label*(text: ARRAY OF CHAR);
VAR cp: LONGINT;
BEGIN
  cp := SYSTEM.CSTR(text);
  SYSTEM.CALLC(pLabel, 1, cp, 0, 0, 0, 0, 0, 0, 0);
  SYSTEM.FREE(cp)
END Label;

PROCEDURE LabelColored*(text: ARRAY OF CHAR; rgba: LONGINT);
VAR cp: LONGINT;
BEGIN
  cp := SYSTEM.CSTR(text);
  SYSTEM.CALLC(pLabelColored, 2, cp, rgba, 0, 0, 0, 0, 0, 0);
  SYSTEM.FREE(cp)
END LabelColored;

(* NOTE : on n'utilise PAS SYSTEM.ADR ici. ADR retourne une adresse TAGUEE
 * interne de la VM (bit de poids fort) : PUT/GET la gerent, mais un pointeur C
 * brut la dereferencerait -> segfault. On passe donc par une cellule C
 * MALLOC(8) + POKE/PEEK, comme Sqlite.Mod pour ses out-params. *)

(* Case a cocher. checked est mise a jour in-place.
 * Retourne TRUE uniquement si la valeur a change cette frame (clic).
 * Ex : IF GUI.Checkbox("son actif", checked) THEN ... END *)
PROCEDURE Checkbox*(label: ARRAY OF CHAR; VAR checked: BOOLEAN): BOOLEAN;
VAR cp, p, rc: LONGINT;
BEGIN
  cp := SYSTEM.CSTR(label);
  p := SYSTEM.MALLOC(8);
  IF checked THEN SYSTEM.POKE(p, 1) ELSE SYSTEM.POKE(p, 0) END;
  rc := SYSTEM.CALLC(pCheckbox, 2, cp, p, 0, 0, 0, 0, 0, 0);
  checked := SYSTEM.PEEK(p) # 0;
  SYSTEM.FREE(p); SYSTEM.FREE(cp);
  RETURN rc # 0
END Checkbox;

(* Curseur entier [min..max]. val mise a jour in-place.
 * Retourne TRUE si deplace cette frame.
 * Ex : IF GUI.SliderInt("volume", 0, 100, 5, volume) THEN ... END *)
PROCEDURE SliderInt*(label: ARRAY OF CHAR; min, max, step: INTEGER; VAR val: INTEGER): BOOLEAN;
VAR cp, p, rc: LONGINT;
BEGIN
  cp := SYSTEM.CSTR(label);
  p := SYSTEM.MALLOC(8);
  SYSTEM.POKE(p, val);
  rc := SYSTEM.CALLC(pSliderInt, 5, cp, min, max, p, step, 0, 0, 0);
  val := SYSTEM.L2I(SYSTEM.PEEK(p));
  SYSTEM.FREE(p); SYSTEM.FREE(cp);
  RETURN rc # 0
END SliderInt;

(* Barre de progression value/max. Si modifiable, l'utilisateur peut la
 * deplacer a la souris et value est mise a jour.
 * Ex : GUI.Progress(vol, 100, TRUE) *)
PROCEDURE Progress*(VAR value: LONGINT; max: LONGINT; modifiable: BOOLEAN);
VAR p, m: LONGINT;
BEGIN
  p := SYSTEM.MALLOC(8);
  SYSTEM.POKE(p, value);
  IF modifiable THEN m := 1 ELSE m := 0 END;
  SYSTEM.CALLC(pProgress, 3, p, max, m, 0, 0, 0, 0, 0);
  value := SYSTEM.PEEK(p);
  SYSTEM.FREE(p)
END Progress;

(* Transfert buf (ARRAY OF CHAR Oberon, CHAR=32 bits) <-> buffer C (char 8 bits),
 * appel de la fonction C fn sur ce buffer, recopie dans buf.
 * Retourne le resultat de l'appel C. Note : un seul buffer C partage entre
 * EditString et TextEdit est suffisant (appels jamais imbriques). *)
PROCEDURE EditCommon(VAR buf: ARRAY OF CHAR; fn: LONGINT): LONGINT;
VAR n, p, f: LONGINT;
    j: INTEGER;
BEGIN
  n := LEN(buf);
  p := SYSTEM.MALLOC(n + 1);
  j := 0;
  WHILE j < n DO
    WriteByte(p + j, ORD(buf[j]));
    INC(j)
  END;
  WriteByte(p + n, 0);
  f := SYSTEM.CALLC(fn, 2, p, n, 0, 0, 0, 0, 0, 0);
  j := 0;
  WHILE (j < n) & (ReadByte(p + j) # 0) DO
    buf[j] := CHR(SYSTEM.L2I(ReadByte(p + j)));
    INC(j)
  END;
  buf[j] := 0X;
  SYSTEM.FREE(p);
  RETURN f
END EditCommon;

(* Champ de texte MONO-LIGNE, modifie in-place dans buf.
 * Retourne TRUE uniquement si le contenu a change depuis le dernier appel.
 * Ex : IF GUI.EditString(buf) THEN ... END *)
PROCEDURE EditString*(VAR buf: ARRAY OF CHAR): BOOLEAN;
BEGIN
  RETURN EditCommon(buf, pEditString) # 0
END EditString;

(* Editeur de texte MULTILIGNE (selection, copier/coller, tab, retours a la ligne).
 * Modifie in-place dans buf. Retourne TRUE si le contenu a change.
 * Ex : IF GUI.TextEdit(code) THEN dirty := TRUE END *)
PROCEDURE TextEdit*(VAR buf: ARRAY OF CHAR): BOOLEAN;
BEGIN
  RETURN EditCommon(buf, pTextEdit) # 0
END TextEdit;

(* Label multiligne : les \n de text sont affiches comme des retours a la ligne,
 * le texte est wrappe dans la fenetre. Ideal pour une console de log.
 * Ex : GUI.LabelWrap(log) *)
PROCEDURE LabelWrap*(text: ARRAY OF CHAR);
VAR cp: LONGINT;
BEGIN
  cp := SYSTEM.CSTR(text);
  SYSTEM.CALLC(pLabelWrap, 1, cp, 0, 0, 0, 0, 0, 0, 0);
  SYSTEM.FREE(cp)
END LabelWrap;

(* Combo box. itemsCsv = "item1\nitem2\n..." ; selected = index courant (VAR).
 * Retourne TRUE si le popup est ouvert cette frame.
 * Ex :
 *   IF GUI.ComboBegin("choix1\nchoix2\nchoix3", sel, 150, 100) THEN
 *     IF GUI.ComboItem("choix1", 0, sel) THEN ... END;
 *     ...
 *     GUI.ComboEnd()
 *   END *)
PROCEDURE ComboBegin*(itemsCsv: ARRAY OF CHAR; VAR selected: INTEGER; w, h: INTEGER): BOOLEAN;
VAR cp, p, rc: LONGINT;
BEGIN
  cp := SYSTEM.CSTR(itemsCsv);
  p := SYSTEM.MALLOC(8);
  SYSTEM.POKE(p, selected);
  rc := SYSTEM.CALLC(pComboBegin, 4, cp, p, w, h, 0, 0, 0, 0);
  selected := SYSTEM.L2I(SYSTEM.PEEK(p));
  SYSTEM.FREE(p); SYSTEM.FREE(cp);
  RETURN rc # 0
END ComboBegin;

PROCEDURE ComboItem*(label: ARRAY OF CHAR; index: INTEGER; VAR selected: INTEGER): BOOLEAN;
VAR cp, p, rc: LONGINT;
BEGIN
  cp := SYSTEM.CSTR(label);
  p := SYSTEM.MALLOC(8);
  SYSTEM.POKE(p, selected);
  rc := SYSTEM.CALLC(pComboItem, 3, cp, index, p, 0, 0, 0, 0, 0);
  selected := SYSTEM.L2I(SYSTEM.PEEK(p));
  SYSTEM.FREE(p); SYSTEM.FREE(cp);
  RETURN rc # 0
END ComboItem;

PROCEDURE ComboEnd*;
BEGIN
  SYSTEM.CALLC(pComboEnd, 0, 0, 0, 0, 0, 0, 0, 0, 0)
END ComboEnd;

(* Fenetre racine plein ecran, REQUIS avant MenuBarBegin (la menubar Nuklear
 * doit etre a l'interieur d'une fenetre). A appeler en premier dans la frame. *)
PROCEDURE RootBegin*(w, h: INTEGER): BOOLEAN;
BEGIN
  RETURN SYSTEM.CALLC(pRootBegin, 2, w, h, 0, 0, 0, 0, 0, 0) # 0
END RootBegin;

PROCEDURE RootEnd*;
BEGIN SYSTEM.CALLC(pRootEnd, 0, 0, 0, 0, 0, 0, 0, 0, 0) END RootEnd;

(* ---- barre de menus -------------------------------------------------------
 * A appeler juste apres BeginFrame + RootBegin, AVANT les fenetres.
 * Ex :
 *   GUI.BeginFrame();
 *   IF GUI.RootBegin(1000, 600) THEN
 *     GUI.MenuBarBegin();
 *     IF GUI.MenuBegin("Fichier", 120, 100) THEN
 *       IF GUI.MenuItem("Compiler") THEN Compile END;
 *       GUI.MenuEnd()
 *     END;
 *     GUI.MenuBarEnd();
 *     GUI.RootEnd()
 *   END;
 *   ... fenetres ...
 *   GUI.EndFrame() *)
PROCEDURE MenuBarBegin*;
BEGIN SYSTEM.CALLC(pMenuBarBegin, 0, 0, 0, 0, 0, 0, 0, 0, 0) END MenuBarBegin;

PROCEDURE MenuBarEnd*;
BEGIN SYSTEM.CALLC(pMenuBarEnd, 0, 0, 0, 0, 0, 0, 0, 0, 0) END MenuBarEnd;

(* Ouvre le menu "label" (popup de w x h). Retourne TRUE si ouvert cette frame. *)
PROCEDURE MenuBegin*(label: ARRAY OF CHAR; w, h: INTEGER): BOOLEAN;
VAR cp: LONGINT;
BEGIN
  cp := SYSTEM.CSTR(label);
  RETURN SYSTEM.CALLC(pMenuBegin, 3, cp, w, h, 0, 0, 0, 0, 0) # 0
END MenuBegin;

(* Item de menu. Retourne TRUE uniquement dans la frame du clic. *)
PROCEDURE MenuItem*(label: ARRAY OF CHAR): BOOLEAN;
VAR cp: LONGINT;
BEGIN
  cp := SYSTEM.CSTR(label);
  RETURN SYSTEM.CALLC(pMenuItem, 1, cp, 0, 0, 0, 0, 0, 0, 0) # 0
END MenuItem;

PROCEDURE MenuEnd*;
BEGIN SYSTEM.CALLC(pMenuEnd, 0, 0, 0, 0, 0, 0, 0, 0, 0) END MenuEnd;

(* ---- listing de repertoire / selection / groupe scrollable --------------- *)

(* Liste le repertoire path dans buf (entrees separees par \n, dirs avec '/' final).
 * Retourne le nombre d'entrees. Ex : n := GUI.ListDir(".", entries) *)
PROCEDURE ListDir*(path: ARRAY OF CHAR; VAR buf: ARRAY OF CHAR): INTEGER;
VAR cp, bp, n: LONGINT;
BEGIN
  cp := SYSTEM.CSTR(path);
  bp := SYSTEM.MALLOC(LEN(buf));
  n := SYSTEM.CALLC(pListDir, 3, cp, bp, LEN(buf), 0, 0, 0, 0, 0);
  SYSTEM.STR(bp, buf);
  SYSTEM.FREE(bp); SYSTEM.FREE(cp);
  RETURN SYSTEM.L2I(n)
END ListDir;

(* Item de liste cliquable. selected = mise en evidence. Retourne TRUE au clic. *)
PROCEDURE Selectable*(label: ARRAY OF CHAR; selected: BOOLEAN): BOOLEAN;
VAR cp: LONGINT;
BEGIN
  cp := SYSTEM.CSTR(label);
  IF selected THEN
    RETURN SYSTEM.CALLC(pSelectable, 2, cp, 1, 0, 0, 0, 0, 0, 0) # 0
  ELSE
    RETURN SYSTEM.CALLC(pSelectable, 2, cp, 0, 0, 0, 0, 0, 0, 0) # 0
  END
END Selectable;

(* Groupe scrollable de hauteur donnee (pour une liste de fichiers). *)
PROCEDURE GroupBegin*(title: ARRAY OF CHAR; height: INTEGER): BOOLEAN;
VAR cp: LONGINT;
BEGIN
  cp := SYSTEM.CSTR(title);
  RETURN SYSTEM.CALLC(pGroupBegin, 2, cp, height, 0, 0, 0, 0, 0, 0) # 0
END GroupBegin;

PROCEDURE GroupEnd*;
BEGIN SYSTEM.CALLC(pGroupEnd, 0, 0, 0, 0, 0, 0, 0, 0, 0) END GroupEnd;

BEGIN
  lib := SYSTEM.LOADLIB("oberon_gui.dll");
  IF lib = 0 THEN
    Out.String("GUI: oberon_gui.dll introuvable (verifier build/bin ou %OBERON_HOME%\lib dans le PATH)");
    Out.Ln;
    HALT(2)
  END;
  pInit        := SYSTEM.SYMBOL(lib, "OG_Init");
  pShutdown    := SYSTEM.SYMBOL(lib, "OG_Shutdown");
  pShouldClose := SYSTEM.SYMBOL(lib, "OG_ShouldClose");
  pBeginFrame  := SYSTEM.SYMBOL(lib, "OG_BeginFrame");
  pEndFrame    := SYSTEM.SYMBOL(lib, "OG_EndFrame");
  pSetBgColor  := SYSTEM.SYMBOL(lib, "OG_SetBgColor");
  pWindowBegin := SYSTEM.SYMBOL(lib, "OG_WindowBegin");
  pWindowEnd   := SYSTEM.SYMBOL(lib, "OG_WindowEnd");
  pLayoutRow   := SYSTEM.SYMBOL(lib, "OG_LayoutRowStatic");
  pSpacing     := SYSTEM.SYMBOL(lib, "OG_Spacing");
  pRowBegin    := SYSTEM.SYMBOL(lib, "OG_LayoutRowBegin");
  pRowPush     := SYSTEM.SYMBOL(lib, "OG_LayoutRowPush");
  pRowEnd      := SYSTEM.SYMBOL(lib, "OG_LayoutRowEnd");
  pTextWidth   := SYSTEM.SYMBOL(lib, "OG_TextWidth");
  pButton      := SYSTEM.SYMBOL(lib, "OG_Button");
  pLabel       := SYSTEM.SYMBOL(lib, "OG_Label");
  pLabelColored:= SYSTEM.SYMBOL(lib, "OG_LabelColored");
  pCheckbox    := SYSTEM.SYMBOL(lib, "OG_Checkbox");
  pSliderInt   := SYSTEM.SYMBOL(lib, "OG_SliderInt");
  pProgress    := SYSTEM.SYMBOL(lib, "OG_Progress");
  pEditString  := SYSTEM.SYMBOL(lib, "OG_EditString");
  pTextEdit    := SYSTEM.SYMBOL(lib, "OG_TextEdit");
  pLabelWrap   := SYSTEM.SYMBOL(lib, "OG_LabelWrap");
  pComboBegin  := SYSTEM.SYMBOL(lib, "OG_ComboBegin");
  pComboItem   := SYSTEM.SYMBOL(lib, "OG_ComboItem");
  pComboEnd    := SYSTEM.SYMBOL(lib, "OG_ComboEnd");
  pMenuBarBegin:= SYSTEM.SYMBOL(lib, "OG_MenuBarBegin");
  pMenuBarEnd  := SYSTEM.SYMBOL(lib, "OG_MenuBarEnd");
  pMenuBegin   := SYSTEM.SYMBOL(lib, "OG_MenuBegin");
  pMenuItem    := SYSTEM.SYMBOL(lib, "OG_MenuItem");
  pMenuEnd     := SYSTEM.SYMBOL(lib, "OG_MenuEnd");
  pRootBegin   := SYSTEM.SYMBOL(lib, "OG_RootBegin");
  pRootEnd     := SYSTEM.SYMBOL(lib, "OG_RootEnd");
  pListDir     := SYSTEM.SYMBOL(lib, "OG_ListDir");
  pSelectable  := SYSTEM.SYMBOL(lib, "OG_Selectable");
  pGroupBegin  := SYSTEM.SYMBOL(lib, "OG_GroupBegin");
  pGroupEnd    := SYSTEM.SYMBOL(lib, "OG_GroupEnd");

  (* verification : une DLL trop ancienne rendrait SYMBOL = 0 et CALLC(0,...) segfault.
   * On avise proprement a la place. Tous les symboles sont verifies. *)
  IF (pInit = 0) OR (pShutdown = 0) OR (pShouldClose = 0) OR (pBeginFrame = 0) OR
     (pEndFrame = 0) OR (pSetBgColor = 0) OR (pWindowBegin = 0) OR (pWindowEnd = 0) OR
     (pLayoutRow = 0) OR (pSpacing = 0) OR (pRowBegin = 0) OR (pRowPush = 0) OR
     (pRowEnd = 0) OR (pTextWidth = 0) OR (pButton = 0) OR (pLabel = 0) OR (pLabelColored = 0) OR
     (pCheckbox = 0) OR (pSliderInt = 0) OR (pProgress = 0) OR (pEditString = 0) OR
     (pTextEdit = 0) OR (pLabelWrap = 0) OR (pComboBegin = 0) OR (pComboItem = 0) OR
     (pComboEnd = 0) OR (pMenuBarBegin = 0) OR (pMenuItem = 0) OR (pMenuEnd = 0) OR
     (pRootBegin = 0) OR (pRootEnd = 0) OR (pListDir = 0) OR (pSelectable = 0) OR
     (pGroupBegin = 0) OR (pGroupEnd = 0) THEN
    Out.String("GUI: oberon_gui.dll trop ancienne (OG_TextEdit/OG_LabelWrap manquants ?)");
    Out.Ln;
    Out.String("      recompiler la DLL : voir docs/BUILD.md, et verifier que build/bin");
    Out.Ln;
    Out.String("      est AVANT %OBERON_HOME%\\lib dans le PATH.");
    Out.Ln;
    HALT(3)
  END
END GUI.
