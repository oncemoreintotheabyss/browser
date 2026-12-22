# Modules load at once through a synchronous host loader

HostLoadImportedModule is `JSRuntime.moduleLoader`, a `ModuleLoader` of two closures: one resolves a specifier against the importing module's key to a key, and one returns the source text of a key.
Both answer at once, so LoadRequestedModules is a loop over the graph rather than a promise per request, and `runModule` loads, links, and evaluates in one call, throwing a loading or linking error rather than rejecting.
The runtime keeps the module map, by key, so the same key is always the same module record, as HostLoadImportedModule requires.
Rejected: the specification's asynchronous loading with GraphLoadingState and a promise, which no embedder needs yet: JSShell and the test262 runner read files, and a browser can fetch a graph before handing it over.
When the browser's fetching side (#473) needs to load while scripts run, the loader can grow a completion-style form beside this one.
