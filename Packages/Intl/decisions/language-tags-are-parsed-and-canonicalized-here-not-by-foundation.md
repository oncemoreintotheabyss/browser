# Language tags are parsed and canonicalized here, not by Foundation

`LanguageTag` parses UTS 35's grammar itself and will replace aliases from CLDR data bundled with the package.
Rejected: Foundation's `Locale.identifier(.bcp47, from:)`.
It accepts tags ECMA-402 rejects, so it cannot be IsStructurallyValidLanguageTag.
Its canonical forms come from the system's ICU and so vary with the operating system's version, and on macOS 27 they miss aliases test262 expects (`sgn-GR` to `gss`, `sh` to `sr-Latn`, `und-Qaai` to `und-Zinh`).
Foundation stays the source for what needs locale data at scale: formatting, collation, segmentation.
