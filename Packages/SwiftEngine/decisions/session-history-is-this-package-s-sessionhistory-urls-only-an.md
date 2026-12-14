# Session history is this package's `SessionHistory`: URLs only, an entry pushed when a navigation commits (not when it starts), the forward entries dropped on push, back and forward loading the neighbor's URL again and recording where it ended up after redirects

A failed or stopped navigation changes nothing.
Rejected: keeping each entry's document for an instant back (memory; and pages are refetched by every browser without a cache, as `URLSessionTransport` is).
