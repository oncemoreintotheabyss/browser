/// The IDL of every spec, merged: each name's definition, the partials that add to it, and the
/// mixins each interface includes.
struct IDLDefinitions {
  typealias Located = (spec: String, definition: IDLDefinition)

  private var definitions: [String: Located] = [:]
  private var partials: [String: [Located]] = [:]
  private var mixins: [String: [String]] = [:]

  private static let exposable: Set = ["callback interface", "interface", "namespace"]
  private static let namedMembers: Set = ["attribute", "const", "operation"]

  /// Adds one spec's IDL. A name defined twice keeps the first spec's definition.
  mutating func add(_ parsed: IDLExtract.Parsed, spec: String) {
    for (name, definition) in parsed.idlNames where definitions[name] == nil {
      definitions[name] = (spec, definition)
    }
    for (name, extensions) in parsed.idlExtendedNames {
      for definition in extensions {
        if definition.type == "includes", let target = definition.target,
          let mixin = definition.includes
        {
          mixins[target, default: []].append(mixin)
        } else {
          partials[name, default: []].append((spec, definition))
        }
      }
    }
  }

  func interfaces(exposedOn global: String) -> [WebrefInterface] {
    definitions
      .filter { _, located in isExposedInterface(located.definition, on: global) }
      .map { name, located in
        WebrefInterface(
          name: name, kind: located.definition.type, spec: located.spec,
          members: members(of: name, located: located, on: global))
      }
      .sorted { $0.name < $1.name }
  }

  private func isExposedInterface(_ definition: IDLDefinition, on global: String) -> Bool {
    guard Self.exposable.contains(definition.type), definition.isExposed(on: global) == true else {
      return false
    }
    let hasConstants = definition.members?.contains { $0.type == "const" } ?? false
    return definition.type != "callback interface" || hasConstants
  }

  /// The definition, its partials, and its mixins and theirs, each where exposed on `global`.
  private func sources(of name: String, located: Located, on global: String) -> [Located] {
    var sources = [located] + (partials[name] ?? [])
    for mixin in mixins[name] ?? [] {
      if let definition = definitions[mixin] {
        sources.append(definition)
      }
      sources += partials[mixin] ?? []
    }
    return sources.filter { $0.definition.isExposed(on: global) ?? true }
  }

  private func members(of name: String, located: Located, on global: String) -> [WebrefMember] {
    var seen = Set<String>()
    var members: [WebrefMember] = []
    for source in sources(of: name, located: located, on: global) {
      for member in source.definition.members ?? [] where isNamed(member, on: global) {
        let isStatic = member.special == "static"
        let name = member.name ?? ""
        guard seen.insert("\(isStatic) \(name)").inserted else { continue }
        members.append(
          WebrefMember(name: name, kind: member.type, isStatic: isStatic, spec: source.spec))
      }
    }
    return members.sorted { ($0.name, $0.isStatic ? 1 : 0) < ($1.name, $1.isStatic ? 1 : 0) }
  }

  private func isNamed(_ member: IDLDefinition.Member, on global: String) -> Bool {
    Self.namedMembers.contains(member.type) && !(member.name ?? "").isEmpty
      && IDLDefinition.isExposed(member.extAttrs, on: global) ?? true
  }
}
