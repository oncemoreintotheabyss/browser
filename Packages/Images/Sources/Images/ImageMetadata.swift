import ImageIO

/// What an image says about itself, read from ImageIO's properties for its
/// primary frame.
public struct ImageMetadata: Sendable, Hashable {
  /// The uniform type identifier ImageIO recognized, for example "public.png".
  public var typeIdentifier: String
  /// Pixels as stored, before orientation.
  public var pixelDimensions: ImageDimensions
  public var orientation: EXIFOrientation
  public var exifResolution: EXIFResolution
  /// Whether the format can carry transparency for these pixels. A PNG with
  /// an alpha channel says yes even when every pixel is opaque.
  public var hasAlpha: Bool
  /// The embedded color profile's name, if any, for example "Display P3".
  public var colorProfileName: String?
  /// How many images the file holds: frames of an animation, or entries of
  /// an ICO.
  public var frameCount: Int

  public init(
    typeIdentifier: String,
    pixelDimensions: ImageDimensions,
    orientation: EXIFOrientation,
    exifResolution: EXIFResolution,
    hasAlpha: Bool,
    colorProfileName: String?,
    frameCount: Int
  ) {
    self.typeIdentifier = typeIdentifier
    self.pixelDimensions = pixelDimensions
    self.orientation = orientation
    self.exifResolution = exifResolution
    self.hasAlpha = hasAlpha
    self.colorProfileName = colorProfileName
    self.frameCount = frameCount
  }

  /// HTML's natural dimensions in CSS pixels at a pixel density of 1: the
  /// density-corrected dimensions when the EXIF tags qualify, else the
  /// stored pixels; then turned by the orientation when `orientation` is
  /// `fromImage`. Density is corrected before turning, as WPT's
  /// `density-size-correction/density-corrected-image-svg.html` expects.
  public func naturalDimensions(orientation: CSSImageOrientation = .fromImage) -> ImageDimensions {
    let corrected =
      exifResolution.densityCorrectedDimensions(physical: pixelDimensions) ?? pixelDimensions
    guard orientation == .fromImage, self.orientation.exchangesWidthAndHeight else {
      return corrected
    }
    return corrected.transposed
  }
}

extension ImageMetadata {
  /// Reads the metadata of `source`'s image at `index`, or `nil` when ImageIO
  /// has not read its size yet.
  init?(source: CGImageSource, index: Int) {
    guard let typeIdentifier = CGImageSourceGetType(source) as String?,
      let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any],
      let width = properties[kCGImagePropertyPixelWidth] as? Int,
      let height = properties[kCGImagePropertyPixelHeight] as? Int
    else { return nil }
    let orientation = (properties[kCGImagePropertyOrientation] as? Int).flatMap(
      EXIFOrientation.init)
    self.init(
      typeIdentifier: typeIdentifier,
      pixelDimensions: ImageDimensions(width: width, height: height),
      orientation: orientation ?? .topLeft,
      exifResolution: EXIFResolution(properties: properties),
      hasAlpha: properties[kCGImagePropertyHasAlpha] as? Bool ?? false,
      colorProfileName: properties[kCGImagePropertyProfileName] as? String,
      frameCount: CGImageSourceGetCount(source)
    )
  }
}

extension EXIFResolution {
  /// ImageIO reports the EXIF IFD0 tags (resolution and unit) in its TIFF
  /// dictionary and the EXIF IFD's in its Exif dictionary. The top-level
  /// DPIWidth is not used: it also comes from JFIF and PNG `pHYs`, which HTML
  /// does not read.
  init(properties: [CFString: Any]) {
    let tiff = properties[kCGImagePropertyTIFFDictionary] as? [CFString: Any] ?? [:]
    let exif = properties[kCGImagePropertyExifDictionary] as? [CFString: Any] ?? [:]
    let pixelDimensions: ImageDimensions? =
      if let width = exif[kCGImagePropertyExifPixelXDimension] as? Int,
        let height = exif[kCGImagePropertyExifPixelYDimension] as? Int
      {
        ImageDimensions(width: width, height: height)
      } else {
        nil
      }
    self.init(
      pixelDimensions: pixelDimensions,
      xResolution: tiff[kCGImagePropertyTIFFXResolution] as? Double,
      yResolution: tiff[kCGImagePropertyTIFFYResolution] as? Double,
      resolutionUnit: tiff[kCGImagePropertyTIFFResolutionUnit] as? Int
    )
  }
}
