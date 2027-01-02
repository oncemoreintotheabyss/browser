# A function declared more than once in a block is hoisted like any other

`{ function f() {} function f() {} }` in sloppy mode code binds `f` with `var` outside the block too, and each declaration assigns it as it is reached (#3691).
The owner chose to follow the engines: SpiderMonkey and JavaScriptCore both do this, and test262's `staging/sm/lexical-environment/block-scoped-functions-deprecated-redecl.js` expects it.
Rejected: the letter of ECMA-262 Annex B.3.2, by which there is no `var f`, since replacing either declaration with one would be an early error.
It looks like an oversight: tc39/ecma262 pull request 453, which allowed the duplicates in 2016, records consensus that every such declaration assigns the `var` binding.
