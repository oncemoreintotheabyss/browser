# `WebKitPage` stores no state of its own; every property forwards to `WebPage`, which is `Observable`

Rejected: an `@Observable` page that copies state out of `WebPage.navigations`, which would duplicate state and lag behind it.
