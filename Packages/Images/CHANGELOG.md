# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added `IncrementalImageDecoder`, which decodes partial data with `CGImageSourceCreateIncremental`.
- Added `ImageDecoder`, `DecodedImage`, and `ImageMetadata`: decoding with ImageIO to premultiplied sRGB, restricted to web formats, with EXIF orientation for CSS `image-orientation`, HTML's EXIF density correction, alpha, and color profile. Ported WPT's `density-size-correction` cases.

- Added image fixtures of every format ImageIO can write, made by `script/make-fixtures`.
- Added `ImageSniffer`, the MIME Sniffing standard's image type pattern matching and rules for sniffing images specifically, extended with AVIF and HEIC.
- Added `MIMEType`, a MIME type's essence, checked against web-platform-tests' MIME type data.
- Generated the Images package.
