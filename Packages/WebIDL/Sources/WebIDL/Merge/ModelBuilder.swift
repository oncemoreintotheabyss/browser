/// Collects the definitions of fragments, then merges partials and includes statements into them.
///
/// https://webidl.spec.whatwg.org/#using-mixins-and-partials
struct ModelBuilder {
  var model = IDLModel()
  private var locations: [String: SourceLocation] = [:]
  private var partials: [IDLDefinition] = []
  private var includes: [IDLIncludes] = []

  mutating func add(_ fragment: IDLFragment) {
    model.diagnostics += fragment.diagnostics
    for definition in fragment.definitions {
      add(definition)
    }
  }

  mutating func build() -> IDLModel {
    for partial in partials {
      merge(partial)
    }
    for statement in includes {
      include(statement)
    }
    return model
  }

  private mutating func add(_ definition: IDLDefinition) {
    switch definition {
    case .includes(let statement):
      includes.append(statement)
      return
    case .dictionary(let dictionary) where dictionary.isPartial:
      partials.append(definition)
      return
    case .interface(let interface) where interface.isPartial:
      partials.append(definition)
      return
    case .interfaceMixin(let mixin) where mixin.isPartial:
      partials.append(definition)
      return
    case .namespace(let namespace) where namespace.isPartial:
      partials.append(definition)
      return
    default:
      break
    }
    guard claim(definition.name, at: definition.location) else { return }
    register(definition)
  }

  /// Records that `name` is defined at `location`, or reports that it already was.
  /// https://webidl.spec.whatwg.org/#idl-names
  private mutating func claim(_ name: String, at location: SourceLocation) -> Bool {
    if let first = locations[name] {
      report(
        "duplicate-definition", "\(name) is already defined at \(first)", at: location)
      return false
    }
    locations[name] = location
    return true
  }

  private mutating func register(_ definition: IDLDefinition) {
    switch definition {
    case .callbackFunction(let callback): model.callbackFunctions[callback.name] = callback
    case .callbackInterface(let interface): model.callbackInterfaces[interface.name] = interface
    case .dictionary(let dictionary): model.dictionaries[dictionary.name] = dictionary
    case .enumeration(let enumeration): model.enumerations[enumeration.name] = enumeration
    case .includes: break
    case .interface(let interface):
      let origin = IDLMemberOrigin(
        kind: .interface, name: interface.name,
        extendedAttributes: interface.extendedAttributes, location: interface.location)
      model.interfaces[interface.name] = IDLMergedInterface(
        name: interface.name,
        inheritance: interface.inheritance,
        extendedAttributes: interface.extendedAttributes,
        members: interface.members.map { IDLMergedMember(member: $0, origin: origin) },
        location: interface.location
      )
    case .interfaceMixin(let mixin):
      model.interfaceMixins[mixin.name] = Self.container(
        name: mixin.name, kind: .interfaceMixin, members: mixin.members,
        extendedAttributes: mixin.extendedAttributes, location: mixin.location)
    case .namespace(let namespace):
      model.namespaces[namespace.name] = Self.container(
        name: namespace.name, kind: .namespace, members: namespace.members,
        extendedAttributes: namespace.extendedAttributes, location: namespace.location)
    case .typedef(let typedef): model.typedefs[typedef.name] = typedef
    }
  }

  private static func container(
    name: String,
    kind: IDLMemberOrigin.Kind,
    members: [IDLMember],
    extendedAttributes: [IDLExtendedAttribute],
    location: SourceLocation
  ) -> IDLMergedMemberContainer {
    let origin = IDLMemberOrigin(
      kind: kind, name: name, extendedAttributes: extendedAttributes, location: location)
    return IDLMergedMemberContainer(
      name: name,
      extendedAttributes: extendedAttributes,
      members: members.map { IDLMergedMember(member: $0, origin: origin) },
      location: location
    )
  }

  mutating func report(_ rule: String, _ message: String, at location: SourceLocation) {
    model.diagnostics.append(IDLDiagnostic(rule: rule, message: message, location: location))
  }
}
