# `cookiestore` and `storage-access-api` are counted here, each as its own row

(issue 927).
The Cookie Store API is a script interface over this store, and the Storage Access API decides when a third-party context gets its cookies, so both land on this package when they are built.
Rejected: folding them into "wpt cookies", which would make that row a mix of three specs.
