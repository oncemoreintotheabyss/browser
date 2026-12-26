/// The keys of the two properties every function object has, which the
/// interpreter makes and keeps alive.
public struct FunctionPropertyKeys: Hashable, Sendable {
  public let length: PropertyKey
  public let name: PropertyKey

  public init(length: PropertyKey, name: PropertyKey) {
    self.length = length
    self.name = name
  }
}

/// The shape of a function object with only its `length` and `name`, found
/// once for the keys it was found for.
struct FunctionPropertiesShape {
  let keys: FunctionPropertyKeys
  let shape: UInt32
}

extension JSHeap {
  /// A new ECMAScript function object with its `length` and `name`
  /// (OrdinaryFunctionCreate, then SetFunctionLength and SetFunctionName):
  /// read-only, not enumerable, configurable data properties, as defining
  /// them one after the other would make them, on a shape found once rather
  /// than for every function.
  ///
  /// ECMA-262 section 10.2.3: <https://tc39.es/ecma262/#sec-ordinaryfunctioncreate>
  public mutating func makeFunction(
    _ slots: FunctionSlots,
    prototype: JSObject?,
    length: Double,
    name: JSValue,
    keys: FunctionPropertyKeys
  ) -> JSObject {
    let function = makeFunction(slots, prototype: prototype)
    objects[function.index].shape = functionPropertiesShape(keys)
    writeBarrier(function, storing: name)
    objects[function.index].slots[0] = .number(length)
    objects[function.index].slots[1] = name
    return function
  }

  private mutating func functionPropertiesShape(_ keys: FunctionPropertyKeys) -> UInt32 {
    if let found = functionShape, found.keys == keys { return found.shape }
    let withLength = shapes.adding(keys.length, [.configurable], to: ShapeTree.emptyShape)
    let shape = shapes.adding(keys.name, [.configurable], to: withLength)
    functionShape = FunctionPropertiesShape(keys: keys, shape: shape)
    return shape
  }
}
