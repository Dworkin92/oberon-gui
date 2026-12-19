MODULE Test;
IMPORT Out;

(* demo coloration *)
VAR n: INTEGER;

BEGIN
  n := 42;
  IF n > 0 THEN
    Out.String("positif"); Out.Ln
  END
END Test.
