# Out of scope: XML 1.1, XInclude, XPath, XSLT, catalogs, and recovery

XMLSyntax does not implement XML 1.1 or Namespaces in XML 1.1, which no browser supports.
It does not implement validation, XInclude, XPath, XPointer, XSLT, or XML catalogs, which are outside what a browser's XML parser does.
It has no recover mode (see the decision on strictness).
The W3C suite's XML 1.1 and Namespaces 1.1 tests are reported as not supported, with this decision as the reason, and still count toward the row's upstream total.
