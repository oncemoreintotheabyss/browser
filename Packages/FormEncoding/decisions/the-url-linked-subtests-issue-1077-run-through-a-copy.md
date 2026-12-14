# The URL-linked subtests (issue 1077) run through a copy of WebURL's `LinkedURL` in this package's tests, with a test-only dependency on WebURL

WebURL's tests depend on this package too; SwiftPM accepts the package-level cycle because no target depends on itself.
Rejected: sharing one `LinkedURL` from a package of its own, for about forty lines.
A `for...of` loop is `LinkedURL.forOf`, which reads the list at the next index each step as WebIDL's pair iterator does.
