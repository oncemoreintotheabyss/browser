# Images

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

Images from bytes: which kind of image some bytes are (the MIME Sniffing standard's rules for images), and decoding them with ImageIO into `CGImage`s for Raster, with the metadata layout and animation need.

Not here: fetching (the loader), `<img>` element behavior, `srcset` selection, lazy loading, layout of replaced elements, painting, and SVG, which is a document, not a raster format.

## Contract

Exposed to other packages:

- `MIMEType`: a MIME type's essence (`type`, `subtype`, `essence`), parsed by `init?(parsing:)`; `isImage`, `isXML`.
- `ImageSniffer`: `matchImageTypePattern(_:)`, `computedMIMEType(of:supplied:)` (the standard's "rules for sniffing images specifically"), and `imageMIMEType(of:supplied:)`, which is `nil` for "not an image". `resourceHeaderLength` is 1445.
- `ImageDecoder`: `decode(_:mimeType:orientation:) throws(ImageDecodingError) -> DecodedImage`, the primary image of whole data. `supportedTypeIdentifiers`, `maximumPixelCount`.
- `IncrementalImageDecoder`: `update(_:isFinal:)` with all the bytes so far, `status`, `metadata`, `currentImage()`. Not `Sendable`.
- `DecodedImage`: `image` (a `CGImage`: RGBA, 8 bits per channel, premultiplied, sRGB, oriented), `metadata`, `orientation`, `naturalDimensions`, `byteCount`.
- `ImageMetadata`: `typeIdentifier`, `pixelDimensions` (as stored), `orientation`, `exifResolution`, `hasAlpha`, `colorProfileName`, `frameCount`, and `naturalDimensions(orientation:)`, HTML's natural size in CSS pixels at density 1.
- `ImageDimensions`, `EXIFOrientation`, `EXIFResolution`, `CSSImageOrientation` (`fromImage`, `none`), `ImageDecodingError` (`unsupportedType`, `undecodable`, `tooLarge`).

Consumed from other packages: nothing yet.

Supported formats, decoded through ImageIO and tested on macOS 27.2: PNG, JPEG, GIF, WebP, AVIF, HEIC, BMP, ICO. Also allowed, untested because macOS cannot write them: CUR, HEIF, and HEIC sequences. SVG is `unsupportedType`. ImageIO on macOS 27.2 reads more (`CGImageSourceCopyTypeIdentifiers()`: TIFF, JPEG 2000, JPEG XL, camera raw formats, PSD, OpenEXR, DICOM, KTX, ASTC, DDS, ICNS, TGA, SGI, PBM, PICT, and others); they are refused (see Decisions).

## Conformance

`script/bootstrap` fetches web-platform-tests at the commit the other packages use, folders `mimesniff`, `images`, and `density-size-correction`.

- `WPTMIMETypeTests`: `mimesniff/mime-types/resources/mime-types.json` and `generated-mime-types.json`, comparing the essence of each expected serialization; `mime-groups.json` for the image and XML groups. Expected failures, if any, go in `Tests/ExpectedFailures/<upstream path>.txt`.
- WPT has no image sniffing data: `mimesniff/media/` is audio and video, loaded by script into `<audio>`. What applies is `mimesniff/sniffing/resources/png-image.png`, served as `text/plain`, which `ImageSnifferTests.signatureBeatsSuppliedType` sniffs as an image the way an image context must.
- `ImageSnifferTests`: the signature of every fixture.
- `WPTDensityCorrectionTests`: the cases of `density-size-correction/density-corrected-natural-size.html` (which writes EXIF tags with piexif in script) as `EXIFResolution` values, and the natural sizes of the JPEGs in `density-size-correction/resources/` that `density-corrected-size-img.html` and `density-corrected-image-svg.html` and their references imply.
- `DecodingTests`, `OrientationTests`, `IncrementalDecodingTests`: pixels, sizes, alpha, color conversion, orientation, and partial data, against the fixtures.

## Fixtures

`Tests/Fixtures/`. `script/make-fixtures` runs `Tests/make-fixtures.swift`, which writes the images with ImageIO (`CGImageDestination`) on macOS 27.2. It is not part of any target. The lossless files hold eight colors in 4 by 2 pixels (red, green, blue, white; black, yellow, cyan, and magenta or transparent); the lossy ones hold the same colors in 8 by 8 blocks, 32 by 16 pixels.

- `rgba-4x2.png`, `rgba-4x2.tiff`: with a transparent pixel.
- `rgb-4x2.gif`, `rgb-4x2.bmp`: opaque.
- `rgb-32x16.jpeg`, `rgb-32x16.jp2` (quality 1), `rgb-32x16.avif`, `rgb-32x16.heic` (quality 0.9; the AVIF encoder refuses 1).
- `rgba-16x16.ico`: ICO entries are square. The left half red, the right half transparent.
- `orientation-6.jpeg`: stored 32 by 16 with EXIF orientation 6, shown 16 by 32.
- `animated.gif` (loop count 2), `animated.png` (APNG, loop count 0): red, green, blue for 0, 0.05, and 0.2 seconds, 32 by 16.
- `progressive.jpeg`: a 128 by 128 gradient, progressive, for partial decoding.
- `display-p3-red.png`: one pixel of Display P3 red, outside sRGB.
- `green-4x2.svg`, `not-an-image.txt`: written by hand.

What macOS cannot write comes from web-platform-tests through `Suites/wpt`: `images/webp-animated.webp` (WebP has no ImageIO encoder), `images/animated-avif.avif` (ImageIO cannot write AVIF sequences, and `CGImageDestinationCreateWithData` returns nil for `public.heics` on macOS 27.2 although it is listed), and `density-size-correction/resources/*.jpg` (ImageIO rewrites EXIF `PixelXDimension` to the stored width, so it cannot write a density-corrected JPEG).

## Decisions

Newest first. What was chosen, what was rejected, and why.

### The incremental decoder is a non-`Sendable` class; decoded images are `Sendable` values

`IncrementalImageDecoder` holds a `CGImageSource`, which ImageIO does not document as safe to use from two threads, and it changes as bytes arrive, so it is a class that is not `Sendable`: the compiler keeps it on whichever thread or actor owns it. Rejected: an actor (every status check becomes `await`, for an object the loader drives from one place anyway); `@unchecked Sendable` (a promise ImageIO does not make). What it produces, `DecodedImage`, is a `Sendable` struct, because CoreGraphics declares `CGImage` `Sendable` (it is immutable): no `@unchecked` anywhere in the package. `currentImage()` decodes afresh from the bytes so far on each call; ImageIO fills rows it has not received. `status` reports `readingHeader` until ImageIO knows the size, which for a progressive JPEG is once its first scan has begun.

### Images over 100 million pixels are refused

`ImageDecoder.maximumPixelCount`: a small file can claim a size whose decoded form would exhaust memory. 100 million pixels is 400 MB decoded, more than any ordinary page image. Checked from the header, before decoding. Rejected: Raster's 16384 pixels per side, which would refuse a long, narrow image that is perfectly reasonable.

### Natural size: HTML's EXIF density correction, read from ImageIO's TIFF and Exif dictionaries

HTML's "preparing an image for presentation" reads EXIF PixelXDimension, PixelYDimension, XResolution, YResolution, and ResolutionUnit, and uses the EXIF dimensions when the unit is inches and each stored size times 72 over its resolution equals them. ImageIO reports IFD0's resolution tags in `{TIFF}` and the EXIF IFD's in `{Exif}`, and those are what `EXIFResolution` reads. Rejected: ImageIO's top-level `DPIWidth`, which WebKit uses (`ImageDecoderCG.cpp`, `densityCorrectedSizeFromProperties`, WebKit commit `cdccd9bd2d3f`), because ImageIO also fills it from JFIF and PNG `pHYs`, which HTML does not read. Density is corrected on the stored size, then the orientation turns it, as WPT's reference for `exif-resolution-with-orientation.jpg` draws it. The current pixel density (from `srcset`) is not known here: `naturalDimensions` is at density 1, and dividing by a density is the caller's.

### Orientation is applied in decoding, by ImageIO, for CSS `image-orientation`

`decode(_:mimeType:orientation:)` takes `CSSImageOrientation`. With `fromImage`, the initial value, the image comes out turned, so a display list's `source` rectangle is in the pixels the page sees, and Raster needs no orientation support. The turning is ImageIO's: a "thumbnail" with `kCGImageSourceCreateThumbnailWithTransform` as large as the image. Rejected: writing the eight affine transforms by hand (the mirrored ones are easy to get wrong in CoreGraphics' upward `y`); carrying the orientation to Raster as a transform (every consumer would have to apply it). CSS ignores `none` for images that are not same-origin; this package knows no origins, so that choice is the caller's.

### Decoded images are 8-bit premultiplied RGBA in sRGB, converted when decoded

Every frame is drawn into a new sRGB bitmap context (`premultipliedLast`, 8 bits per channel), which is Raster's own `Bitmap` layout. CoreGraphics converts from the embedded profile, so a Display P3 image is matched to sRGB and colors outside sRGB are clipped. That agrees with `DisplayList`, whose colors are sRGB only today, and with CSS Color 4, which treats untagged images as sRGB. Decoding happens now, not lazily inside a later draw, so the cost is paid off the drawing path and the memory is known (`byteCount`) for a cache budget. Rejected: keeping the source color space, or decoding to Display P3 or extended sRGB. Raster's surface is sRGB, so wide-gamut pixels would be clipped there anyway; when `DisplayList` gains `displayP3`, decode to the surface's space instead. Rejected: handing ImageIO's `CGImage` to Raster unconverted (it decodes lazily, on whichever thread draws first, in whatever layout the codec chose).

### ImageIO may decode only web formats

Each image source is created with `kCGImageSourceAllowableTypes` (new in macOS 27): GIF, BMP, CUR, ICO, WebP, AVIF and AVIF sequences, HEIC, HEIC sequences, HEIF, JPEG, PNG. ImageIO's other readers (camera raw, PSD, TIFF, JPEG 2000, OpenEXR, DICOM, texture formats, ...) are refused: each is attack surface reachable from any web page, and pages do not use them. TIFF, JPEG 2000, and JPEG XL are the borderline cases; JPEG XL is the one to add first, once there is a fixture (macOS has no encoder for it). The MIME type is used only to refuse SVG: ImageIO recognizes formats by their bytes, and a wrong `Content-Type` must not stop a PNG from decoding. The primary image (`CGImageSourceGetPrimaryImageIndex`) is the one decoded, which for ICO is the first entry; choosing the best ICO entry for a size is the caller's.

### The sniffing table is extended with AVIF and HEIC

The standard's image table has ICO, BMP, GIF, WebP, PNG, and JPEG, and lets a user agent add types that are not in it. An ISO base media file whose `ftyp` box names the major brand `avif` or `avis` is `image/avif`; `heic` or `heix` is `image/heic`. Only the major brand is read: a file whose major brand is the generic `mif1` falls back to its supplied type, as it would with no extension. Rejected: extending the table with more patterns for types already in it, which the standard says not to do; reading compatible brands, which is more than a fixed pattern can express.

### `MIMEType` holds an essence, not a full record

Parameters never make the standard's parser fail, so the essence can be parsed exactly without parsing them, and sniffing images needs nothing else. The parser keeps to the standard's code-point steps, not Swift characters, since "\r\n" is one `Character`. A full MIME type record (parameters, serialization) belongs in its own package when the loader needs one; this type should then give way to it. The name was checked against Foundation, SwiftUI, ImageIO, CoreGraphics, and UniformTypeIdentifiers (whose type is `UTType`): none declares `MIMEType`.

### The package is named `Images`

Plural, so it does not collide with SwiftUI's `Image`, and no type inside it is called `Image` or `Images`: a type with the module's name makes `Images.X` ambiguous, the trouble `DisplayList` has. Foundation, ImageIO, and CoreGraphics declare no `Images`.
