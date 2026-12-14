# A class prefix selector asks the tree for a class satisfying a condition the matcher supplies

(issue 1103).
The prefix rule (at least one character after the prefix, and not a hyphen) is the specification's, the same for every host, so it lives in the matcher; the tree only lists its classes.
In quirks mode the class is lowercased and the prefix is not, as wpt's quirks file expects; Selectors Level 5 says nothing about case.
The requirement has a default that answers `false`, so Style's conformer compiles unchanged and matches no class prefix selector until it implements it.
Rejected: a requirement returning every class, which allocates on the matching path; and a prefix-test requirement, which would put the rule in every conformer.
