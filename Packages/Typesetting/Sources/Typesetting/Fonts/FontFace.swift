/// One face of a family, described in CSS terms, as plain data.
///
/// This is what ``FontFaceMatcher`` chooses between. A ``FontCatalog`` makes
/// these from whatever it knows about its fonts.
struct FontFace: Sendable, Hashable {
  /// The name ``DisplayList/FontSource/installed(postScriptName:)`` carries.
  var postScriptName: String

  /// The family the face belongs to, as the font names it.
  var family: String

  /// The face's weight on the CSS scale, 1 to 1000.
  var weight: Double

  /// The face's width as a CSS percentage of normal.
  var stretch: Double

  /// Whether the face is italic or oblique.
  var isSlanted: Bool

  /// Whether this is the system UI font, which has no public PostScript
  /// name and is made by its type, at any weight (it is variable).
  var isSystemUI = false

  /// The system UI font as a request wants it: its weight on the `wght`
  /// axis, italic when slanted text was asked for.
  static func systemUI(for request: FontRequest) -> Self {
    Self(
      postScriptName: "", family: "system-ui", weight: request.weight, stretch: 100,
      isSlanted: request.style != .normal, isSystemUI: true)
  }
}
