# Names are stored as strings, not interned

Chosen: element and attribute names, prefixes, and namespaces are `String`s in the element's side record.

Rejected for now: interning them as small integers ("atoms") so that comparing names is comparing integers.
Swift stores strings of up to 15 bytes of UTF-8 inline, which covers every HTML, SVG, and MathML element name and nearly every attribute name, so comparing them touches no heap and no reference counts.
Interning is a storage-private change that can be made later without touching the API, if selector matching shows it matters; add it to the benchmark first.
