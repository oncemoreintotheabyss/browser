# Images

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

Images from bytes: which kind of image some bytes are (the MIME Sniffing standard's rules for images), and decoding them with ImageIO into `CGImage`s for Raster, with the metadata layout and animation need.

Not here: fetching (the loader), `<img>` element behavior, `srcset` selection, lazy loading, layout of replaced elements, painting, and SVG, which is a document, not a raster format.

## Contract

Exposed to other packages:

- `MIMEType`: a MIME type's essence (`type`, `subtype`, `essence`), parsed by `init?(parsing:)`; `isImage`, `isXML`.
- `ImageSniffer`: `matchImageTypePattern(_:)`, `computedMIMEType(of:supplied:)` (the standard's "rules for sniffing images specifically"), and `imageMIMEType(of:supplied:)`, which is `nil` for "not an image". `resourceHeaderLength` is 1445.

Consumed from other packages: nothing yet.

## Conformance

`script/bootstrap` fetches web-platform-tests at the commit the other packages use, folders `mimesniff`, `images`, and `density-size-correction`.

- `WPTMIMETypeTests`: `mimesniff/mime-types/resources/mime-types.json` and `generated-mime-types.json`, comparing the essence of each expected serialization; `mime-groups.json` for the image and XML groups. Expected failures, if any, go in `Tests/ExpectedFailures/<upstream path>.txt`.
- WPT has no image sniffing data: `mimesniff/media/` is audio and video, loaded by script into `<audio>`. What applies is `mimesniff/sniffing/resources/png-image.png`, served as `text/plain`, which `ImageSnifferTests.signatureBeatsSuppliedType` sniffs as an image the way an image context must.
- `ImageSnifferTests`: the signature of every fixture.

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

### The sniffing table is extended with AVIF and HEIC

The standard's image table has ICO, BMP, GIF, WebP, PNG, and JPEG, and lets a user agent add types that are not in it. An ISO base media file whose `ftyp` box names the major brand `avif` or `avis` is `image/avif`; `heic` or `heix` is `image/heic`. Only the major brand is read: a file whose major brand is the generic `mif1` falls back to its supplied type, as it would with no extension. Rejected: extending the table with more patterns for types already in it, which the standard says not to do; reading compatible brands, which is more than a fixed pattern can express.

### `MIMEType` holds an essence, not a full record

Parameters never make the standard's parser fail, so the essence can be parsed exactly without parsing them, and sniffing images needs nothing else. The parser keeps to the standard's code-point steps, not Swift characters, since "\r\n" is one `Character`. A full MIME type record (parameters, serialization) belongs in its own package when the loader needs one; this type should then give way to it. The name was checked against Foundation, SwiftUI, ImageIO, CoreGraphics, and UniformTypeIdentifiers (whose type is `UTType`): none declares `MIMEType`.

### The package is named `Images`

Plural, so it does not collide with SwiftUI's `Image`, and no type inside it is called `Image` or `Images`: a type with the module's name makes `Images.X` ambiguous, the trouble `DisplayList` has. Foundation, ImageIO, and CoreGraphics declare no `Images`.
