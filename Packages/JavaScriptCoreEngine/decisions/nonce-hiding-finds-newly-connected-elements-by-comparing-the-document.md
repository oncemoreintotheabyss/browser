# Nonce hiding finds newly connected elements by comparing the document with the last look

HTML hides a nonce in the insertion steps of the element that becomes connected.
The bindings have no single insertion point (the mutation methods, `innerHTML` and its kin, ranges, and text editing each change the tree, and the parser tells them nothing), so `hideConnectedNonces()` keeps the HTML, SVG, and MathML elements connected at its last look and hides the nonces of those connected since, after each mutation and before each script, as the link bindings find newly connected `link` elements.
A nonce set on an element already connected stays visible, as the insertion steps say, since the element is not newly connected.
Only a host with a `ContentSecurityPolicyDelivery` is walked, and the page is asked only when a newly connected element has a nonce, so a page without the seam pays nothing and one with it a walk of the document per mutation.
Rejected: hiding in each mutation method, for the inserted nodes only, which misses the parser's elements and every path that inserts through markup.
Rejected: caching the page's answer per document, which would make the engine keep a copy of the page's policies.
