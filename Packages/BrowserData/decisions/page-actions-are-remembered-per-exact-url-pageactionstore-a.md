# Page actions are remembered per exact URL (`PageActionStore`, a `page_actions` table with a row per page and action that is on), as bookmarks are, not per host, as zoom and icons are

It keeps only the actions nothing else records, such as Flag.
Whether a page is bookmarked is read from the bookmarks, so the two cannot disagree.
Actions are named by `BrowserUI`'s string identifiers, as the hidden ones are in `DrawerSettings`.
The whole table is read at once: it is small, and the interface must know that a page is flagged before showing any of it.
Clearing history keeps the actions, as it keeps zoom levels: someone set them on purpose.
Rejected: a column on history's `pages`, whose rows go when their visits do.
