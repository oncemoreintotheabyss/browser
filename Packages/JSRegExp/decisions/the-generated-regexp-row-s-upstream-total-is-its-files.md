# The generated RegExp row's upstream total is its files, one test each

A pattern means the same in strict and sloppy code, and the row runs every file in its two directories, so upstream equals ran.
`unicodeSets/generated` is checked but not reported, since JSInterpreter's row counts it.
The rest of `built-ins/RegExp` is not added as unrun files: JSInterpreter's `test262 built-ins` row already counts it, and counting it twice would inflate the JavaScript area.
