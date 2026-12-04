/// Writing merged definitions, for checking a model by eye.
extension IDLWriter {
  /// An interface with everything it has: its own members, its partials', its mixins', then
  /// each interface it inherits from in turn, nearest first. Each group of members starts with a
  /// comment naming the definition it was declared in and where.
  public func writeFlattened(_ interface: IDLMergedInterface, in model: IDLModel) -> String {
    model.inheritanceChain(of: interface).enumerated().map { index, ancestor in
      var text = index == 0 ? "" : "// inherited by \(interface.name)\n"
      text += write(ancestor)
      return text
    }.joined(separator: "\n")
  }

  /// A merged interface, its members grouped by the definition they were declared in.
  public func write(_ interface: IDLMergedInterface) -> String {
    var text = ""
    if !interface.extendedAttributes.isEmpty {
      text += interface.extendedAttributes.idlText + "\n"
    }
    let inheritance = interface.inheritance.map { " : \($0)" } ?? ""
    text += line("interface \(interface.name)\(inheritance) {", at: interface.location)
    var currentOrigin: IDLMemberOrigin?
    for merged in interface.members {
      if merged.origin != currentOrigin {
        currentOrigin = merged.origin
        text += "  // \(Self.describe(merged.origin))\n"
      }
      text += line("  \(merged.member)", at: merged.member.location)
    }
    return text + "};\n"
  }

  private static func describe(_ origin: IDLMemberOrigin) -> String {
    let kind: String
    switch origin.kind {
    case .interface: kind = "interface"
    case .interfaceMixin: kind = "interface mixin"
    case .namespace: kind = "namespace"
    case .partialInterface: kind = "partial interface"
    case .partialInterfaceMixin: kind = "partial interface mixin"
    case .partialNamespace: kind = "partial namespace"
    }
    let annotations =
      origin.extendedAttributes.isEmpty ? "" : " \(origin.extendedAttributes.idlText)"
    return "\(kind) \(origin.name)\(annotations), \(origin.location)"
  }
}
