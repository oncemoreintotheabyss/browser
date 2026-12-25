# document.cookie gets a synchronous seam of its own

`document.cookie` reaches the page's cookies through `DocumentCookieAccess`, a protocol apart from `CookieStoreAccess`, whose two methods return at once.
The attribute is synchronous, so its getter must have the cookie string before it returns; a callback, as `CookieStoreAccess` uses, cannot give it one.
Adding the two methods to `CookieStoreAccess` was rejected: every conformer of it (WPTTestharness's, Cookies' conformance page, the tests' fakes) would have to change in the same pull request, and a page may offer one API without the other.
Cookies' `CookieStore` protocol is asynchronous, so a page's conformer keeps a store it can call synchronously (its in-memory and SQLite stores are), as browsers keep a copy of a document's cookies in its process.
The engine, not the page, decides whether a document is cookie-averse, since only the engine knows which document is its window's.
