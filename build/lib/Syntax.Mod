MODULE Syntax;
(* Tokenizer Oberon minimal pour coloration syntaxique.
 * Tokenize decoupe UNE ligne en segments (kind, start, len).
 * inComment est un etat persistant (les commentaires (* ... *) peuvent
 * couvrir plusieurs lignes). *)



CONST
  NORMAL*  = 0;   (* texte ordinaire *)
  KEYWORD* = 1;   (* mot-cle *)
  STRING*  = 2;   (* "chaine" *)
  COMMENT* = 3;   (* (* ... *) *)
  NUMBER*  = 4;   (* 123, 0FFH, 1.5 *)

TYPE
  Seg* = RECORD
    kind, start, len: INTEGER
  END;

PROCEDURE EqStr(a: ARRAY OF CHAR; VAR b: ARRAY OF CHAR): BOOLEAN;
VAR i: INTEGER;
BEGIN
  i := 0;
  WHILE (a[i] # 0X) & (b[i] # 0X) & (a[i] = b[i]) DO INC(i) END;
  RETURN (a[i] = 0X) & (b[i] = 0X)
END EqStr;

(* comparaison directe avec des litteraux : les tableaux 2D ne sont pas
 * copiables ligne par ligne dans ce dialecte (kw := keywords[i] vide). *)
PROCEDURE IsKeyword(VAR w: ARRAY OF CHAR): BOOLEAN;
BEGIN
  RETURN EqStr("MODULE", w) OR EqStr("IMPORT", w) OR EqStr("CONST", w) OR
         EqStr("TYPE", w) OR EqStr("VAR", w) OR EqStr("PROCEDURE", w) OR
         EqStr("BEGIN", w) OR EqStr("END", w) OR EqStr("IF", w) OR
         EqStr("THEN", w) OR EqStr("ELSE", w) OR EqStr("ELSIF", w) OR
         EqStr("WHILE", w) OR EqStr("DO", w) OR EqStr("FOR", w) OR
         EqStr("TO", w) OR EqStr("BY", w) OR EqStr("REPEAT", w) OR
         EqStr("UNTIL", w) OR EqStr("CASE", w) OR EqStr("OF", w) OR
         EqStr("RECORD", w) OR EqStr("ARRAY", w) OR EqStr("POINTER", w) OR
         EqStr("RETURN", w) OR EqStr("IN", w) OR EqStr("IS", w) OR
         EqStr("NIL", w) OR EqStr("DIV", w) OR EqStr("MOD", w) OR EqStr("OR", w)
END IsKeyword;

PROCEDURE AddSeg(VAR seg: ARRAY OF Seg; VAR n: INTEGER; kind, start, len: INTEGER);
BEGIN
  IF n < LEN(seg) THEN
    seg[n].kind := kind; seg[n].start := start; seg[n].len := len;
    INC(n)
  END
END AddSeg;

PROCEDURE IsLetter(c: CHAR): BOOLEAN;
BEGIN
  RETURN ((c >= 'A') & (c <= 'Z')) OR ((c >= 'a') & (c <= 'z')) OR (c = '_')
END IsLetter;

PROCEDURE IsDigit(c: CHAR): BOOLEAN;
BEGIN RETURN (c >= '0') & (c <= '9') END IsDigit;

(* Tokenize une ligne. seg = segments retournes, n = nombre de segments. *)
PROCEDURE Tokenize*(line: ARRAY OF CHAR; VAR inComment: BOOLEAN;
                    VAR seg: ARRAY OF Seg; VAR n: INTEGER);
VAR i, start: INTEGER; c: CHAR; w: ARRAY 32 OF CHAR; j: INTEGER;
BEGIN
  n := 0; i := 0;
  IF inComment THEN
    start := 0;
    WHILE (line[i] # 0X) & ~((line[i] = '*') & (line[i+1] = ')')) DO INC(i) END;
    IF line[i] # 0X THEN
      AddSeg(seg, n, COMMENT, start, i - start + 2);
      INC(i, 2);
      inComment := FALSE
    ELSE
      AddSeg(seg, n, COMMENT, start, i - start);
      RETURN  (* toute la ligne est commentaire, inComment reste TRUE *)
    END
  END;
  WHILE line[i] # 0X DO
    c := line[i];
    IF (c = CHR(32)) OR (c = CHR(9)) OR (c = CHR(13)) THEN
      (* espaces : un segment NORMAL par suite d'espaces (garde l'indentation) *)
      start := i;
      WHILE (line[i] = CHR(32)) OR (line[i] = CHR(9)) OR (line[i] = CHR(13)) DO INC(i) END;
      AddSeg(seg, n, NORMAL, start, i - start)
    ELSIF c = '"' THEN  (* debut chaine *)
      start := i; INC(i);
      WHILE (line[i] # 0X) & (line[i] # '"') DO INC(i) END;
      IF line[i] = '"' THEN INC(i) END;
      AddSeg(seg, n, STRING, start, i - start)
    ELSIF (c = '(') & (line[i+1] = '*') THEN  (* debut commentaire *) 
      start := i; INC(i, 2);
      WHILE (line[i] # 0X) & ~((line[i] = '*') & (line[i+1] = ')')) DO INC(i) END;
      IF line[i] # 0X THEN INC(i, 2) ELSE inComment := TRUE END;
      AddSeg(seg, n, COMMENT, start, i - start)
    ELSIF IsDigit(c) THEN  (* nombre *)
      start := i;
      WHILE IsDigit(line[i]) OR (line[i] = '.') OR ((line[i] >= 'A') & (line[i] <= 'F')) OR (line[i] = 'H') DO INC(i) END;
      AddSeg(seg, n, NUMBER, start, i - start)
    ELSIF IsLetter(c) THEN  (* ident ou mot-cle *)
      start := i; j := 0;
      WHILE IsLetter(line[i]) OR IsDigit(line[i]) DO
        IF j < LEN(w) - 1 THEN w[j] := line[i]; INC(j) END;
        INC(i)
      END;
      w[j] := 0X;
      IF IsKeyword(w) THEN AddSeg(seg, n, KEYWORD, start, i - start)
      ELSE AddSeg(seg, n, NORMAL, start, i - start) END
    ELSE  (* operateur / ponctuation : 1 caractere *)
      AddSeg(seg, n, NORMAL, i, 1);
      INC(i)
    END
  END
END Tokenize;

END Syntax.
