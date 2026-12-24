# References to entities never read add nothing

A reference in content to an external parsed entity adds nothing to the document, since XMLSyntax never loads external entities.
A reference to an undeclared entity also adds nothing when XML 1.0 does not make it a well-formedness error: when the document has an external subset or parameter entity references, which may have declared it, and does not say it is standalone (<https://www.w3.org/TR/xml/#wf-entdeclared>).
Otherwise an undeclared entity is fatal, as XML 1.0 requires.
In an attribute value, a reference to an external entity is always fatal, as XML 1.0 requires (<https://www.w3.org/TR/xml/#NoExternalRefs>), and one to an unparsed entity in content is too (<https://www.w3.org/TR/xml/#textent>).
Rejected: treating every undeclared entity as fatal, which XML 1.0 does not ask of a processor that reads no external markup.
A document whose public identifier is one of the XHTML or MathML ones the HTML Standard lists gets its named character references instead, as if its external subset declared them, each standing for its characters literally (`&LT;` is the text `<`).
The table is not copied into XMLSyntax: the consumer passes HTMLParser's through `XMLNamedCharacterReferences`, and without one such references add nothing as before.
