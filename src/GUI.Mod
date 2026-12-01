MODULE GUI;
(* Binding PUR Oberon de oberon_gui.dll (SDL2 + Nuklear) via le FFI SYSTEM.
   Aucune glue C supplementaire : la DLL est chargee a l'execution
   (LOADLIB/SYMBOL/CALLC), exactement comme Sqlite.Mod avec sqlite3.dll.

   Conventions :
   - chaines : passees via SYSTEM.CSTR (liberees apres l'appel)
   - VAR scalaire : simule par cellule C MALLOC(8) + POKE/PEEK
     (SYSTEM.ADR n'existe pas dans ce dialecte)
   - couleurs : LONGINT 0xRRGGBBAA, construit avec RGB(r,g,b)
   - fenetres : flags = combinaison des constantes WINDOW_* ci-dessous

   Dependance runtime : oberon_gui.dll et SDL2.dll doivent etre dans
   %OBERON_HOME%\lib (dans le PATH) — voir docs/DEPENDENCIES.md. *)

IMPORT SYSTEM, Out;

CONST
  (* flags de fenetre Nuklear, valeurs NK_WINDOW_xxx *)
  WINDOW_BORDER*      = 1;
  WINDOW_MOVABLE*     = 2;
  WINDOW_SCALABLE*    = 4;
  WINDOW_CLOSABLE*    = 8;
  WINDOW_MINIMIZABLE* = 16;
  WINDOW_NO_SCROLLBAR* = 32;
  WINDOW_TITLE*       = 64;

VAR
  lib: LONGINT;
  pInit, pShutdown, pShouldClose, pBeginFrame, pEndFrame, pSetBgColor: LONGINT;
  pWindowBegin, pWindowEnd, pLayoutRow, pSpacing: LONGINT;
  pButton, pLabel, pLabelColored, pCheckbox, pSliderInt, pProgress: LONGINT;
  pEditString, pComboBegin, pComboItem, pComboEnd: LONGINT;

(* ---- helpers memoire C (acces octet par octet, PEEK/POKE = 8 octets) ---- *)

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

(* ---- couleurs ---- *)

PROCEDURE RGB*(r, g, b: INTEGER): LONGINT;
BEGIN
  RETURN SYSTEM.LSH(r, 24) + SYSTEM.LSH(g, 16) + SYSTEM.LSH(b, 8) + 255
END RGB;

(* ---- cycle de vie ---- *)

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

PROCEDURE ShouldClose*(): BOOLEAN;
BEGIN
  RETURN SYSTEM.CALLC(pShouldClose, 0, 0, 0, 0, 0, 0, 0, 0, 0) # 0
END ShouldClose;

PROCEDURE BeginFrame*;
BEGIN
  SYSTEM.CALLC(pBeginFrame, 0, 0, 0, 0, 0, 0, 0, 0, 0)
END BeginFrame;

PROCEDURE EndFrame*;
BEGIN
  SYSTEM.CALLC(pEndFrame, 0, 0, 0, 0, 0, 0, 0, 0, 0)
END EndFrame;

PROCEDURE SetBgColor*(rgba: LONGINT);
BEGIN
  SYSTEM.CALLC(pSetBgColor, 1, rgba, 0, 0, 0, 0, 0, 0, 0)
END SetBgColor;

(* ---- fenetres ---- *)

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

(* ---- layout ---- *)

PROCEDURE LayoutRowStatic*(height, itemWidth, cols: INTEGER);
BEGIN
  SYSTEM.CALLC(pLayoutRow, 3, height, itemWidth, cols, 0, 0, 0, 0, 0)
END LayoutRowStatic;

PROCEDURE Spacing*(cols: INTEGER);
BEGIN
  SYSTEM.CALLC(pSpacing, 1, cols, 0, 0, 0, 0, 0, 0, 0)
END Spacing;

(* ---- widgets ---- *)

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

PROCEDURE Checkbox*(label: ARRAY OF CHAR; VAR checked: BOOLEAN): BOOLEAN;
VAR cp, p, rc: LONGINT;
BEGIN
  cp := SYSTEM.CSTR(label);
  p := SYSTEM.MALLOC(8);
  IF checked THEN SYSTEM.POKE(p, 1) ELSE SYSTEM.POKE(p, 0) END;
  rc := SYSTEM.CALLC(pCheckbox, 2, cp, p, 0, 0, 0, 0, 0, 0);
  checked := SYSTEM.PEEK(p) # 0;
  SYSTEM.FREE(p); SYSTEM.FREE(cp);
  RETURN rc # 0   (* TRUE seulement si la valeur a change cette frame *)
END Checkbox;

PROCEDURE SliderInt*(label: ARRAY OF CHAR; min, max, step: INTEGER; VAR val: INTEGER): BOOLEAN;
VAR cp, p, changed: LONGINT;
BEGIN
  cp := SYSTEM.CSTR(label);
  p := SYSTEM.MALLOC(8);
  SYSTEM.POKE(p, val);
  changed := SYSTEM.CALLC(pSliderInt, 5, cp, min, max, p, step, 0, 0, 0);
  val := SYSTEM.L2I(SYSTEM.PEEK(p));
  SYSTEM.FREE(p); SYSTEM.FREE(cp);
  RETURN changed # 0
END SliderInt;

(* Barre de progression. Si modifiable, VAR value est mise a jour si l'utilisateur
   deplace la barre a la souris. *)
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

(* Edition de texte in-place dans buf (ARRAY OF CHAR). Retourne TRUE si modifie.
   Le buffer C est alloue, rempli octet par octet (CHAR = 32 bits cote Oberon),
   puis recopie dans buf. *)
PROCEDURE EditString*(VAR buf: ARRAY OF CHAR): BOOLEAN;
VAR n, i, p, f: LONGINT;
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
  f := SYSTEM.CALLC(pEditString, 2, p, n, 0, 0, 0, 0, 0, 0);
  j := 0;
  WHILE (j < n) & (ReadByte(p + j) # 0) DO
    buf[j] := CHR(SYSTEM.L2I(ReadByte(p + j)));
    INC(j)
  END;
  buf[j] := 0X;
  SYSTEM.FREE(p);
  RETURN f # 0
END EditString;

(* Combo box. itemsCsv = "item1\nitem2\n..." ; selected = index courant (VAR). *)
PROCEDURE ComboBegin*(itemsCsv: ARRAY OF CHAR; VAR selected: INTEGER; w, h: INTEGER): BOOLEAN;
VAR cp, p: LONGINT;
BEGIN
  cp := SYSTEM.CSTR(itemsCsv);
  p := SYSTEM.MALLOC(8);
  SYSTEM.POKE(p, selected);
  RETURN SYSTEM.CALLC(pComboBegin, 4, cp, p, w, h, 0, 0, 0, 0) # 0
END ComboBegin;

PROCEDURE ComboItem*(label: ARRAY OF CHAR; index: INTEGER; VAR selected: INTEGER): BOOLEAN;
VAR cp, p, clicked: LONGINT;
BEGIN
  cp := SYSTEM.CSTR(label);
  p := SYSTEM.MALLOC(8);
  SYSTEM.POKE(p, selected);
  clicked := SYSTEM.CALLC(pComboItem, 3, cp, index, p, 0, 0, 0, 0, 0);
  selected := SYSTEM.L2I(SYSTEM.PEEK(p));
  SYSTEM.FREE(p); SYSTEM.FREE(cp);
  RETURN clicked # 0
END ComboItem;

PROCEDURE ComboEnd*;
BEGIN
  SYSTEM.CALLC(pComboEnd, 0, 0, 0, 0, 0, 0, 0, 0, 0)
END ComboEnd;

BEGIN
  lib := SYSTEM.LOADLIB("oberon_gui.dll");
  IF lib = 0 THEN
    Out.String("GUI: oberon_gui.dll introuvable (verifier %OBERON_HOME%\lib dans le PATH)");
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
  pButton      := SYSTEM.SYMBOL(lib, "OG_Button");
  pLabel       := SYSTEM.SYMBOL(lib, "OG_Label");
  pLabelColored:= SYSTEM.SYMBOL(lib, "OG_LabelColored");
  pCheckbox    := SYSTEM.SYMBOL(lib, "OG_Checkbox");
  pSliderInt   := SYSTEM.SYMBOL(lib, "OG_SliderInt");
  pProgress    := SYSTEM.SYMBOL(lib, "OG_Progress");
  pEditString  := SYSTEM.SYMBOL(lib, "OG_EditString");
  pComboBegin  := SYSTEM.SYMBOL(lib, "OG_ComboBegin");
  pComboItem   := SYSTEM.SYMBOL(lib, "OG_ComboItem");
  pComboEnd    := SYSTEM.SYMBOL(lib, "OG_ComboEnd")
END GUI.
