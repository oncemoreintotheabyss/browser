# Property names are checked against the Unicode data, not ICU's lookup

The specification requires exact spellings (UnicodeMatchPropertyValue: case, `_`, and `-` all count; no `Is` prefix) and forbids names it does not list.
ICU's `u_getPropertyValueEnum` matches loosely and knows ISO 15924 scripts Unicode does not encode.
Binary property names are Table 66 and 67 of the specification, written out in `BinaryPropertyNames.swift`; General_Category and Script values come from `PropertyValueAliases.txt`.
