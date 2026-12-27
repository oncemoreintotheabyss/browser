/// One spec's file in webref's `ed/idlparsed/`: its IDL, parsed.
struct IDLExtract: Decodable {
  struct Parsed: Decodable {
    /// Each name the spec defines.
    var idlNames: [String: IDLDefinition]
    /// The spec's partials and `includes` statements, by the name they add to.
    var idlExtendedNames: [String: [IDLDefinition]]
  }

  var idlparsed: Parsed
}

/// A definition, partial, or `includes` statement of webref's parsed IDL: the parts of it the
/// coverage checks read.
struct IDLDefinition: Decodable {
  struct Member: Decodable {
    var type: String
    var name: String?
    /// `static`, `getter`, `stringifier`, and so on; empty for none.
    var special: String?
    var extAttrs: [ExtendedAttribute]?
  }

  struct ExtendedAttribute: Decodable {
    var name: String
    var rhs: IDLExtendedAttributeValue?
  }

  var type: String
  var extAttrs: [ExtendedAttribute]?
  var members: [Member]?
  /// An `includes` statement's interface and mixin.
  var target: String?
  var includes: String?

  /// Whether its `[Exposed]` names `global` or `*`, or nil when it has none.
  func isExposed(on global: String) -> Bool? {
    Self.isExposed(extAttrs, on: global)
  }

  static func isExposed(_ attributes: [ExtendedAttribute]?, on global: String) -> Bool? {
    guard let exposed = attributes?.first(where: { $0.name == "Exposed" }) else { return nil }
    let globals = exposed.rhs?.identifiers ?? []
    return globals.contains(global) || globals.contains("*")
  }
}
