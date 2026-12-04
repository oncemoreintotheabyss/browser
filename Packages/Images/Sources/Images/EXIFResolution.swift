/// The EXIF tags HTML reads to correct an image's natural size for its
/// density, in "preparing an image for presentation"
/// (https://html.spec.whatwg.org/multipage/images.html#preparing-an-image-for-presentation).
public struct EXIFResolution: Sendable, Hashable {
  /// PixelXDimension (0xA002) and PixelYDimension (0xA003).
  public var pixelDimensions: ImageDimensions?
  /// XResolution (0x011A).
  public var xResolution: Double?
  /// YResolution (0x011B).
  public var yResolution: Double?
  /// ResolutionUnit (0x0128); 2 is inches.
  public var resolutionUnit: Int?

  public init(
    pixelDimensions: ImageDimensions?,
    xResolution: Double?,
    yResolution: Double?,
    resolutionUnit: Int?
  ) {
    self.pixelDimensions = pixelDimensions
    self.xResolution = xResolution
    self.yResolution = yResolution
    self.resolutionUnit = resolutionUnit
  }

  /// The preferred density-corrected dimensions in CSS pixels for an image
  /// whose codec reports `physical` pixels (before orientation), or `nil`
  /// when the tags do not qualify.
  ///
  /// HTML's conditions: both dimensions are positive integers, both
  /// resolutions are positive, the unit is inches, and each physical size
  /// times 72 over its resolution is the dimension. "Resolution in EXIF is
  /// equivalent to CSS points per inch, therefore 72 is the base."
  public func densityCorrectedDimensions(physical: ImageDimensions) -> ImageDimensions? {
    guard let pixelDimensions, let xResolution, let yResolution, resolutionUnit == 2,
      pixelDimensions.width > 0, pixelDimensions.height > 0, xResolution > 0, yResolution > 0,
      Double(physical.width) * 72 / xResolution == Double(pixelDimensions.width),
      Double(physical.height) * 72 / yResolution == Double(pixelDimensions.height)
    else { return nil }
    return pixelDimensions
  }
}
