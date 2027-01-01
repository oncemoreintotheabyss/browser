# A document's stylesheets load at once

`DocumentStylesheets.authorStylesheets(in:document:loader:policy:)` reads the document's `style` and `link` elements into `PendingStylesheet`s first, then loads them all in one task group (`load(in:document:loader:)`) and puts them back in tree order before applying `media`, so a page waits for its slowest stylesheet rather than the sum (issue 465).
The `@import`s inside one stylesheet load at once too, each taking its rule's place however they finish (issue 707).
What was loaded is kept by a link's URL or a `style` element's text (`LoadedStylesheets`), so a stylesheet the document has twice loads once, and a script's change that moves or removes one needs no waiting to apply (issue 4072).
Rejected: a loader that answers without waiting, for `getComputedStyle()`, which would need a second way to read `@import`s.
Rejected: handing the loader the whole list up front; a task group needs no change to `StylesheetLoading`.
