# A document's stylesheets load at once

`DocumentStylesheets.authorStylesheets(in:document:loader:policy:)` reads the document's `style` and `link` elements into `PendingStylesheet`s first, then loads them all in one task group and puts them back in tree order before applying `media`, so a page waits for its slowest stylesheet rather than the sum (issue 465).
The `@import`s inside one stylesheet load at once too, each taking its rule's place however they finish (issue 707).
Rejected: handing the loader the whole list up front; a task group needs no change to `StylesheetLoading`.
