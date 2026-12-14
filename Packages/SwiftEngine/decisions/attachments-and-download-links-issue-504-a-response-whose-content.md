# Attachments and download links (issue 504): a response whose `Content-Disposition` is `attachment` (now carried by `TransportResponse`) is saved like one of a type not shown, under the header's filename

Following a link with a `download` attribute fetches its target with `DocumentLoader.response(for:)` and saves it whatever its type, without navigating; the file is named by the response's `Content-Disposition` filename when it has one, else by the attribute, else by the URL, as HTML orders them.
The attribute's name goes through `DownloadFilename` too (as an RFC 8187 `filename*`), so it cannot leave the folder.
HTML only honors `download` for same-origin links; this engine honors it for every link it follows.
