/// The definitions of a set of IDL fragments, merged and validated: partial definitions are
/// combined with the definitions they extend, included mixins' members are added to their
/// interfaces, and every error found is in `diagnostics`.
///
/// ```swift
/// let model = IDLModel(fragments: sources.map { IDLParser(source: $0.text, sourceName: $0.name).parse() })
/// let node = model.interfaces["Node"]
/// ```
public struct IDLModel: Sendable, Codable, Hashable {
  public internal(set) var callbackFunctions: [String: IDLCallbackFunction] = [:]
  public internal(set) var callbackInterfaces: [String: IDLCallbackInterface] = [:]

  /// Dictionaries, each with its partial dictionaries' members appended.
  public internal(set) var dictionaries: [String: IDLDictionary] = [:]

  public internal(set) var enumerations: [String: IDLEnumeration] = [:]
  public internal(set) var interfaceMixins: [String: IDLMergedMemberContainer] = [:]
  public internal(set) var interfaces: [String: IDLMergedInterface] = [:]
  public internal(set) var namespaces: [String: IDLMergedMemberContainer] = [:]
  public internal(set) var typedefs: [String: IDLTypedef] = [:]

  /// The fragments' syntax errors, then the errors found merging, then the validation errors
  /// and warnings.
  public internal(set) var diagnostics: [IDLDiagnostic] = []

  /// Merges and validates `fragments`, taken in order: where two definitions conflict, the first
  /// is kept and the second is reported.
  public init(fragments: [IDLFragment]) {
    var builder = ModelBuilder()
    for fragment in fragments {
      builder.add(fragment)
    }
    self = builder.build()
    diagnostics += Validator(model: self).diagnostics()
  }

  /// An empty model, for `ModelBuilder` to fill.
  init() {}

  /// The errors, without the warnings.
  public var errors: [IDLDiagnostic] { diagnostics.filter { $0.severity == .error } }
}
