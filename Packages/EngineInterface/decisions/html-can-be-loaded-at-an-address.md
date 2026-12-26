# HTML can be loaded at an address

`Page.load(html:baseURL:)` shows HTML the app gives, with `baseURL` as the document's address, which is not fetched (#3038).
Reader mode shows an article this way, in a page made for it.

What it does to the page's history, and what reloading shows, is left open: engines differ, and such a page is never asked.

A policy in the HTML's own `meta` holds, which is how an article keeps scripts out.
Rejected: a switch on the page that turns scripts off, which would be a second way to say the same.
