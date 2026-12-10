# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- The MIMESniffing conformance row is the whole mimesniff directory, with the files not run yet.
- Reported upstream totals for the MIME type data files from web-platform-tests.
- The conformance ratchet reports to the repo's conformance report.
- Added MIME type sniffing: the pattern tables (image with AVIF and HEIC, audio or video with MP4, WebM, and MP3 signatures, font, archive, and the unknown-type tables), the MIME type sniffing algorithm with the no-sniff and apache bug flags, the rules for unknown types and for text or binary, and the image, media, and font contexts. Ported web-platform-tests' `mimesniff/sniffing` tests.
- Added the MIME type groups, run against web-platform-tests' `mime-groups.json`.
- Moved `MIMEType`, its parser, serializer, and "extract a MIME type", with their conformance data, from DocumentLoader.
- Generated the MIMESniffing package.
