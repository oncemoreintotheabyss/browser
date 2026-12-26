# The site's name in a title

When only the `title` element gives a title, the last part that a vertical bar or an en dash sets off is left out, if it is no longer than what comes before it.
On the pages looked at, that part is the site's name.

A hyphen, a colon, an em dash, and a middle dot stay, since they stand inside titles as often as before a site's name.
Mozilla's test pages expect `Mozilla - Wikipedia` and `Daring Fireball: Colophon` whole.
A title that keeps its site's name reads well enough; one that lost half its words does not.

The length keeps `News | A long title`, where the site or the section comes first.

Rejected: leaving out everything after the page's own heading.
It loses the chapter in `Title | Chapter 2 | Site`, and many pages' first heading is the site's name.

The test page `v8-blog` expects the words before a colon to go, which are part of its title, so it stays on the expected-failure list.
