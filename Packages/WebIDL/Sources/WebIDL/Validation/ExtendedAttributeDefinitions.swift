/// The kinds of construct an extended attribute can appear on.
enum ExtendedAttributeTarget: String, CaseIterable {
  case argument
  case attribute
  case callbackFunction = "callback function"
  case callbackInterface = "callback interface"
  case constant
  case constructor
  case declaration = "iterable, maplike or setlike declaration"
  case dictionary
  case dictionaryMember = "dictionary member"
  case enumeration
  case interface
  case interfaceMixin = "interface mixin"
  case namespace
  case operation
  case partialInterface = "partial interface"
  case partialInterfaceMixin = "partial interface mixin"
  case partialNamespace = "partial namespace"
  case stringifier
  case type
  case typedef
}

/// The syntaxes of an extended attribute's value, as `IDLExtendedAttribute.Value` cases.
enum ExtendedAttributeSyntax: String {
  case identifier
  case identifierList = "identifier list"
  case namedArgumentList = "named argument list"
  case none = "no arguments"
  case wildcard
}

/// Where an extended attribute defined by Web IDL may appear and which syntaxes it takes.
struct ExtendedAttributeDefinition {
  var targets: Set<ExtendedAttributeTarget>
  var syntaxes: Set<ExtendedAttributeSyntax>

  /// The extended attributes Web IDL defines, one entry per line, alphabetized.
  /// https://webidl.spec.whatwg.org/#js-extended-attributes and
  /// https://webidl.spec.whatwg.org/#js-legacy-extended-attributes
  static let webIDL: [String: ExtendedAttributeDefinition] = [
    "AllowResizable": Self(targets: [.type], syntaxes: [.none]),
    "AllowShared": Self(targets: [.type], syntaxes: [.none]),
    "Clamp": Self(targets: [.type], syntaxes: [.none]),
    "CrossOriginIsolated": Self(targets: exposureTargets, syntaxes: [.none]),
    "Default": Self(targets: [.operation], syntaxes: [.none]),
    "EnforceRange": Self(targets: [.type], syntaxes: [.none]),
    "Exposed": Self(
      targets: exposureTargets.union([.callbackInterface]),
      syntaxes: [.identifier, .identifierList, .wildcard]),
    "Global": Self(
      targets: [.interface, .partialInterface], syntaxes: [.identifier, .identifierList]),
    "LegacyFactoryFunction": Self(targets: [.interface], syntaxes: [.namedArgumentList]),
    "LegacyLenientSetter": Self(targets: [.attribute], syntaxes: [.none]),
    "LegacyLenientThis": Self(targets: [.attribute], syntaxes: [.none]),
    "LegacyNamespace": Self(targets: [.interface], syntaxes: [.identifier]),
    "LegacyNoInterfaceObject": Self(targets: [.interface], syntaxes: [.none]),
    "LegacyNullToEmptyString": Self(targets: [.type], syntaxes: [.none]),
    "LegacyOverrideBuiltIns": Self(targets: [.interface, .partialInterface], syntaxes: [.none]),
    "LegacyTreatNonObjectAsNull": Self(targets: [.callbackFunction], syntaxes: [.none]),
    "LegacyUnenumerableNamedProperties": Self(targets: [.interface], syntaxes: [.none]),
    "LegacyUnforgeable": Self(targets: [.attribute, .operation], syntaxes: [.none]),
    "LegacyWindowAlias": Self(targets: [.interface], syntaxes: [.identifier, .identifierList]),
    "NewObject": Self(targets: [.operation], syntaxes: [.none]),
    "PutForwards": Self(targets: [.attribute], syntaxes: [.identifier]),
    "Replaceable": Self(targets: [.attribute], syntaxes: [.none]),
    "SameObject": Self(targets: [.attribute], syntaxes: [.none]),
    "SecureContext": Self(targets: exposureTargets, syntaxes: [.none]),
    "Unscopable": Self(targets: [.attribute, .operation], syntaxes: [.none]),
  ]

  /// "an interface, partial interface, interface mixin, partial interface mixin, namespace,
  /// partial namespace, interface member, interface mixin member, or namespace member", as
  /// [Exposed], [SecureContext] and [CrossOriginIsolated] list.
  /// https://webidl.spec.whatwg.org/#Exposed
  static let exposureTargets: Set<ExtendedAttributeTarget> = [
    .attribute, .constant, .constructor, .declaration, .interface, .interfaceMixin, .namespace,
    .operation, .partialInterface, .partialInterfaceMixin, .partialNamespace, .stringifier,
  ]

  /// Extended attributes Web IDL has renamed or replaced, with what replaced them, from the old
  /// identifiers of their sections. One entry per line, alphabetized.
  static let renamed: [String: String] = [
    "Constructor": "a constructor operation",
    "LenientSetter": "[LegacyLenientSetter]",
    "LenientThis": "[LegacyLenientThis]",
    "NamedConstructor": "[LegacyFactoryFunction]",
    "NoInterfaceObject": "[LegacyNoInterfaceObject]",
    "OverrideBuiltins": "[LegacyOverrideBuiltIns]",
    "PrimaryGlobal": "[Global]",
    "TreatNonObjectAsNull": "[LegacyTreatNonObjectAsNull]",
    "TreatNullAs": "[LegacyNullToEmptyString]",
    "Unforgeable": "[LegacyUnforgeable]",
  ]

  /// Extended attributes defined by other specifications, recognized by name only: where they
  /// may appear is not checked. One entry per line, alphabetized.
  static let definedElsewhere: Set<String> = [
    // HTML.
    "CEReactions",
    "HTMLConstructor",
    "Reflect",
    "ReflectDefault",
    "ReflectNonNegative",
    "ReflectPositive",
    "ReflectPositiveWithFallback",
    "ReflectRange",
    "ReflectSetter",
    "ReflectURL",
    "Serializable",
    "Transferable",
    // WebGL.
    "WebGLHandlesContextLoss",
  ]
}

extension IDLExtendedAttribute.Value {
  /// The syntax of the value, or `nil` for syntaxes no Web IDL extended attribute takes.
  var syntax: ExtendedAttributeSyntax? {
    switch self {
    case .identifier: .identifier
    case .identifierList: .identifierList
    case .namedArgumentList: .namedArgumentList
    case .none: ExtendedAttributeSyntax.none
    case .wildcard: .wildcard
    case .argumentList, .decimal, .integer, .integerList, .string, .unrecognized: nil
    }
  }
}
