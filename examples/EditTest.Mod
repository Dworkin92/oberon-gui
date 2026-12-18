MODULE EditTest;
(* Test isole : un TextEdit multiligne seul. *)
IMPORT GUI;
VAR code: ARRAY 2048 OF CHAR;
BEGIN
  code := "MODULE Test;\nBEGIN\nEND Test.\n";
  IF GUI.Init(600, 400, "EditTest") # 0 THEN HALT(1) END;
  WHILE ~GUI.ShouldClose() DO
    GUI.BeginFrame();
    IF GUI.WindowBegin("Ed", 20, 20, 560, 360, GUI.WINDOW_BORDER + GUI.WINDOW_TITLE) THEN
      GUI.LayoutRowStatic(300, 520, 1);
      GUI.TextEdit(code)
    END;
    GUI.WindowEnd();
    GUI.EndFrame()
  END;
  GUI.Shutdown()
END EditTest.
