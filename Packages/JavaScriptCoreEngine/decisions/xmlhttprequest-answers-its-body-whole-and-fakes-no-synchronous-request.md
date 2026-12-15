# XMLHttpRequest answers its body whole and fakes no synchronous request

`XMLHttpRequest` sends through the page's `ResourceFetching`, as `fetch()` does, so its body arrives whole: the response runs headers received, one loading step with one `progress` event, and the end of the body in the same task.
A progress event's `total` is the body's length in bytes, not Fetch's "extract a length" of `Content-Length`, which has no seam yet; for a body that is not content-encoded they are the same.
The XHR algorithms (states, events, the response types) are binding script, as the `fetch()` classes are; header validity, URL parsing, MIME types, and text decoding come through the host.
A synchronous request throws a `NotSupportedError` until `ResourceFetching` can answer one before returning.
Rejected: failing it as a network error, which would pass every test that expects a `NetworkError` from a synchronous request for the wrong reason.
Rejected for now: rewriting the charset of an author's `Content-Type` to UTF-8, which needs MIME type serialization with parameter order kept, which `MIMETypeParsing` does not give.
