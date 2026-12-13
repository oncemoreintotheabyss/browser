/// The [[ParameterMap]] of a mapped arguments object: which of its indices
/// stand for a parameter, and the environment slot that holds it.
struct ParameterMap {
  var environment: JSObject
  var slots: [UInt32: Int] = [:]
}

/// Arguments exotic objects: the mapped arguments object a sloppy mode
/// function with simple parameters gets, whose mapped indices alias the
/// parameters' bindings.
///
/// A mapped index is an ordinary data property in the element store whose
/// value lives in the environment slot instead: reading it reads the slot,
/// and replacing it writes both. Deleting it, redefining it as an accessor,
/// or making it non-writable unmaps it, after which it is an ordinary
/// property holding the last value.
///
/// ECMA-262 section 10.4.4: <https://tc39.es/ecma262/#sec-arguments-exotic-objects>
extension JSHeap {
  /// An arguments exotic object with an empty [[ParameterMap]]: ordinary
  /// until `mapArgument` maps an index. CreateMappedArgumentsObject's
  /// properties are the caller's to define.
  ///
  /// ECMA-262 section 10.4.4.7: <https://tc39.es/ecma262/#sec-createmappedargumentsobject>
  public mutating func makeMappedArguments(prototype: JSObject?) -> JSObject {
    makeObject(kind: .mappedArguments, prototype: prototype)
  }

  /// Maps the index to a slot of the environment, which every mapped index
  /// of one object shares. An index the object has no data property for is
  /// left unmapped, as is an index of an object that is not a mapped
  /// arguments object.
  public mutating func mapArgument(
    _ arguments: JSObject,
    index: UInt32,
    toSlot slot: Int,
    of environment: JSObject
  ) {
    guard objects[arguments.index].kind == .mappedArguments,
      let property = ownProperty(of: arguments, .index(index)), !property.isAccessor
    else { return }
    writeBarrier(arguments, storing: .object(environment))
    var map = parameterMaps[arguments.index] ?? ParameterMap(environment: environment)
    precondition(map.environment == environment, "Arguments mapped to two environments")
    map.slots[index] = slot
    parameterMaps[arguments.index] = map
  }

  /// The environment and slot a mapped index stands for, or nil.
  func mappedSlot(_ object: JSObject, _ index: UInt32) -> (environment: JSObject, slot: Int)? {
    guard objects[object.index].kind == .mappedArguments, let map = parameterMaps[object.index],
      let slot = map.slots[index]
    else { return nil }
    return (map.environment, slot)
  }

  mutating func unmapArgument(_ object: JSObject, _ index: UInt32) {
    guard objects[object.index].kind == .mappedArguments else { return }
    parameterMaps[object.index]?.slots[index] = nil
  }

  /// [[DefineOwnProperty]] for an index: OrdinaryDefineOwnProperty, whose
  /// current value (and so a non-writable result's value) is the mapped
  /// slot's and which writes a new value to it, then unmapping for an
  /// accessor or a non-writable property.
  ///
  /// ECMA-262 section 10.4.4.2: <https://tc39.es/ecma262/#sec-arguments-exotic-objects-defineownproperty-p-desc>
  mutating func mappedArgumentsDefineOwnProperty(
    _ object: JSObject,
    _ index: UInt32,
    _ descriptor: PropertyDescriptor
  ) -> Bool {
    guard ordinaryDefineOwnProperty(object, .index(index), descriptor) else { return false }
    if descriptor.isAccessorDescriptor || descriptor.writable == false {
      unmapArgument(object, index)
    }
    return true
  }
}
