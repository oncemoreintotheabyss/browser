# The `Headers` class applies Fetch's rules through stateless questions

`FetchHeaderRules` asks the page's Fetch implementation only the questions the `Headers` class's algorithms ask (is this a header name, does this guard drop it, combine this list); the engine keeps the list and the guard, and passes the list by value when it needs one combined.
Fetch then needs no engine and the seam no Fetch.
Rejected: lists kept in Swift behind handles, a stateful seam that every engine would have to keep in step with its objects' lifetimes.
