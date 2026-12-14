# JSONTestSuite's `i_` files are not counted

RFC 8259 lets a parser accept or reject each of the 35, so none has a right answer to score; the row's upstream total is the 95 `y_` and 188 `n_` files.
An `i_` file is run too and only has to finish without a crash or a hang, and that is checked, not counted.
Rejected: counting an `i_` file as a pass whenever the parser does not crash, which would add 35 passes no behavior earned.
