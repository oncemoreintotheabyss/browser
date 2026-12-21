# Style declarations cross the seam as plain data and the attribute is their only state

`element.style` and `CSS.supports()` reach the style engine through `StyleDeclarationParsing`, whose declarations are `StyleDeclaration` values: a longhand or custom property, its serialized value, and whether it is important.
The engine reads the element's `style` attribute through the seam on each access and rewrites it with `serialize(_:)` after each change, so the attribute is the only state and a script that sets the attribute is seen at once.
Rejected: a declaration block object the page owns and the engine holds a handle to, which would need the page to keep it in step with attribute changes and would put a stateful object across a seam of otherwise stateless questions.
Rejected: a CSS parser in the bindings, which would be a second implementation of what Style already parses.
The cost is a parse per access, which pages calling `element.style` in a loop pay; a cache keyed by the attribute's text can come later inside the engine without changing the seam.
