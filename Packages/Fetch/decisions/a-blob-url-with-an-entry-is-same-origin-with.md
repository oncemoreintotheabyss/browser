# A blob URL with an entry is same origin with its request

(#2335.)
The URL Standard gives a `blob:` URL with a blob URL entry the origin of the entry's environment, not the origin its path names, so a `blob:null/…` URL made in an opaque-origin document is same origin with that document.
`BlobURLEntry` carries no environment: each document resolves blob URLs only against its own store, so the entry's environment is the request's client, and main fetch treats a request whose only URL is such a `blob:` URL as same origin (`Request.namesOwnBlob`).
A request with a `client` origin, or one that redirected, is not.
Rejected for now: carrying the entry's origin across `ResourceRequest`, a contract change that only matters once one document can resolve another's blob URLs.
