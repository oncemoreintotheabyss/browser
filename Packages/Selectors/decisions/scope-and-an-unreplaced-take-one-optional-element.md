# `:scope` and an unreplaced `&` take one optional element

Without it they represent the document's root element, as the specifications say.
A virtual scoping root (a document fragment or shadow root, section 8.4) is not supported: `SelectorMatcher.scope` is an element.
Inside `:has()`, `:scope` is still the matcher's scope and not the anchor, which is what wpt expects.
