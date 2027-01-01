# A page's computed style is kept until its tree, viewport, or policy changes

`PageComputedStyle` keeps the last document it styled and styles it again only once its tree's `mutationCount` moved, or its `environment` or `policy` was set.
A page's script reads many values in a row, and styling the page for each one made a page that reads in a loop quadratic.
An inline style needs no rule of its own: writing `element.style` writes the `style` attribute, which raises the count.
The tree is told apart by `DOMTree.identity`, because a page's frames have trees of their own whose counts and node IDs can be equal.
Only one document is kept, so a script that reads two frames' styles in turn styles each every time.
Rejected: restyling only what changed, which needs the change log, and that has one owner, whoever renders the page.
