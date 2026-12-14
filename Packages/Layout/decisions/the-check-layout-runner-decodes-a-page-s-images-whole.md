# The check-layout runner decodes a page's images whole

(issue 1007), with `ImageDecoder`, for their natural sizes.
Rejected: reading only `ImageMetadata`, whose reader Images does not expose; the files are tiny.
`data:` URLs are not read: in css-flexbox they are all SVG, which Images refuses and whose size is SVG's to work out (issue 434).
