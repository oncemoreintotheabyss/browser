# The sniffing table is extended with AVIF and HEIC

The standard's image table has ICO, BMP, GIF, WebP, PNG, and JPEG, and lets a user agent add types that are not in it.
An ISO base media file whose `ftyp` box names the major brand `avif` or `avis` is `image/avif`; `heic` or `heix` is `image/heic`.
Only the major brand is read: a file whose major brand is the generic `mif1` falls back to its supplied type, as it would with no extension.
Rejected: extending the table with more patterns for types already in it, which the standard says not to do; reading compatible brands, which is more than a fixed pattern can express.
