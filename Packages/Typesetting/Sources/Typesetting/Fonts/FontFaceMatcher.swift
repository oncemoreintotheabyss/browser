/// Chooses the face of one family that best fits a request: step 4 of the
/// CSS font matching algorithm,
/// <https://drafts.csswg.org/css-fonts-4/#font-style-matching>.
///
/// The faces are narrowed by stretch, then by style, then by weight. Size
/// does not narrow anything: every face here is scalable.
struct FontFaceMatcher {
  /// The wanted weight, 1 to 1000.
  var weight: Double

  /// The wanted style.
  var style: FontStyle

  /// The wanted stretch, a percentage.
  var stretch: Double

  /// A matcher for a request's weight, style, and stretch.
  init(request: FontRequest) {
    weight = request.weight
    style = request.style
    stretch = request.stretch
  }

  /// The best face, or nil when there are none. Among faces that fit
  /// equally, the earliest wins.
  func bestFace(among faces: [FontFace]) -> FontFace? {
    guard let bestStretch = bestStretch(among: faces.map(\.stretch)) else { return nil }

    let stretched = faces.filter { $0.stretch == bestStretch }
    let wantsSlanted = style != .normal
    let styled = stretched.filter { $0.isSlanted == wantsSlanted }
    let candidates = styled.isEmpty ? stretched : styled
    let bestWeight = bestWeight(among: candidates.map(\.weight))
    return candidates.first { $0.weight == bestWeight }
  }

  /// At or under normal width, narrower faces are tried before wider ones;
  /// above it, wider before narrower. Either way the nearest wins.
  func bestStretch(among stretches: [Double]) -> Double? {
    let narrower = stretches.filter { $0 <= stretch }.max()
    let wider = stretches.filter { $0 >= stretch }.min()
    return stretch <= 100 ? narrower ?? wider : wider ?? narrower
  }

  /// A weight from 400 to 500 looks up to 500 first, then lighter, then
  /// bolder. A lighter request looks lighter first; a bolder one, bolder
  /// first.
  func bestWeight(among weights: [Double]) -> Double? {
    let lighter = weights.filter { $0 <= weight }.max()
    let bolder = weights.filter { $0 >= weight }.min()
    if weight < 400 {
      return lighter ?? bolder
    }
    if weight > 500 {
      return bolder ?? lighter
    }
    let upToMedium = weights.filter { $0 >= weight && $0 <= 500 }.min()
    return upToMedium ?? lighter ?? bolder
  }
}
