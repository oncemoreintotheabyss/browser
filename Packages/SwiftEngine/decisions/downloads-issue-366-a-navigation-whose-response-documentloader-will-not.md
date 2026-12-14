# Downloads (issue 366): a navigation whose response DocumentLoader will not show (`unsupportedMIMEType`: anything but HTML, images, and text now) is saved as a `SwiftDownload` in the page's `downloadsFolder` under `DownloadFilename`'s name, and the page stays on what it showed, with no failure

`DocumentFetcher.resource(at:)` hands back the response it already fetched, so nothing is fetched twice.
A response the navigation already read whole is saved at once; download links and retries stream (see above).
(Attachments and download links came later, see above.)
