# The built-ins coverage check reads the specs' ecmarkup biblios

`BuiltinsCoverageTests` takes its list of what ECMA-262 and ECMA-402 define from the biblio each spec's build publishes, `@tc39/ecma262-biblio` and `@tc39/ecma402-biblio`, which `script/bootstrap` downloads as npm tarballs pinned by version and SHA-256 (no npm runs).
webref does not cover ECMAScript, and the biblios are the only machine-readable index of every clause; ECMA-402's has no `built-in function` entries, so clause titles that are property paths are what both are read for.
Parsing the specs' HTML sources was rejected: it needs an HTML parser in this package's tests for what the biblio already gives as JSON.
Writing the list of built-ins by hand was rejected: it would not change when the spec does, which is the point of the check.
A clause titled by a name alone is a built-in only under "Value Properties of the Global Object", since elsewhere such a title is an abstract operation; the global functions come from `built-in function` entries.
What exists is asked of a fresh realm from script (`Tests/Fixtures/BuiltinsCoverage/implemented.js`), the way a page would find it, rather than from the interpreter's Swift tables.
A gap list's module is the section two levels down in ECMA-262 (`23.1 Array Objects`) and one in ECMA-402 (`10 Collator Objects`), each spec's level for one kind of object.
