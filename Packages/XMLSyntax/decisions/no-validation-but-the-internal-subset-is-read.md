# No validation, but the internal subset is read

XMLSyntax does not validate: it never checks a document against its DTD, XML Schema, or anything else.
It still parses the internal DTD subset, for internal general entity declarations and attribute defaults, as browsers do, since documents rely on both.
Element, attribute-list, and notation declarations are checked for well-formedness and otherwise ignored, except for the attribute defaults.
Rejected: validation, which browsers do not do and which is a large part of libxml2's attack surface.
