MODULE PreviewTest;
(* Test isole : le panneau apercu colore seul (Syntax + LabelColored + RowDynamic). *)
IMPORT GUI, Syntax, Out;
VAR code: ARRAY 2048 OF CHAR;
    colKw, colStr, colCmt, colNum, colNorm: LONGINT;
PROCEDURE CopyRange(src: ARRAY OF CHAR; start, len: INTEGER; VAR dst: ARRAY OF CHAR);
VAR i, j: INTEGER;
BEGIN
  j := 0; i := start;
  WHILE (i < start + len) & (src[i] # 0X) & (j < LEN(dst) - 1) DO
    dst[j] := src[i]; INC(i); INC(j)
  END;
  dst[j] := 0X
END CopyRange;
PROCEDURE ColOf(kind: INTEGER): LONGINT;
BEGIN
  CASE kind OF
    Syntax.KEYWORD: RETURN colKw
  | Syntax.STRING:  RETURN colStr
  | Syntax.COMMENT: RETURN colCmt
  | Syntax.NUMBER:  RETURN colNum
  ELSE RETURN colNorm
  END
END ColOf;
PROCEDURE Preview;
VAR seg: ARRAY 64 OF Syntax.Seg; n, i, k, ls, ll: INTEGER; inComment: BOOLEAN;
    line, tmp: ARRAY 256 OF CHAR;
BEGIN
  inComment := FALSE; i := 0;
  WHILE code[i] # 0X DO
    ls := i; ll := 0;
    WHILE (code[i] # 0X) & (code[i] # CHR(10)) DO INC(i); INC(ll) END;
    CopyRange(code, ls, ll, line);
    IF code[i] = CHR(10) THEN INC(i) END;
    Syntax.Tokenize(line, inComment, seg, n);
    IF n = 0 THEN
      GUI.LayoutRowBegin(16, 1); GUI.LayoutRowPush(8); GUI.LabelColored(" ", colNorm)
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
  code := "MODULE Test;\nVAR n: INTEGER; (* demo *)\nBEGIN\n  n := 42;\n  IF n > 0 THEN Out.String(""oui"") END\nEND Test.\n";
  colNorm := GUI.RGB(210,210,210); colKw := GUI.RGB(130,170,255);
  colStr := GUI.RGB(130,220,130); colCmt := GUI.RGB(140,140,140); colNum := GUI.RGB(235,170,90);
  IF GUI.Init(600, 400, "PreviewTest") # 0 THEN HALT(1) END;
  Out.String("init ok, boucle..."); Out.Ln;
  WHILE ~GUI.ShouldClose() DO
    GUI.BeginFrame();
    Out.String("frame begin"); Out.Ln;
    IF GUI.WindowBegin("Apercu", 20, 20, 560, 360, GUI.WINDOW_BORDER + GUI.WINDOW_TITLE) THEN
      Out.String("window ok, preview..."); Out.Ln;
      Preview();
      Out.String("preview ok"); Out.Ln
    END;
    GUI.WindowEnd();
    GUI.EndFrame();
    Out.String("frame end"); Out.Ln
  END;
  GUI.Shutdown()
END PreviewTest.
