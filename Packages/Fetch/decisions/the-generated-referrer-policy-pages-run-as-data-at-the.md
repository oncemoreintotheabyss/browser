# The generated referrer-policy pages run as data, at the request level, each under its own path

(#1039).
Their scenarios are data in a `TestCase([...])` call, so no script runs; the subresource kind changes nothing about the referrer a request gets, so every kind is one no-cors request with the page as referrer, the element's `referrerpolicy` as the request's policy, and `rel=noreferrer` as no referrer.
A length variant's page URL is `/` padded to its length, as its `history.replaceState` makes it.
Upstream accepts a stricter referrer than expected, including none; checked once by hand, every scenario sends exactly the expected one.
The scenarios share one network to wptserve: with a connection each, a few thousand filled its queue of waiting connections, and some timed out.
Rejected: evaluating `spec.src.json`, which the generated files are made from; it counted the same checks twice in the row and is no test file.
Frames, srcdoc documents, and workers are #1040.
