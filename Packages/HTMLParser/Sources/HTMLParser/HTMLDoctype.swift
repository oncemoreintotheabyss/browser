/// The data of a DOCTYPE token.
///
/// A missing name or identifier is `nil`, which is distinct from an empty one:
/// `<!DOCTYPE html PUBLIC "">` has an empty public identifier and a missing system identifier.
public struct HTMLDoctype: Equatable, Sendable {
  public var name: String?
  public var publicIdentifier: String?
  public var systemIdentifier: String?

  /// The force-quirks flag: when set, the document is to be put in quirks mode.
  public var forcesQuirks: Bool

  public init(
    name: String? = nil,
    publicIdentifier: String? = nil,
    systemIdentifier: String? = nil,
    forcesQuirks: Bool = false
  ) {
    self.name = name
    self.publicIdentifier = publicIdentifier
    self.systemIdentifier = systemIdentifier
    self.forcesQuirks = forcesQuirks
  }
}
