# `URLSearchParams` lives here (issue 813), beside the urlencoded serializer it shares, as a value with no link to a URL

The URL Standard's "update steps" between a URL and its query object are left to whoever binds the two (the JavaScript bindings, with WebURL); WebURL's scope leaves `URLSearchParams` out, and this package depends on nothing.
Rejected: a package of its own, for one type over this package's parser and serializer.
