# `Accept-Language` is the system's preferred languages as they are, weights falling by a tenth

(#823): `Locale.preferredLanguages`, read once per `Fetcher`, so a browser setting can later replace it by passing its own value.
Rejected: adding each tag's base language after it (Chromium's `en-US,en;q=0.9`), which says more than the user chose.
