import JSBytecode
import JSHeap

/// Classes: ClassDefinitionEvaluation's objects, methods, fields, and
/// `super` (ECMA-262 sections 15.7 and 13.3.7).
extension JSRuntime {
  mutating func executeClass(_ instruction: Instruction, _ state: inout ExecutionState)
    throws(JSThrow)
  {
    switch instruction {
    case .createClass(let first, let function, let environment):
      try createClass(first, function, environment: value(environment, state), state)
    case .defineClassMethod(let object, let key, let function, let kind):
      try defineClassMethod(value(object, state), value(key, state), value(function, state), kind)
    case .setClassFields(let constructor, let fields):
      if let object = value(constructor, state).object {
        let slots = InternalSlots(
          kind: InternalSlotKind.classFields.rawValue, values: [value(fields, state)])
        heap.setInternalSlots(slots, of: object)
      }
    case .initializeFields:
      try initializeFields(of: value(.callee, state), on: value(.this, state))
    case .getSuperConstructor(let destination):
      set(destination, state, superConstructor(state))
    case .superCall(let destination, let first, let count):
      let base = state.base + Int(first.index)
      let arguments = (0..<Int(count)).map { heap[register: base + 2 + $0] }
      set(destination, state, try superCall(value(first, state), arguments, state))
    case .superCallWithSpread(let destination, let first):
      let arguments = try arrayElements(heap[register: state.base + Int(first.index) + 2])
      set(destination, state, try superCall(value(first, state), arguments, state))
    case .getSuperBase(let destination):
      set(destination, state, try superBase(state))
    case .getSuperProperty(let destination, let base, let key):
      set(destination, state, try getSuperProperty(value(base, state), value(key, state), state))
    case .setSuperProperty(let base, let key, let source):
      try setSuperProperty(value(base, state), value(key, state), value(source, state), state)
    default: try executePrivate(instruction, &state)
    }
  }

  /// Steps 5 to 18 of ClassDefinitionEvaluation: the prototype's and the
  /// constructor's parents, the prototype, and the constructor.
  ///
  /// ECMA-262 section 15.7.14: <https://tc39.es/ecma262/#sec-runtime-semantics-classdefinitionevaluation>
  private mutating func createClass(
    _ first: Register,
    _ function: FunctionIndex,
    environment: JSValue,
    _ state: ExecutionState
  ) throws(JSThrow) {
    let realm = realms[state.realm]
    var prototypeParent: JSObject? = realm.objectPrototype
    var constructorParent = realm.functionPrototype
    let superclass = value(first.advanced(by: 1), state)
    if !superclass.isEmpty, !superclass.isNull {
      guard let superObject = superclass.object, heap.isConstructor(superclass) else {
        throw makeError(.typeError, "Class extends value is not a constructor or null")
      }
      let parent = try get(superObject, keys.prototype, receiver: superclass)
      guard parent.isObject || parent.isNull else {
        throw makeError(.typeError, "Class extends value does not have a valid prototype")
      }
      prototypeParent = parent.object
      constructorParent = superObject
    } else if superclass.isNull {
      prototypeParent = nil
    }
    let prototype = heap.makeObject(prototype: prototypeParent)
    set(first.advanced(by: 1), state, .object(prototype))
    let codeID = codes[state.codeID].functions[Int(function.index)]
    let code = codes[codeID]
    var flags: FunctionFlags = [.strict, .constructor, .classConstructor]
    if code.isDerived { flags.insert(.derived) }
    let slots = FunctionSlots(
      code: UInt32(codeID), realm: code.realm, environment: environment,
      homeObject: .object(prototype), flags: flags)
    let constructor = heap.makeFunction(slots, prototype: constructorParent)
    defineFunctionProperties(constructor, length: code.block.length, name: code.name)
    _ = try? heap.defineOwnProperty(
      constructor, keys.prototype,
      .data(.object(prototype), writable: false, enumerable: false, configurable: false))
    defineBuiltinProperty(prototype, keys.constructor, .object(constructor))
    set(first, state, .object(constructor))
  }

  /// DefineMethodProperty, or a class getter or setter: not enumerable,
  /// with the object as the function's [[HomeObject]].
  private mutating func defineClassMethod(
    _ object: JSValue,
    _ keyValue: JSValue,
    _ function: JSValue,
    _ kind: UInt8
  ) throws(JSThrow) {
    guard let target = object.object else { return }
    setHomeObject(function, home: object)
    let key = try toPropertyKey(keyValue)
    let descriptor: PropertyDescriptor =
      switch kind {
      case 1: PropertyDescriptor(getter: function, enumerable: false, configurable: true)
      case 2: PropertyDescriptor(setter: function, enumerable: false, configurable: true)
      default: .data(function, writable: true, enumerable: false, configurable: true)
      }
    let defined: Bool
    do {
      defined = try heap.defineOwnProperty(target, key, descriptor)
    } catch {
      throw objectOperationError(error)
    }
    if !defined { throw makeError(.typeError, "Cannot redefine a class element") }
  }

  /// InitializeInstanceElements ( O, constructor ): each field of the
  /// constructor, in order, defined on the object. A key that is a Private
  /// Name adds a private element; the compiler puts the private methods
  /// first.
  ///
  /// ECMA-262 section 7.3.34: <https://tc39.es/ecma262/#sec-initializeinstanceelements>
  mutating func initializeFields(of constructor: JSValue, on this: JSValue) throws(JSThrow) {
    guard let fields = slotValue(of: constructor, .classFields)?.object else { return }
    let length = heap.length(ofArray: fields)
    var position: UInt32 = 0
    while position + 1 < length {
      let key = try get(fields, .index(position), receiver: .object(fields))
      let initializer = try get(fields, .index(position + 1), receiver: .object(fields))
      let value =
        initializer.isUndefined
        ? JSValue.undefined : try callFunction(initializer, this: this, arguments: [])
      if hasSlots(key, .privateName) {
        try addPrivateElement(this, key, value)
      } else {
        try defineField(this, try toPropertyKey(key), value)
      }
      position += 2
    }
  }
}
