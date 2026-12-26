# innerText reads the text content, as a non-CSS user agent's does

`innerText` and `outerText` return the element's descendant text content, which HTML gives for an element that is not being rendered and for a non-CSS user agent.
The rendered text collection steps need each node's computed `display`, `visibility`, and `white-space`, and a layout box for table cells and line breaks; the bindings have no layout, and `getComputedStyle()` answers only through the host's seam.
Rejected: approximating the rendered text from the user agent style sheet's defaults by tag name, which would be a second, partial implementation of what Style and Layout own.
The setters need no rendering, so they are HTML's own.
