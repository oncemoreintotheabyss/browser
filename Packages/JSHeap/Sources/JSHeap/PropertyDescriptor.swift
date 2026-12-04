/// A Property Descriptor: the fields of a property, each of which may be
/// absent. `[[Get]]` and `[[Set]]` are named `getter` and `setter`.
///
/// ECMA-262 section 6.2.6: <https://tc39.es/ecma262/#sec-property-descriptor-specification-type>
public struct PropertyDescriptor: Equatable, Sendable {
  public var value: JSValue?
  public var writable: Bool?
  public var getter: JSValue?
  public var setter: JSValue?
  public var enumerable: Bool?
  public var configurable: Bool?

  public init(
    value: JSValue? = nil,
    writable: Bool? = nil,
    getter: JSValue? = nil,
    setter: JSValue? = nil,
    enumerable: Bool? = nil,
    configurable: Bool? = nil
  ) {
    self.value = value
    self.writable = writable
    self.getter = getter
    self.setter = setter
    self.enumerable = enumerable
    self.configurable = configurable
  }

  /// A fully populated data descriptor.
  public static func data(
    _ value: JSValue,
    writable: Bool = true,
    enumerable: Bool = true,
    configurable: Bool = true
  ) -> Self {
    Self(value: value, writable: writable, enumerable: enumerable, configurable: configurable)
  }

  /// IsAccessorDescriptor (6.2.6.1).
  public var isAccessorDescriptor: Bool { getter != nil || setter != nil }

  /// IsDataDescriptor (6.2.6.2).
  public var isDataDescriptor: Bool { value != nil || writable != nil }

  /// IsGenericDescriptor (6.2.6.3).
  public var isGenericDescriptor: Bool { !isAccessorDescriptor && !isDataDescriptor }

  /// Whether the descriptor has no fields at all.
  var isEmpty: Bool { isGenericDescriptor && enumerable == nil && configurable == nil }
}

/// The attributes of a property as stored: its flags, and whether it is an
/// accessor.
///
/// ECMA-262 section 6.1.7.1: <https://tc39.es/ecma262/#sec-property-attributes>
struct PropertyAttributes: OptionSet, Hashable, Sendable {
  let rawValue: UInt8

  static let writable = Self(rawValue: 1)
  static let enumerable = Self(rawValue: 2)
  static let configurable = Self(rawValue: 4)
  static let accessor = Self(rawValue: 8)

  /// A data property made by assignment or CreateDataProperty.
  static let defaultData: Self = [.writable, .enumerable, .configurable]
}

/// A property as stored: fully populated. For an accessor, `value` is the
/// getter; `setter` is undefined for a data property.
struct OwnProperty: Equatable {
  var attributes: PropertyAttributes
  var value: JSValue
  var setter: JSValue = .undefined

  var isAccessor: Bool { attributes.contains(.accessor) }

  var descriptor: PropertyDescriptor {
    let enumerable = attributes.contains(.enumerable)
    let configurable = attributes.contains(.configurable)
    if isAccessor {
      return PropertyDescriptor(
        getter: value, setter: setter, enumerable: enumerable, configurable: configurable)
    }
    return .data(
      value, writable: attributes.contains(.writable), enumerable: enumerable,
      configurable: configurable)
  }
}
