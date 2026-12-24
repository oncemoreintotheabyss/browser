# The JavaScript objects live in JSInterpreter, the algorithms here

This package works on plain Swift values (strings, numbers, records) and JSInterpreter depends on it, as it depends on JSNumerics, to build `Intl`'s constructors and prototypes.
Rejected: this package depending on JSInterpreter and installing the objects into a realm itself, which would need a seam for installers and would tie ECMA-402's algorithms to one engine.
Rejected: everything inside JSInterpreter, as Temporal is, which would put a large body of locale code, its generated data, and its tests into the engine package.
