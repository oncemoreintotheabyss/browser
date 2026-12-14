# History is two tables: `pages` (one row per URL, with title, visit count, last visit, and an `address_key`) and `visits` (one row per visit)

The count and last visit are kept on the page so suggestions are ranked without counting visits each keystroke.
A page whose last visit is deleted is deleted.
