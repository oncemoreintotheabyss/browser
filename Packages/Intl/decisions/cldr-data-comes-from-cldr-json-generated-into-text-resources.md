# CLDR data comes from cldr-json, generated into text resources

`script/generate-locale-data` reads CLDR's JSON release (unicode-org/cldr-json, a pinned tag) and writes one plain text file per table under `Sources/Intl/Resources/`, read once through `Bundle.module`, as JSRegExp does with the UCD.
Rejected: CLDR's XML, which needs an XML parser in the script for the same content.
Rejected: Swift literals, which break the 400-line file limit.
Rejected: the system's ICU data, which the SDK does not expose and which changes with the operating system.
Only rules whose two sides are language identifiers are kept: a type such as `i-klingon` or a replacement such as `en-x-i-default` can never match or come from a structurally valid tag.
