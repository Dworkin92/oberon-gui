MODULE HelloGUI;
(* Premier test de GUI.Mod : fenetre avec label, bouton, checkbox, slider. *)

IMPORT GUI, Out, SYSTEM;

VAR checked: BOOLEAN;
    volume: INTEGER;
    vol: LONGINT;
    buf: ARRAY 64 OF CHAR;
    clicks: INTEGER;

BEGIN
  IF GUI.Init(640, 480, "HelloGUI - Oberon") # 0 THEN
    Out.String("Init failed"); Out.Ln; HALT(1)
  END;
  GUI.SetBgColor(GUI.RGB(30, 40, 60));
  checked := FALSE;
  volume := 50;
  buf := "edit me";
  clicks := 0;

  WHILE ~GUI.ShouldClose() DO
    GUI.BeginFrame();
    IF GUI.WindowBegin("Demo", 40, 40, 320, 260,
                       GUI.WINDOW_BORDER + GUI.WINDOW_MOVABLE + GUI.WINDOW_TITLE) THEN
      GUI.LayoutRowStatic(30, 280, 1);
      GUI.Label("Hello from Oberon!");
      IF GUI.Button("Click me") THEN
        INC(clicks);
        Out.String("click #"); Out.Int(clicks, 0); Out.Ln
      END;
      GUI.LabelColored("clicks = ", GUI.RGB(255, 200, 60));
      IF GUI.Checkbox("enable sound", checked) THEN
        Out.String("checked=");
        IF checked THEN Out.String("true") ELSE Out.String("false") END;
        Out.Ln
      END;
      IF GUI.SliderInt("volume", 0, 100, 5, volume) THEN
        Out.String("volume="); Out.Int(volume, 0); Out.Ln
      END;
      IF GUI.EditString(buf) THEN
        Out.String("buf="); Out.String(buf); Out.Ln
      END;
      vol := volume;
      GUI.Progress(vol, 100, TRUE);
      volume := SYSTEM.L2I(vol)
    END;
    GUI.WindowEnd();
    GUI.EndFrame()
  END;
  GUI.Shutdown();
  Out.String("bye"); Out.Ln
END HelloGUI.
