# A 200 to `HEAD` freshens the stored `GET` response it describes

(section 4.3.5), when its `ETag`, `Last-Modified`, and `Content-Length` (those it has) agree, and the `HEAD` is answered from the freshened response; when they disagree, every stored response for the URL is removed.
Other statuses to `HEAD` change nothing, as the section speaks only of 200.
