import DisplayList

/// Resolves every font request to the one fake font, `FixedWidth`, at the
/// requested size. Its glyphs are drawn by nothing: no installed font has
/// that name, so a rasterizer skips them.
struct FixedWidthFontResolver: FontResolving {
  /// The PostScript name the fake font goes by.
  static let postScriptName = "FixedWidth"

  func resolve(_ request: FontRequest) -> ResolvedFont? {
    ResolvedFont(
      font: Font(source: .installed(postScriptName: Self.postScriptName), size: request.size),
      family: Self.postScriptName,
      weight: request.weight,
      stretch: request.stretch,
      isSlanted: request.style != .normal
    )
  }
}
