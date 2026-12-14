# Only something that starts with an identifier is tried as a declaration inside a block

The specification tries everything as a declaration first and falls back to a rule.
Anything else fails the first step of "consume a declaration", so going straight to the rule gives the same result without parsing it twice.
