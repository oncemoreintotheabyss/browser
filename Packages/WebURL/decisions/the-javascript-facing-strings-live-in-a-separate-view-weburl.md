# The JavaScript-facing strings live in a separate view, `WebURL.Attributes`, not on `WebURL` itself

The interface's `host` (host plus port) and `port` (a string) would otherwise collide with the record's `host` and `port`.
Bindings read `url.attributes`; engine code reads the record.
