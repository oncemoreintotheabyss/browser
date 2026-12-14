# Layout measures through a protocol, and the fake ships in the package

`TextMeasuring` is a protocol with two requirements, so that Layout's tests run against `FixedWidthTextMeasurer` and never depend on which fonts a machine has, and so that Layout does not need to know CoreText exists.
The fake is public and lives in the library, not in a test target, because other packages' tests need it and a test target cannot be depended on.
It runs the same paragraph code as the real one (bidi, line breaking, fitting) behind two internal seams, `FontResolving` and `RunShaping`; only fonts and shaping are arithmetic.
Its numbers are the Ahem test font's (every glyph one em square, ascent 0.8 em), which web-platform-tests already uses for exactly this reason, so expectations written against it read the way layout tests elsewhere do.
Rejected: a fake per consuming package (each would differ, and none would break lines the real way); a configurable advance per character (no test has needed it yet).
