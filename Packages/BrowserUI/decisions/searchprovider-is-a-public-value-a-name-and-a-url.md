# `SearchProvider` is a public value, a name and a URL template with an OpenSearch-style `{searchTerms}` placeholder, handed to `BrowserWindow` by the app and from there to each tab's view model

It is shaped to become a setting; nothing in the view model names a search engine.
Search terms are percent-encoded down to RFC 3986's unreserved characters, so a space is `%20` rather than `+` and the template can put the terms in a path as well as a query.
Rejected: a closure from text to URL (cannot be stored as a setting or compared), and `URLComponents` query items (leaves `+`, `/` and `?` unescaped, and only fits templates that put the terms in the query).
