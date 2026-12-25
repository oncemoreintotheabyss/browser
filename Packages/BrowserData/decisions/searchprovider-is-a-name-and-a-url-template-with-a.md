# `SearchProvider` is a name and a URL template with a `{searchTerms}` placeholder, as in OpenSearch, so that it can be stored as a setting

It is here rather than in `BrowserUI`, whose address bar uses it, because it is stored with the settings and this package cannot depend on `BrowserUI`.
Search terms are percent-encoded down to RFC 3986's unreserved characters, so a space is `%20` rather than `+` and the template can put the terms in a path as well as a query.
Rejected: a closure from text to URL (cannot be stored or compared), and `URLComponents` query items (leaves `+`, `/` and `?` unescaped, and only fits templates that put the terms in the query).
