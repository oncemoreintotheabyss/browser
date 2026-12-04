/// Turns a font request into fonts. ``FontResolver`` conforms with the
/// system's fonts; the fixed-width fake conforms without any.
protocol FontResolving: Sendable {
  /// The fonts for a request, or nil when there are none at all.
  func resolve(_ request: FontRequest) -> ResolvedFont?
}

extension FontResolver: FontResolving {}
