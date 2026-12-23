# Images

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

Images from bytes: which kind of image some bytes are (the MIME Sniffing standard's rules for images), and decoding them with ImageIO into `CGImage`s for Raster, with the metadata layout and animation need.

Not here: fetching (the loader), `<img>` element behavior, `srcset` selection, lazy loading, layout of replaced elements, painting, and SVG, which is a document, not a raster format.

## Contract

Exposed to other packages:

- `MIMEType`: an alias of `MIMESniffing.MIMEType`, the MIME Sniffing standard's full record (type, subtype, parameters, groups such as `isImage` and `isXML`).
- `ImageSniffer`: `matchImageTypePattern(_:)`, `computedMIMEType(of:supplied:)` (the standard's "rules for sniffing images specifically"), and `imageMIMEType(of:supplied:)`, which is `nil` for "not an image".
  `resourceHeaderLength` is 1445.
  It forwards to `MIMESniffing.MIMETypeSniffer`, which holds the image table.
- `ImageDecoder`: `decode(_:mimeType:orientation:) throws(ImageDecodingError) -> DecodedImage`, the primary image of whole data.
  `supportedTypeIdentifiers`, `maximumPixelCount`.
- `IncrementalImageDecoder`: `update(_:isFinal:)` with all the bytes so far, `status`, `metadata`, `currentImage()`.
  Not `Sendable`.
- `DecodedImage`: `image` (a `CGImage`: RGBA, 8 bits per channel, premultiplied, sRGB, oriented), `metadata`, `orientation`, `naturalDimensions`, `byteCount`, and `unpremultipliedPixels` (`image`'s pixels as a canvas's `getImageData()` gives them: RGBA, 8 bits per channel, not premultiplied, rows packed).
- `ImageMetadata`: `typeIdentifier`, `pixelDimensions` (as stored), `orientation`, `exifResolution`, `hasAlpha`, `colorProfileName`, `frameCount`, and `naturalDimensions(orientation:)`, HTML's natural size in CSS pixels at density 1.
- `ImageDimensions`, `EXIFOrientation`, `EXIFResolution`, `CSSImageOrientation` (`fromImage`, `none`), `ImageDecodingError` (`unsupportedType`, `undecodable`, `tooLarge`).
- `AnimationDecoder`: `init?(_:orientation:)` (`nil` for an image that is not animated), `timeline`, `frameCount`, `frame(at:)`.
  Not `Sendable`.
- `AnimationTimeline`: `frameDurations` (`Duration`s, after the minimum-delay rule), `repetition` (`forever` or `times(n)`, the number of plays), `cycleDuration`, `frameIndex(at:)`, `isFinished(at:)`, `shortDelayReplacement`.
- `ImageCache`: decoded images by `ImageIdentifier` within `byteBudget`, least recently used dropped first.
  `insert(_:for:)`, `image(for:)`, `remove(_:)`, `byteCount`, `count`, and `rasterImages(for:)`, given a `DisplayList` or identifiers, which is the `images` table of Raster's `RasterResources`.
  `Sendable`.

Consumed from other packages: `ImageIdentifier` and `DisplayList` from `DisplayList` (`../DisplayList`); `MIMEType` and `MIMETypeSniffer` from `MIMESniffing` (`../MIMESniffing`).
Not Raster: `rasterImages(for:)` returns the dictionary `RasterResources(images:)` takes, so Images does not depend on a rasterizer.

Supported formats, decoded through ImageIO and tested on macOS 27.2: PNG, JPEG, GIF, WebP, AVIF, HEIC, BMP, ICO; animated GIF, APNG, animated WebP, and AVIF sequences.
Also allowed, untested because macOS cannot write them: CUR, HEIF, and HEIC sequences.
SVG is `unsupportedType`.
ImageIO on macOS 27.2 reads more (`CGImageSourceCopyTypeIdentifiers()`: TIFF, JPEG 2000, JPEG XL, camera raw formats, PSD, OpenEXR, DICOM, KTX, ASTC, DDS, ICNS, TGA, SGI, PBM, PICT, and others); they are refused (see Decisions).

## Conformance

`script/bootstrap` fetches web-platform-tests at the commit the other packages use, folders `mimesniff`, `images`, and `density-size-correction`.

- The MIME type data (`mimesniff/mime-types/resources/*.json`) is run by `MIMESniffing`, which parses and serializes whole records.
- WPT has no image sniffing data: `mimesniff/media/` is audio and video, loaded by script into `<audio>`.
  What applies is `mimesniff/sniffing/resources/png-image.png`, served as `text/plain`, which `ImageSnifferTests.signatureBeatsSuppliedType` sniffs as an image the way an image context must.
- `ImageSnifferTests`: the signature of every fixture.
- `WPTDensityCorrectionTests`: the cases of `density-size-correction/density-corrected-natural-size.html` (which writes EXIF tags with piexif in script) as `EXIFResolution` values, and the natural sizes of the JPEGs in `density-size-correction/resources/` that `density-corrected-size-img.html` and `density-corrected-image-svg.html` and their references imply.
- `DecodingTests`, `OrientationTests`, `IncrementalDecodingTests`: pixels, sizes, alpha, color conversion, orientation, and partial data, against the fixtures.
- `AnimationTests`, `AnimationTimelineTests`, `ImageCacheTests`: frame order, delays, and loop counts of every animated format; the timeline's arithmetic; the cache's budget, its order of eviction, its use from many tasks at once, and DisplayList's `images.json` fixture.

## Fixtures

`Tests/Fixtures/`.
`script/make-fixtures` runs `Tests/make-fixtures.swift`, which writes the images with ImageIO (`CGImageDestination`) on macOS 27.2.
It is not part of any target.
The lossless files hold eight colors in 4 by 2 pixels (red, green, blue, white; black, yellow, cyan, and magenta or transparent); the lossy ones hold the same colors in 8 by 8 blocks, 32 by 16 pixels.

- `rgba-4x2.png`, `rgba-4x2.tiff`: with a transparent pixel.
- `rgb-4x2.gif`, `rgb-4x2.bmp`: opaque.
- `rgb-32x16.jpeg`, `rgb-32x16.jp2` (quality 1), `rgb-32x16.avif`, `rgb-32x16.heic` (quality 0.9; the AVIF encoder refuses 1).
- `rgba-16x16.ico`: ICO entries are square.
  The left half red, the right half transparent.
- `orientation-6.jpeg`: stored 32 by 16 with EXIF orientation 6, shown 16 by 32.
- `animated.gif` (loop count 2), `animated.png` (APNG, loop count 0): red, green, blue for 0, 0.05, and 0.2 seconds, 32 by 16.
- `progressive.jpeg`: a 128 by 128 gradient, progressive, for partial decoding.
- `display-p3-red.png`: one pixel of Display P3 red, outside sRGB.
- `green-4x2.svg`, `not-an-image.txt`: written by hand.

What macOS cannot write comes from web-platform-tests through `Suites/wpt`: `images/webp-animated.webp` (WebP has no ImageIO encoder), `images/animated-avif.avif` (ImageIO cannot write AVIF sequences, and `CGImageDestinationCreateWithData` returns nil for `public.heics` on macOS 27.2 although it is listed), and `density-size-correction/resources/*.jpg` (ImageIO rewrites EXIF `PixelXDimension` to the stored width, so it cannot write a density-corrected JPEG).

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
