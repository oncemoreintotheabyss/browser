# Natural size: HTML's EXIF density correction, read from ImageIO's TIFF and Exif dictionaries

HTML's "preparing an image for presentation" reads EXIF PixelXDimension, PixelYDimension, XResolution, YResolution, and ResolutionUnit, and uses the EXIF dimensions when the unit is inches and each stored size times 72 over its resolution equals them.
ImageIO reports IFD0's resolution tags in `{TIFF}` and the EXIF IFD's in `{Exif}`, and those are what `EXIFResolution` reads.
Rejected: ImageIO's top-level `DPIWidth`, which WebKit uses (`ImageDecoderCG.cpp`, `densityCorrectedSizeFromProperties`, WebKit commit `cdccd9bd2d3f`), because ImageIO also fills it from JFIF and PNG `pHYs`, which HTML does not read.
Density is corrected on the stored size, then the orientation turns it, as WPT's reference for `exif-resolution-with-orientation.jpg` draws it.
The current pixel density (from `srcset`) is not known here: `naturalDimensions` is at density 1, and dividing by a density is the caller's.
