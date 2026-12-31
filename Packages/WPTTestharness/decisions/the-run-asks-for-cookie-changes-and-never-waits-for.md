# The run asks for cookie changes, and never waits for them to arrive

(#3944).
A page's virtual clock may only move once every cookie change made so far was reported, so the cookies a caller gives are a `PageCookieStoreAccess`, whose `reportChanges()` reports them all before it returns.
Rejected: letting a change arrive by a task of its own after a `Task.yield()`, as #3879 did: one yield, or any number, does not promise that the task has run, and under load the clock passed the change and the page timed out.
Rejected: a longer wait or a retry, which only make that rarer.
`reportChanges()` is not part of `CookieStoreAccess`, since a real page's clock moves by itself.
