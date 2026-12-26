# Followed links can be handed to the app

`Page.linkFollowed`, when the app sets it, gets the address of each link the person follows, and the page stays where it is (#3039).
Reader mode sets it on the page showing an article, so that a link loads in the tab.

A link to a place in the same document still scrolls there, as footnotes need, and a `download` still downloads: neither leaves the page.
A link that asks for a new window is handed over like any other, and the app decides where it opens.

Rejected: a handler that answers whether the page should follow the link itself, as nothing needs to choose per link.
