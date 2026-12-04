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
    let matcher = FontFaceMatcher(request: request)
    var faces: [FontFace] = []
    for family in request.families {
      guard let face = bestFace(of: family, matcher: matcher) else { continue }
      guard !faces.contains(face) else { continue }

      faces.append(face)
    }
    if faces.isEmpty,
      let face = firstFace(inFamilies: GenericFontFamily.defaultFamilyNames, matcher: matcher)
    {
      faces.append(face)
    }
    guard let first = faces.first else { return nil }

    let fonts = faces.map {
      Font(source: .installed(postScriptName: $0.postScriptName), size: request.size)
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

  private func bestFace(of family: FontFamily, matcher: FontFaceMatcher) -> FontFace? {
    switch family {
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
