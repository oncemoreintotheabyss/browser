import DisplayList

/// Turns a CSS font request into installed faces, following the CSS font
/// matching algorithm,
/// <https://drafts.csswg.org/css-fonts-4/#font-matching-algorithm>.
///
/// For each family in the request, in order, the family's faces are looked
/// up and the best one for the requested stretch, style, and weight is
/// chosen. The first family that is installed gives ``ResolvedFont/font``;
/// the rest give ``ResolvedFont/fallbacks``. Which characters each font
/// covers is settled later, when text is shaped.
public struct FontResolver: Sendable {
  private let catalog: any FontCatalog
  private let cache = ResolvedFontCache()

  /// A resolver over the fonts installed on the system.
  public init() {
    self.init(catalog: SystemFontCatalog())
  }

  /// A resolver over any catalog of faces.
  init(catalog: any FontCatalog) {
    self.catalog = catalog
  }

  /// The faces for a request. A request that names nothing installed gets
  /// the default family. Nil only when that is missing too, which does not
  /// happen on a system with its fonts intact.
  public func resolve(_ request: FontRequest) -> ResolvedFont? {
    cache.font(for: request) { match(request) }
  }

  private func match(_ request: FontRequest) -> ResolvedFont? {
    let matcher = FontFaceMatcher(request: request)
    var faces: [FontFace] = []
    for family in request.families {
      guard let face = bestFace(of: family, matcher: matcher, request: request) else { continue }
      guard !faces.contains(face) else { continue }

      faces.append(face)
    }
    if faces.isEmpty,
      let face = firstFace(inFamilies: GenericFontFamily.defaultFamilyNames, matcher: matcher)
    {
      faces.append(face)
    }
    guard let first = faces.first else { return nil }

    let fonts = faces.map { face in
      guard face.isSystemUI else {
        return Font(
          source: .installed(postScriptName: face.postScriptName),
          size: request.size,
          syntheticBold: Self.needsBold(face, for: request),
          syntheticOblique: request.style != .normal && !face.isSlanted
        )
      }
      return Font(
        source: .systemUI(isItalic: face.isSlanted), size: request.size,
        variations: [FontVariation(axis: Self.weightAxis, value: face.weight)])
    }
    return ResolvedFont(
      font: fonts[0],
      fallbacks: Array(fonts.dropFirst()),
      family: first.family,
      weight: first.weight,
      stretch: first.stretch,
      isSlanted: first.isSlanted
    )
  }

  /// The `wght` axis tag, as CoreText numbers it.
  static let weightAxis: UInt32 = 0x7767_6874

  /// Whether a face must be drawn bolder: bold (600 or more) was asked for
  /// and the best face the family has is not (CSS Fonts 4, section 3.5:
  /// with `font-synthesis-weight: auto`, the initial value, "the user agent
  /// may synthesize bold faces for families that lack bold faces"; browsers
  /// do it across the line between 500 and 600).
  static func needsBold(_ face: FontFace, for request: FontRequest) -> Bool {
    request.weight >= 600 && face.weight < 600
  }

  /// `system-ui` and `ui-sans-serif` are the system UI font itself (CSS
  /// Fonts 4, section 4.1: "the default user interface font on a given
  /// platform"). `ui-serif`, `ui-monospace`, and `ui-rounded` stay with
  /// their stand-ins: CoreText has no public way to those designs.
  private func bestFace(
    of family: FontFamily,
    matcher: FontFaceMatcher,
    request: FontRequest
  ) -> FontFace? {
    switch family {
    case .generic(.systemUI), .generic(.uiSansSerif):
      .systemUI(for: request)
    case .generic(let generic):
      firstFace(inFamilies: generic.candidateFamilyNames, matcher: matcher)
    case .named(let name): firstFace(inFamilies: [name], matcher: matcher)
    }
  }

  /// The best face of the first of these families that has any.
  private func firstFace(inFamilies names: [String], matcher: FontFaceMatcher) -> FontFace? {
    for name in names {
      if let face = matcher.bestFace(among: catalog.faces(inFamily: name)) {
        return face
      }
    }
    return nil
  }
}
