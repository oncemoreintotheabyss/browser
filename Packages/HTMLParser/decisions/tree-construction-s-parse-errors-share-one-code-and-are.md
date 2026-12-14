# Tree construction's parse errors share one code and are not compared in conformance

The specification says only "parse error" for them, so they are reported as `HTMLParseErrorCode.treeConstruction`, located at the end of the token being processed.
The one exception has a code in the specification: `non-void-html-element-start-tag-with-trailing-solidus`, located at the start tag.
The tree-construction tests list errors as free text whose count is known to differ between implementations, so the ratchet compares trees only.
Rejected: inventing a code per error site (dozens of names nobody else uses), and not reporting them at all (a developer tool wants to know that an end tag was ignored).
