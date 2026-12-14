# Scope analysis is a pass over the finished tree, not part of the parser

References can only be resolved once every declaration is known, and arrow parameters are only known to be parameters at the `=>`; a pass over the tree sees both for free and leaves the parser's contract alone.
It costs one more walk.
Rejected: keeping the parser's own redeclaration scopes (`JSParserScope`), which see declarations but not references, and are torn down as the parse moves on.
