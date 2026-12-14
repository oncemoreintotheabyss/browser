# An extended attribute that the grammar accepts but that matches none of the specification's syntaxes (such as `[X=(1.5)]` or `[X=("a", "b")]`) is kept with an `.unrecognized` value and reported as an error with the rule `extended-attribute-syntax`

Its definition still parses.
Rejected: a warning, because a binding cannot interpret it; a syntax error that drops the definition, because the grammar accepts it.
