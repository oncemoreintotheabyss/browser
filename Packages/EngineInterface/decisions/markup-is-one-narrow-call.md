# Markup is one narrow call

`Page.markup()` gives the shown document as HTML, the way its scripts have left it (#3037).
Reader mode and Archive make an article out of it.

It is `nil` for anything that is not an HTML page: engines make documents of their own to show images and text files, and those are not the site's.

Rejected: running any script from the app.
It ties the app to how complete each engine's scripting is, and gives it more power over a page than it needs.
