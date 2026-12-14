# The image table carries AVIF and HEIC rows

, moved from Images with the byte pattern matcher: the unknown-type rules run the same table, and one user agent should sniff images one way.
An ISO base media file whose `ftyp` major brand is `avif` or `avis` is `image/avif`; `heic` or `heix` is `image/heic`.
The standard lets a user agent add types its table does not have, and says not to add patterns for types it has.
