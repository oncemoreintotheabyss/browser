# The extended attribute syntaxes are those the specification now lists: no arguments, argument list, identifier, string, integer, decimal, wildcard, identifier list, integer list, named argument list

The parser first collects an extended attribute's tokens by the generic `ExtendedAttribute` production, as the grammar says, then sorts them into a syntax with a parser over just those tokens.
