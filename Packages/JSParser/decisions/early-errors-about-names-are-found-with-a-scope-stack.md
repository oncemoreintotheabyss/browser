# Early errors about names are found with a scope stack that is thrown away

Each scope keeps three sets (lexical, `var`, repeatable functions), following the rules of VarDeclaredNames and LexicallyDeclaredNames.
It is not the scope analysis the compiler needs; see "What the compiler will need".
