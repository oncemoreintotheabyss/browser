/// How a page someone flagged is hidden when they come back to it.
public enum FlaggedPageCover: String, CaseIterable, Codable, Sendable {
  /// The page, blurred.
  case blur
  /// The page in large squares of color.
  case pixelate
  /// Nothing of the page: a plain background, light or dark as the system is.
  case opaque
}
