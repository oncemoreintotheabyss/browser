import Foundation

/// An interface or namespace that webref's IDL exposes on a global, such as `Window`, with the
/// named members exposed there.
public struct WebrefInterface: Equatable, Sendable {
  public var name: String
  /// `interface`, `namespace`, or `callback interface`, as WebIDL names the definition.
  public var kind: String
  /// The shortname of the spec whose IDL defines it (not a partial of it).
  public var spec: String
  /// Its named attributes, constants, and operations, each once, from its definition, its
  /// partials, and the mixins it includes, sorted by name.
  public var members: [WebrefMember]

  public init(name: String, kind: String, spec: String, members: [WebrefMember]) {
    self.name = name
    self.kind = kind
    self.spec = spec
    self.members = members
  }
}

/// A named member of a `WebrefInterface`.
public struct WebrefMember: Equatable, Sendable {
  public var name: String
  /// `attribute`, `const`, or `operation`.
  public var kind: String
  /// Whether it is a static member, on the interface object rather than its prototype.
  public var isStatic: Bool
  /// The shortname of the spec whose IDL declares it: a partial or a mixin may be another's.
  public var spec: String

  public init(name: String, kind: String, isStatic: Bool, spec: String) {
    self.name = name
    self.kind = kind
    self.isStatic = isStatic
    self.spec = spec
  }
}

extension Webref {
  /// Every interface, namespace, and callback interface with constants that the IDL in
  /// `ed/idlparsed/` exposes on a global, sorted by name. `[Exposed]` on a partial, a mixin, or
  /// a member narrows where its members are, and `[Exposed=*]` is everywhere.
  public func interfaces(exposedOn global: String) throws -> [WebrefInterface] {
    var definitions = IDLDefinitions()
    for (spec, file) in try specs(in: "idlparsed") {
      definitions.add(try decode(IDLExtract.self, from: file).idlparsed, spec: spec)
    }
    return definitions.interfaces(exposedOn: global)
  }
}
