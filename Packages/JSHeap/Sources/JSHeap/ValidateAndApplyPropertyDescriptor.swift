/// What ValidateAndApplyPropertyDescriptor decided to do to the property.
enum DescriptorOutcome: Equatable {
  case rejected
  /// Valid, and nothing changes.
  case accepted
  case create(OwnProperty)
  case replace(OwnProperty)

  var isAccepted: Bool { self != .rejected }
}

extension JSHeap {
  /// ValidateAndApplyPropertyDescriptor ( O, P, extensible, Desc, current ),
  /// split in two: this half validates and computes the property that results,
  /// and the caller stores it. With no object to apply to it is
  /// IsCompatiblePropertyDescriptor (10.1.6.2).
  ///
  /// ECMA-262 section 10.1.6.3: <https://tc39.es/ecma262/#sec-validateandapplypropertydescriptor>
  func validateAndApplyPropertyDescriptor(
    extensible: Bool,
    _ descriptor: PropertyDescriptor,
    current: OwnProperty?
  ) -> DescriptorOutcome {
    guard let current else {
      guard extensible else { return .rejected }
      return .create(Self.newProperty(from: descriptor))
    }
    if descriptor.isEmpty { return .accepted }
    if !current.attributes.contains(.configurable) {
      if let verdict = validateChangeOfNonConfigurable(descriptor, current: current) {
        return verdict
      }
    }
    return .replace(Self.applying(descriptor, to: current))
  }

  /// IsCompatiblePropertyDescriptor ( Extensible, Desc, Current ): whether
  /// an object could change `current` (fully populated, or nil for no
  /// property) to match the descriptor. A proxy's invariant checks ask it.
  ///
  /// ECMA-262 section 10.1.6.2: <https://tc39.es/ecma262/#sec-iscompatiblepropertydescriptor>
  public func isCompatiblePropertyDescriptor(
    extensible: Bool,
    _ descriptor: PropertyDescriptor,
    current: PropertyDescriptor?
  ) -> Bool {
    let property = current.map(Self.newProperty(from:))
    return validateAndApplyPropertyDescriptor(extensible: extensible, descriptor, current: property)
      .isAccepted
  }

  /// Step 2 of ValidateAndApplyPropertyDescriptor: a property made from the
  /// descriptor's fields, with each absent field at its default.
  private static func newProperty(from descriptor: PropertyDescriptor) -> OwnProperty {
    var attributes: PropertyAttributes = []
    if descriptor.enumerable == true { attributes.insert(.enumerable) }
    if descriptor.configurable == true { attributes.insert(.configurable) }
    if descriptor.isAccessorDescriptor {
      attributes.insert(.accessor)
      return OwnProperty(
        attributes: attributes, value: descriptor.getter ?? .undefined,
        setter: descriptor.setter ?? .undefined)
    }
    if descriptor.writable == true { attributes.insert(.writable) }
    return OwnProperty(attributes: attributes, value: descriptor.value ?? .undefined)
  }

  /// Step 5: what a non-configurable property refuses. Returns nil when the
  /// change may go ahead to step 6.
  private func validateChangeOfNonConfigurable(
    _ descriptor: PropertyDescriptor,
    current: OwnProperty
  ) -> DescriptorOutcome? {
    if descriptor.configurable == true { return .rejected }
    if let enumerable = descriptor.enumerable,
      enumerable != current.attributes.contains(.enumerable)
    {
      return .rejected
    }
    if !descriptor.isGenericDescriptor, descriptor.isAccessorDescriptor != current.isAccessor {
      return .rejected
    }
    if current.isAccessor {
      if let getter = descriptor.getter, !sameValue(getter, current.value) { return .rejected }
      if let setter = descriptor.setter, !sameValue(setter, current.setter) { return .rejected }
    } else if !current.attributes.contains(.writable) {
      if descriptor.writable == true { return .rejected }
      // Returning here leaves the property untouched even when SameValue
      // holds for values that other means can tell apart (NaNs).
      if let value = descriptor.value {
        return sameValue(value, current.value) ? .accepted : .rejected
      }
    }
    return nil
  }

  /// Step 6: the property after applying the descriptor's fields.
  private static func applying(_ descriptor: PropertyDescriptor, to current: OwnProperty)
    -> OwnProperty
  {
    var attributes = current.attributes
    if let enumerable = descriptor.enumerable { attributes.set(.enumerable, enumerable) }
    if let configurable = descriptor.configurable { attributes.set(.configurable, configurable) }
    if !current.isAccessor, descriptor.isAccessorDescriptor {
      attributes.remove(.writable)
      attributes.insert(.accessor)
      return OwnProperty(
        attributes: attributes, value: descriptor.getter ?? .undefined,
        setter: descriptor.setter ?? .undefined)
    }
    if current.isAccessor, descriptor.isDataDescriptor {
      attributes.remove(.accessor)
      attributes.set(.writable, descriptor.writable ?? false)
      return OwnProperty(attributes: attributes, value: descriptor.value ?? .undefined)
    }
    var property = current
    property.attributes = attributes
    if let writable = descriptor.writable { property.attributes.set(.writable, writable) }
    if let value = descriptor.value { property.value = value }
    if let getter = descriptor.getter { property.value = getter }
    if let setter = descriptor.setter { property.setter = setter }
    return property
  }
}

extension PropertyAttributes {
  mutating func set(_ attribute: Self, _ isOn: Bool) {
    if isOn { insert(attribute) } else { remove(attribute) }
  }
}
