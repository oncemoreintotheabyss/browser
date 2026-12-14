# There is no `href` setter

It is the one setter of the interface that can fail (it throws a `TypeError`), and a Swift property setter cannot report that.
Callers parse a new `WebURL` and replace the old one, which is all the standard's `href` setter does.
