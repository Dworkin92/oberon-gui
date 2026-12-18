MODULE OberonIDE;
(* Mini IDE Oberon : editeur de code + Compiler + Lancer + console.
 * La compilation/execution passe par SYSTEM.CAPTURE (sous-processus obc/obvm),
 * les erreurs et la sortie sont affiches dans la fenetre console. *)

IMPORT GUI, SYSTEM, Files, Strings, Out;

CONST MaxCode = 8192;
     MaxLog  = 4096;

VAR code: ARRAY MaxCode OF CHAR;   (* source en cours d'edition *)
    log: ARRAY MaxLog OF CHAR;     (* console : erreurs + sortie *)
    out, err: ARRAY 512 OF CHAR;
    rc: LONGINT;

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
  AppendStr(code, "BEGIN"); AppendNL(code);
  AppendStr(code, "  Out.String(""hello from IDE""); Out.Ln"); AppendNL(code);
  AppendStr(code, "END Test."); AppendNL(code)
END InitCode;

(* Ecrit code dans le fichier name. Retourne TRUE si OK. *)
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
  IF err[0] # 0X THEN Log(err) END;
  Log("exit code = ")
END Run;

BEGIN
  InitCode;
  ResetLog;
  Log("OberonIDE pret. Edite le code, puis Compiler / Lancer.");

  IF GUI.Init(900, 600, "OberonIDE") # 0 THEN HALT(1) END;
  GUI.SetBgColor(GUI.RGB(24, 26, 32));

  WHILE ~GUI.ShouldClose() DO
    GUI.BeginFrame();

    (* --- fenetre editeur --- *)
    IF GUI.WindowBegin("Editeur", 20, 20, 560, 400,
                       GUI.WINDOW_BORDER + GUI.WINDOW_MOVABLE + GUI.WINDOW_TITLE) THEN
      GUI.LayoutRowStatic(24, 120, 3);
      IF GUI.Button("Compiler") THEN Compile END;
      IF GUI.Button("Lancer") THEN Run END;
      IF GUI.Button("Effacer log") THEN ResetLog END;
      GUI.LayoutRowStatic(300, 520, 1);
      GUI.TextEdit(code)
    END;
    GUI.WindowEnd();

    (* --- fenetre console --- *)
    IF GUI.WindowBegin("Console", 20, 440, 560, 140,
                       GUI.WINDOW_BORDER + GUI.WINDOW_MOVABLE + GUI.WINDOW_TITLE) THEN
      GUI.LabelWrap(log)
    END;
    GUI.WindowEnd();

    GUI.EndFrame()
  END;
  GUI.Shutdown()
END OberonIDE.
