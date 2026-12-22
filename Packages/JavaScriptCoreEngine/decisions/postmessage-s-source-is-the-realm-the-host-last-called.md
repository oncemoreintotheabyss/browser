# postMessage's source is the realm the host last called into

HTML gives a posted message the incumbent settings object's window as its `source` and that window's origin as its `origin`.
JavaScriptCore does not tell a function which realm called it, so the incumbent realm cannot be read.
The host sets the entry window every realm shares (`agent.entryWindow`) each time it calls into a realm (a page script, a timer, a fetch's answer), for as long as that call and its microtasks run, and `postMessage()` takes it as the source.
That is the entry realm, which differs from the incumbent one only when one window's script calls a function of another window that then posts: rare in pages, and in web-platform-tests outside `html/webappapis/scripting/` and `multi-globals` tests.
Rejected: reading the caller from an `Error`'s stack, which names scripts by URL, and two windows can run the same script.
Rejected: a null `source`, which breaks the common reply `event.source.postMessage(...)`.
