# Never fetch external entities or DTDs

XMLSyntax never loads an external entity, an external DTD subset, or anything else named by a system identifier, and there is no option to turn loading on.
A reference to an external entity is not expanded.
The XHTML and MathML public identifiers map to the HTML Standard's built-in list of named character references instead, as the standard's XML parser section says.
This closes XML external entity attacks (file, http, and parameter entities) by construction rather than by configuration.
Rejected: loading behind a flag, which is how XXE vulnerabilities happen in libraries that offer it.
