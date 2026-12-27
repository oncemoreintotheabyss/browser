/// What a coverage check finds wrong: a gap that is not listed, or an entry of a gap list that
/// does not belong or does not say where its gap is tracked. `list` is the gap list, as
/// `<check>/<module>.txt`.
public enum CoverageProblem: Equatable, Sendable, CustomStringConvertible {
  /// Upstream defines the feature, the package does not implement it, and no list names it.
  case unlisted(feature: String, list: String)
  /// A listed feature the package implements.
  case implemented(feature: String, list: String)
  /// A listed feature upstream does not define, or no longer does.
  case notUpstream(feature: String, list: String)
  /// A feature listed in another module's list than the one upstream defines it in.
  case misfiled(feature: String, list: String, module: String)
  /// A feature listed a second time.
  case listedTwice(feature: String, list: String)
  /// An entry that names neither an issue nor a support decision.
  case withoutReference(feature: String, list: String)
  /// An entry naming a support decision that is not in the package's `decisions/`.
  case missingDecision(feature: String, list: String, decision: String)

  public var description: String {
    switch self {
    case .unlisted(let feature, let list):
      "\(feature) is not implemented and not listed: add it to \(list) \(Self.howToTrack)"
    case .implemented(let feature, let list):
      "\(feature) is implemented: remove it from \(list)"
    case .notUpstream(let feature, let list):
      "\(feature) is listed in \(list), but upstream does not define it: remove it"
    case .misfiled(let feature, let list, let module):
      "\(feature) is listed in \(list), but upstream defines it in \(module): move it there"
    case .listedTwice(let feature, let list):
      "\(feature) is listed twice: remove it from \(list)"
    case .withoutReference(let feature, let list):
      "\(feature) in \(list) names nothing: list it \(Self.howToTrack)"
    case .missingDecision(let feature, let list, let decision):
      "\(feature) in \(list) names \(decision), which is not in the package's decisions/"
    }
  }

  private static let howToTrack = "with an issue (#123) or a support decision (decisions/<file>.md)"
}
