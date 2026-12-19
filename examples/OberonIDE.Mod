MODULE OberonIDE;
(* Mini IDE Oberon : editeur + Compiler + Lancer + console + APERCU COLORE.
 * L'editeur (GUI.TextEdit) n'est pas colore par Nuklear : le panneau de droite
 * montre le code tokenize et colore par Syntax.Mod, ligne par ligne. *)

IMPORT GUI, SYSTEM, Files, Strings, Syntax, Out;

CONST MaxCode = 8192;
     MaxLog  = 4096;
     MaxSeg  = 64;

VAR code: ARRAY MaxCode OF CHAR;
    log: ARRAY MaxLog OF CHAR;
    out, err: ARRAY 512 OF CHAR;
    rc: LONGINT;
    quit: BOOLEAN;

(* couleurs de la coloration *)
VAR colNormal, colKeyword, colString, colComment, colNumber: LONGINT;
VAR filename: ARRAY 128 OF CHAR;      (* fichier courant *)
    showFileDlg: BOOLEAN;             (* fenetre Ouvrir/Sauvegarder Sous *)
    fileDlgSave: BOOLEAN;              (* TRUE = Sauvegarder Sous, FALSE = Ouvrir *)
    btnLabel: ARRAY 16 OF CHAR;
    dirEntries: ARRAY 4096 OF CHAR;      (* listing du repertoire courant *)
    entry: ARRAY 256 OF CHAR;
    dirCount, i, j: INTEGER;

PROCEDURE AppendStr(VAR dst: ARRAY OF CHAR; s: ARRAY OF CHAR);
BEGIN Strings.Append(dst, s) END AppendStr;

PROCEDURE AppendNL(VAR dst: ARRAY OF CHAR);
VAR nl: ARRAY 2 OF CHAR;
BEGIN nl[0] := CHR(10); nl[1] := 0X; Strings.Append(dst, nl) END AppendNL;

PROCEDURE ResetLog;
BEGIN log := "" END ResetLog;

PROCEDURE Log(s: ARRAY OF CHAR);
BEGIN Strings.Append(log, s); AppendNL(log) END Log;

PROCEDURE InitCode;
BEGIN
  code := "";
  AppendStr(code, "MODULE Test;"); AppendNL(code);
  AppendStr(code, "IMPORT Out;"); AppendNL(code);
  AppendNL(code);
  AppendStr(code, "(* demo coloration *)"); AppendNL(code);
  AppendStr(code, "VAR n: INTEGER;"); AppendNL(code);
  AppendNL(code);
  AppendStr(code, "BEGIN"); AppendNL(code);
  AppendStr(code, "  n := 42;"); AppendNL(code);
  AppendStr(code, "  IF n > 0 THEN"); AppendNL(code);
  AppendStr(code, "    Out.String(""positif""); Out.Ln"); AppendNL(code);
  AppendStr(code, "  END"); AppendNL(code);
  AppendStr(code, "END Test."); AppendNL(code)
END InitCode;

PROCEDURE SaveCode(name: ARRAY OF CHAR): BOOLEAN;
VAR f: Files.File; i: INTEGER;
BEGIN
  f := Files.Create(name);
  IF f = NIL THEN RETURN FALSE END;
  i := 0;
  WHILE code[i] # 0X DO
    Files.WriteByte(f, ORD(code[i]));
    INC(i)
  END;
  Files.Close(f);
  RETURN TRUE
END SaveCode;

(* Charge le fichier name dans code. Retourne TRUE si OK. *)
PROCEDURE LoadCode(name: ARRAY OF CHAR): BOOLEAN;
VAR f: Files.File; c, i: INTEGER;
BEGIN
  f := Files.Open(name);
  IF f = NIL THEN RETURN FALSE END;
  i := 0;
  c := Files.ReadByte(f);
  WHILE (c >= 0) & (i < MaxCode - 1) DO
    code[i] := CHR(c);
    INC(i);
    c := Files.ReadByte(f)
  END;
  code[i] := 0X;
  Files.Close(f);
  RETURN TRUE
END LoadCode;

PROCEDURE Nouveau;
BEGIN
  InitCode;
  filename := "SansTitre.Mod";
  ResetLog;
  Log(">> Nouveau fichier (SansTitre.Mod)")
END Nouveau;

PROCEDURE Ouvrir;
BEGIN
  IF LoadCode(filename) THEN
    Log("ouvert: "); Log(filename)
  ELSE
    Log("lecture impossible: "); Log(filename)
  END
END Ouvrir;

PROCEDURE Sauvegarder;
BEGIN
  IF SaveCode(filename) THEN
    Log("sauvegarde: "); Log(filename)
  ELSE
    Log("ecriture impossible: "); Log(filename)
  END
END Sauvegarder;

PROCEDURE Compile;
BEGIN
  ResetLog;
  IF ~SaveCode("Test.Mod") THEN Log("erreur: cannot write Test.Mod"); RETURN END;
  rc := SYSTEM.CAPTURE("obc Test.Mod", out, err);
  IF err[0] # 0X THEN Log(err) END;
  IF rc = 0 THEN Log("compilation OK -> Test.obc") ELSE Log("compilation FAILED") END
END Compile;

PROCEDURE Run;
BEGIN
  IF ~Files.Exists("Test.obc") THEN Log("pas de Test.obc : compile d'abord"); RETURN END;
  rc := SYSTEM.CAPTURE("obvm Test.obc", out, err);
  IF out[0] # 0X THEN Log(out) END;
  IF err[0] # 0X THEN Log(err) END
END Run;

(* ---- apercu colore -------------------------------------------------------- *)

PROCEDURE CopyStr(src: ARRAY OF CHAR; VAR dst: ARRAY OF CHAR);
VAR i: INTEGER;
BEGIN
  i := 0;
  WHILE (src[i] # 0X) & (i < LEN(dst) - 1) DO
    dst[i] := src[i]; INC(i)
  END;
  dst[i] := 0X
END CopyStr;

PROCEDURE CopyRange(src: ARRAY OF CHAR; start, len: INTEGER; VAR dst: ARRAY OF CHAR);
VAR i, j: INTEGER;
BEGIN
  j := 0;
  i := start;
  WHILE (i < start + len) & (src[i] # 0X) & (j < LEN(dst) - 1) DO
    dst[j] := src[i]; INC(i); INC(j)
  END;
  dst[j] := 0X
END CopyRange;

PROCEDURE ColOf(kind: INTEGER): LONGINT;
BEGIN
  CASE kind OF
    Syntax.KEYWORD: RETURN colKeyword
  | Syntax.STRING:  RETURN colString
  | Syntax.COMMENT: RETURN colComment
  | Syntax.NUMBER:  RETURN colNumber
  ELSE RETURN colNormal
  END
END ColOf;

PROCEDURE Preview;
VAR seg: ARRAY MaxSeg OF Syntax.Seg;
    n, i, k, ls, ll: INTEGER;
    inComment: BOOLEAN;
    line, tmp: ARRAY 256 OF CHAR;
BEGIN
  inComment := FALSE;
  i := 0;
  WHILE code[i] # 0X DO
    (* extrait la ligne i *)
    ls := i; ll := 0;
    WHILE (code[i] # 0X) & (code[i] # CHR(10)) DO INC(i); INC(ll) END;
    CopyRange(code, ls, ll, line);
    IF code[i] = CHR(10) THEN INC(i) END;
    (* tokenize et affiche la ligne coloree *)
    Syntax.Tokenize(line, inComment, seg, n);
    IF n = 0 THEN
      GUI.LayoutRowBegin(16, 1);
      GUI.LayoutRowPush(8); GUI.LabelColored(" ", colNormal)
    ELSE
      GUI.LayoutRowBegin(16, n);
      FOR k := 0 TO n - 1 DO
        CopyRange(line, seg[k].start, seg[k].len, tmp);
        GUI.LayoutRowPush(GUI.TextWidth(tmp) + 2);
        GUI.LabelColored(tmp, ColOf(seg[k].kind))
      END
    END;
    GUI.LayoutRowEnd()
  END
END Preview;

BEGIN
  InitCode;
  filename := "Test.Mod";
  showFileDlg := FALSE;
  fileDlgSave := FALSE;
  ResetLog;
  Log("OberonIDE pret.");
  colNormal  := GUI.RGB(210, 210, 210);
  colKeyword := GUI.RGB(130, 170, 255);
  colString  := GUI.RGB(130, 220, 130);
  colComment := GUI.RGB(140, 140, 140);
  colNumber  := GUI.RGB(235, 170, 90);

  IF GUI.Init(1000, 600, "OberonIDE") # 0 THEN HALT(1) END;
  GUI.SetBgColor(GUI.RGB(24, 26, 32));

  WHILE ~GUI.ShouldClose() & ~quit DO
    GUI.BeginFrame();

    (* fenetre racine plein ecran (requis par la menubar), puis menus *)
    IF GUI.RootBegin(1000, 600) THEN
      GUI.MenuBarBegin();
      IF GUI.MenuBegin("Fichier", 160, 160) THEN
        IF GUI.MenuItem("Nouveau") THEN Nouveau END;
        IF GUI.MenuItem("Ouvrir") THEN showFileDlg := TRUE; fileDlgSave := FALSE END;
        IF GUI.MenuItem("Sauvegarder") THEN Sauvegarder END;
        IF GUI.MenuItem("Sauvegarder Sous") THEN showFileDlg := TRUE; fileDlgSave := TRUE END;
        IF GUI.MenuItem("Quitter") THEN quit := TRUE END;
        GUI.MenuEnd()
      END;
      IF GUI.MenuBegin("Projet", 160, 120) THEN
        IF GUI.MenuItem("Compiler") THEN Compile END;
        IF GUI.MenuItem("Lancer") THEN Run END;
        IF GUI.MenuItem("Effacer log") THEN ResetLog END;
        GUI.MenuEnd()
      END;
      IF GUI.MenuBegin("Aide", 140, 80) THEN
        IF GUI.MenuItem("A propos") THEN Log("OberonIDE - GUI 100% Oberon (SDL2+Nuklear via FFI)") END;
        GUI.MenuEnd()
      END;
      GUI.MenuBarEnd();
      GUI.RootEnd()
    END;

    (* --- editeur (gauche) --- *)
    IF GUI.WindowBegin("Editeur", 10, 40, 480, 400,
                       GUI.WINDOW_BORDER + GUI.WINDOW_MOVABLE + GUI.WINDOW_TITLE) THEN
      GUI.LayoutRowStatic(24, 120, 3);
      IF GUI.Button("Compiler") THEN Compile END;
      IF GUI.Button("Lancer") THEN Run END;
      IF GUI.Button("Effacer log") THEN ResetLog END;
      GUI.LayoutRowStatic(330, 440, 1);
      GUI.TextEdit(code)
    END;
    GUI.WindowEnd();

    (* --- apercu colore (droite) --- *)
    IF GUI.WindowBegin("Apercu colore", 500, 40, 490, 400,
                       GUI.WINDOW_BORDER + GUI.WINDOW_MOVABLE + GUI.WINDOW_TITLE) THEN
      Preview()
    END;
    GUI.WindowEnd();

    (* --- dialogue Ouvrir / Sauvegarder Sous --- *)
    IF showFileDlg THEN
      IF GUI.WindowBegin("Nom du fichier", 260, 180, 420, 320,
                         GUI.WINDOW_BORDER + GUI.WINDOW_TITLE) THEN
        GUI.LayoutRowStatic(22, 300, 1);
        IF fileDlgSave THEN GUI.Label("Sauvegarder sous:") ELSE GUI.Label("Ouvrir:") END;
        GUI.LayoutRowStatic(26, 400, 1);
        GUI.EditString(filename);
        (* liste des fichiers du repertoire courant *)
        IF GUI.GroupBegin("Fichiers (repertoire courant)", 150) THEN
          dirCount := GUI.ListDir(".", dirEntries);
          i := 0;
          WHILE i < dirCount DO
            (* extrait l'entree i (separee par \n) *)
            j := 0;
            WHILE (dirEntries[i] # 0X) & (dirEntries[i] # CHR(10)) DO
              entry[j] := dirEntries[i]; INC(i); INC(j)
            END;
            entry[j] := 0X;
            IF dirEntries[i] = CHR(10) THEN INC(i) END;
            IF GUI.Selectable(entry, FALSE) THEN
              CopyStr(entry, filename);
              Log("selection: "); Log(filename)
            END
          END
        END;
        GUI.GroupEnd();
        GUI.LayoutRowStatic(26, 190, 2);
        IF fileDlgSave THEN btnLabel := "Sauvegarder" ELSE btnLabel := "Ouvrir" END;
        IF GUI.Button(btnLabel) THEN
          IF fileDlgSave THEN Sauvegarder ELSE Ouvrir END;
          showFileDlg := FALSE
        END;
        IF GUI.Button("Annuler") THEN showFileDlg := FALSE END
      END;
      GUI.WindowEnd()
    END;

    (* --- console (bas) --- *)
    IF GUI.WindowBegin("Console", 10, 450, 980, 140,
                       GUI.WINDOW_BORDER + GUI.WINDOW_MOVABLE + GUI.WINDOW_TITLE) THEN
      GUI.LabelWrap(log)
    END;
    GUI.WindowEnd();

    GUI.EndFrame()
  END;
  GUI.Shutdown()
END OberonIDE.
