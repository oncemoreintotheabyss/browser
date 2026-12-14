# Rules are applied as the specification's text says, even where upstream IDL departs from it (`[SameObject]` on `FrozenArray`, `{}` defaulting a `record`, `WindowProxy` as a type)

Rejected: loosening rules to match common practice, because the point of the validator is to say where IDL and the specification disagree; the listed errors say what the binding generator must work around.
