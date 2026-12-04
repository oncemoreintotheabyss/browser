/// Which picture of a band: of which rendering of the page, which band, at
/// which display scale.
struct BandKey: Hashable, Sendable {
  /// The page's count of shown renderings when this one was shown: a new
  /// display list has a new number.
  let rendering: Int

  let band: Int

  let scale: Double
}
