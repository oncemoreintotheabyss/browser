# The document's CSP decides its inline scripts and styles

(issue 669): `DocumentInlinePolicy` asks the client's CSP list "should element's inline behavior be blocked?" for each inline script (`PageScriptRunner(allowsInlineScript:)`), `style` element, and `style` attribute (Style's `InlineStylePolicy`, through `PagePreparation` and `RenderedPage`).
Elements count as parser-inserted, and the nonce is the `nonce` attribute's value.
A document with no policies skips the checks.
Violations are dropped until #671.
Rejected: removing blocked elements and attributes from the tree before styling (scripts would see a different document).
