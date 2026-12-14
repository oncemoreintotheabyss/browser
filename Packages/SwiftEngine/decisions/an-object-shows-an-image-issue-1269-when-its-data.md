# An `object` shows an image (issue 1269) when its `data`'s response decodes with `Images`, whatever its `Content-Type` and the `type` attribute; anything else keeps the fallback content, since nested navigables are not built

Rejected for now: deciding by the response's MIME type as HTML's object steps do, which only differs for a response mislabeled as a non-image type.
An `img` and an `object` naming the same URL are fetched and numbered apart, since their requests differ (destination `image` against `object`, so different CSP directives).
