# The list has no size, version, or metadata

`DisplayList` is `commands` and nothing else.
The surface size and scale factor are arguments to whoever draws it.
Fixtures live in this repo and change in the same PR as the types, so a version number would have nothing to protect.
It encodes as an object (`{ "commands": [...] }`), not a bare array, so that a field can be added later without breaking every file.
