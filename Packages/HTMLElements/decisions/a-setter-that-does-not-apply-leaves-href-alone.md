# A setter that does not apply leaves `href` alone

The setters run WebURL's `URL` interface setters on the parsed URL and write the whole URL back to `href`, but only when the standard would: without a URL, or when the URL cannot have a username, password, or port (for those three) or has an opaque path (`host`, `hostname`, `pathname`), the attribute is not rewritten, so `getAttribute("href")` keeps what the page wrote.
