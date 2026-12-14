# css-parsing-tests is the parser's suite, for component values only

It is the suite tinycss2 and Servo's cssparser use, and it is plain JSON.
Its rule and declaration files follow the 2021 draft, so they are not run; hand-written fixtures cover rules and declarations.
Rejected: converting our results back into the 2021 shapes to run those files, which would test the conversion more than the parser.
