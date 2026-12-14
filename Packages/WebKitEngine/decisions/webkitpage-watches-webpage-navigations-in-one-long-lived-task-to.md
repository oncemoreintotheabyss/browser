# `WebKitPage` watches `WebPage.navigations` in one long-lived task to learn of failures, and is now `@Observable` with one stored property, `lastNavigationFailure`; every other property still forwards to `WebPage`

`navigations` covers every navigation, including followed links; it ends by throwing when one fails, and can be subscribed to again, so the watcher loops.
It ends without throwing when its task is cancelled, which the page does in an `isolated deinit`; the task holds the `WebPage` and only a weak reference to the page.
Rejected: consuming the sequence each `load` and `reload` returns, which never sees a failed link click.
