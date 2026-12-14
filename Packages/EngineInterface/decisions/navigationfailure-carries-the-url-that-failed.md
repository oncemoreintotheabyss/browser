# `NavigationFailure` carries the URL that failed

After a failed navigation an engine's `currentURL` is still the previous content's (or `nil`), so `reload()` would not retry the failure; the app retries by loading `failure.url`.
Rejected: a `retry()` command on `Page`, which every engine would implement the same way.
