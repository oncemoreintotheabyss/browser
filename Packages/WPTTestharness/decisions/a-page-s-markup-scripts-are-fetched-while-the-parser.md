# A page's markup scripts are fetched while the parser waits

An external script in a page's or a frame's markup is fetched through the run's fetcher, synchronously, when the parser reaches it (`ParserScriptFetches`, #4066).
Its request then has the cookies, the referrer policy, and the base URL that what came before it set, and the pages that test how a script is fetched see a real request.
The `defer` and `async` ones are fetched at the same moment, though a browser would go on parsing: they still run in their own turn.
Rejected: fetching them all before the parse, through the same fetcher, since a script's request can depend on an earlier script.
Rejected: fetching asynchronously and resuming the parse, since the parser's handler is synchronous, and since frames' documents would then finish in the order the network answers, not one order on every run (#3957).
The harness's own scripts stay those of the checkout: two of them are this package's, and no page tests how they load.
So does a same-host script the server writes its hosts and ports into (`.sub.`, `pipe=sub`): the page's URL has wptserve's usual ports, which the caller's fetcher moves to those the run's server has, and a script that named the real ones would not agree with it.
The real time these fetches take is not told to the page's clock, as for a synchronous `XMLHttpRequest`.
