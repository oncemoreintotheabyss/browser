/// Writes definitions back as IDL text in one canonical layout: extended attributes on their own
/// line, one member per line indented by two spaces, a blank line between definitions.
public struct IDLWriter: Sendable {
  /// Whether to end each definition's first line and each member's line with a comment giving
  /// where it was declared, as `// line:column`.
  public var showsLocations: Bool

  public init(showsLocations: Bool = false) {
    self.showsLocations = showsLocations
  }

  public func write(_ definitions: [IDLDefinition]) -> String {
    definitions.map(write).joined(separator: "\n")
  }

  public func write(_ definition: IDLDefinition) -> String {
    var text = ""
    if !definition.extendedAttributes.isEmpty {
      text += definition.extendedAttributes.idlText + "\n"
    }
    text += line(header(of: definition), at: definition.location)
    let members = memberLines(of: definition)
    guard let members else { return text }
    text += members.joined()
    return text + "};\n"
  }

  /// A line, with the location comment when locations are shown.
  func line(_ text: String, at location: SourceLocation) -> String {
    guard showsLocations else { return text + "\n" }
    return "\(text)  // \(location.line):\(location.column)\n"
  }

  /// The first line, which for a definition with members ends with `{`.
  private func header(of definition: IDLDefinition) -> String {
    let name = IDLIdentifier.escaped(definition.name)
    switch definition {
    case .callbackFunction(let callback):
      return "callback \(name) = \(callback.returnType) (\(callback.arguments.idlText));"
    case .callbackInterface: return "callback interface \(name) {"
    case .dictionary(let dictionary):
      return partial(dictionary.isPartial) + "dictionary \(name)"
        + inheritance(dictionary.inheritance) + " {"
    case .enumeration(let enumeration):
      let values = enumeration.values.map { "\"\($0)\"" }.joined(separator: ", ")
      return "enum \(name) { \(values) };"
    case .includes(let includes):
      return "\(name) includes \(IDLIdentifier.escaped(includes.mixin));"
    case .interface(let interface):
      return partial(interface.isPartial) + "interface \(name)"
        + inheritance(interface.inheritance) + " {"
    case .interfaceMixin(let mixin): return partial(mixin.isPartial) + "interface mixin \(name) {"
    case .namespace(let namespace): return partial(namespace.isPartial) + "namespace \(name) {"
    case .typedef(let typedef): return "typedef \(typedef.type) \(name);"
    }
  }

  private func memberLines(of definition: IDLDefinition) -> [String]? {
    switch definition {
    case .callbackInterface(let interface): memberLines(interface.members)
    case .dictionary(let dictionary):
      dictionary.members.map { line("  \($0)", at: $0.location) }
    case .interface(let interface): memberLines(interface.members)
    case .interfaceMixin(let mixin): memberLines(mixin.members)
    case .namespace(let namespace): memberLines(namespace.members)
    case .callbackFunction, .enumeration, .includes, .typedef: nil
    }
  }

  private func memberLines(_ members: [IDLMember]) -> [String] {
    members.map { line("  \($0)", at: $0.location) }
  }

  private func partial(_ isPartial: Bool) -> String { isPartial ? "partial " : "" }

  private func inheritance(_ name: String?) -> String {
    name.map { " : " + IDLIdentifier.escaped($0) } ?? ""
  }
}
