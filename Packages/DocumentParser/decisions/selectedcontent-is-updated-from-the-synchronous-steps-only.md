# `selectedcontent` is updated from the synchronous steps only

The standard updates it from the `option` and `select` children parsed steps, the `selectedcontent` insertion and post-connection steps, and microtasks.
Without scripts, every microtask update is repeated by a later children parsed step with the same result, so microtasks are not modeled.
After a fragment is set into a connected element, each `select` that an inserted `option` or `selectedcontent` belongs to is updated once.
