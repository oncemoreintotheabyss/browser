# References to entities never read add nothing

A reference in content to an external parsed entity adds nothing to the document, since XMLSyntax never loads external entities.
A reference to an undeclared entity also adds nothing when XML 1.0 does not make it a well-formedness error: when the document has an external subset or parameter entity references, which may have declared it, and does not say it is standalone (<https://www.w3.org/TR/xml/#wf-entdeclared>).
Otherwise an undeclared entity is fatal, as XML 1.0 requires.
In an attribute value, a reference to an external entity is always fatal, as XML 1.0 requires (<https://www.w3.org/TR/xml/#NoExternalRefs>), and one to an unparsed entity in content is too (<https://www.w3.org/TR/xml/#textent>).
Rejected: treating every undeclared entity as fatal, which XML 1.0 does not ask of a processor that reads no external markup.
The XHTML and MathML public identifiers, whose named character references the HTML Standard supplies, are #2853.
