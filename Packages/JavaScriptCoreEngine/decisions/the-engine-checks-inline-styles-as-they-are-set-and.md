# The engine checks inline styles as they are set and the page keeps what it blocked

The bindings ask the page's `InlineStyleChecking` about each connected `style` element whose text they have not checked, and each `style` attribute markup or `setAttribute()` set, before each script and after each mutation, as nonce hiding looks for its elements.
Only the bindings know that a `style` attribute's new value came from `element.style`, which no policy checks, so they tell the page when an attribute applies again.
Rejected: the page checking as it styles the document, because it cannot tell the CSSOM's writes from markup's, would block a style set before its policy came, and has no moment to fire a violation once.
Rejected: the engine telling the page what is blocked through the `DocumentHost`, because `ComputedStyleReading` is given a tree and no host.
An element another document made is checked as it is connected to the window's document, since a document without a window has no policy.
Without the page's checks, `style` elements fire no `load`: looking for them on every mutation is a cost no page run has needed yet.
