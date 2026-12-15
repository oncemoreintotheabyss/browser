# A stored variant that does not match the request's Vary is offered for validation by its ETag only

RFC 9111 sections 4.1 and 4.3.1 let a cache add preconditions describing what it has stored when no stored response matches; Chrome and Firefox send the entity tag.
The newest stored variant with an `ETag` goes to Fetch as a response that needs validation, without its `Last-Modified`, so only `If-None-Match` is sent: a date cannot tell variants apart, and a 304 to an entity tag says the server selects that representation.
It is not offered in Fetch's "force-cache" or "only-if-cached" modes, which would use it without asking, and it is never served stale after a network error.
Rejected: listing every stored variant's entity tag in `If-None-Match`, which needs a change to Fetch's `StoredResponse` contract to say which one a 304 chose.
