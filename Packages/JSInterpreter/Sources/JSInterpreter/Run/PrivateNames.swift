import JSBytecode
import JSHeap

/// What a Private Name names: the [[Kind]] of its PrivateElement.
enum PrivateElementKind: Double {
  case field = 0
  case method = 1
  case accessor = 2
}

/// Private names and the [[PrivateElements]] of objects (ECMA-262 sections
/// 6.2.12 and 7.3.26 to 7.3.32). A Private Name is an object no script can
/// reach, and the objects that have its element are its ephemerons, so an
/// object's private elements are nowhere among its properties and die with
/// it or with the class.
extension JSRuntime {
  mutating func executePrivate(_ instruction: Instruction, _ state: inout ExecutionState)
    throws(JSThrow)
  {
    switch instruction {
    case .newPrivateName(let destination, let description):
      set(destination, state, .object(newPrivateName(state.constants[Int(description.index)])))
    case .definePrivateMethod(let home, let name, let function, let kind):
      definePrivateMethod(value(home, state), value(name, state), value(function, state), kind)
    case .addPrivateElement(let object, let name, let source):
      try addPrivateElement(value(object, state), value(name, state), value(source, state))
    case .getPrivate(let destination, let object, let name):
      set(destination, state, try privateGet(value(object, state), value(name, state)))
    case .setPrivate(let object, let name, let source):
      try privateSet(value(object, state), value(name, state), value(source, state))
    case .hasPrivate(let destination, let name, let object):
      set(destination, state, try privateIn(value(name, state), value(object, state)))
    default: preconditionFailure("Unhandled instruction \(instruction)")
    }
  }

  /// NewPrivateName ( description ).
  private mutating func newPrivateName(_ description: JSValue) -> JSObject {
    let name = heap.makeObject(prototype: nil)
    let values = [description, .number(PrivateElementKind.field.rawValue), .undefined, .undefined]
    heap.setInternalSlots(
      InternalSlots(kind: InternalSlotKind.privateName.rawValue, values: values), of: name)
    return name
  }

  /// Keeps a private method (kind 0), getter (1), or setter (2) in its
  /// Private Name, with `home` as its [[HomeObject]].
  private mutating func definePrivateMethod(
    _ home: JSValue, _ name: JSValue, _ function: JSValue, _ kind: UInt8
  ) {
    guard let nameObject = name.object else { return }
    setHomeObject(function, home: home)
    let elementKind: PrivateElementKind = kind == 0 ? .method : .accessor
    heap.withInternalSlots(of: nameObject) {
      $0.values[1] = .number(elementKind.rawValue)
      $0.values[kind == 2 ? 3 : 2] = function
    }
  }

  /// PrivateFieldAdd ( O, P, value ), or PrivateMethodOrAccessorAdd ( O,
  /// method ) for a method's or an accessor's name, as the proposal
  /// nonextensible-applies-to-private amends them.
  ///
  /// ECMA-262 section 7.3.28: <https://tc39.es/ecma262/#sec-privatefieldadd>
  mutating func addPrivateElement(_ object: JSValue, _ name: JSValue, _ value: JSValue)
    throws(JSThrow)
  {
    guard let target = object.object, let nameObject = name.object,
      let slots = heap.internalSlots(of: nameObject)
    else { return }
    if slots.ephemerons[object] != nil {
      throw makeError(
        .typeError, "Cannot initialize \(description(of: slots)) twice on the same object")
    }
    if !heap.isExtensible(target) {
      throw makeError(
        .typeError, "Cannot define \(description(of: slots)) on an object that is not extensible")
    }
    let entry = elementKind(of: slots) == .field ? value : .true
    heap.withInternalSlots(of: nameObject) { $0.ephemerons[object] = entry }
  }

  /// PrivateGet ( O, P ), after ToObject.
  ///
  /// ECMA-262 section 7.3.31: <https://tc39.es/ecma262/#sec-privateget>
  private mutating func privateGet(_ object: JSValue, _ name: JSValue) throws(JSThrow) -> JSValue {
    let slots = privateNameSlots(name)
    guard let entry = slots.ephemerons[object] else {
      throw makeError(
        .typeError,
        "Cannot read private member \(description(of: slots)) from an object whose class did "
          + "not declare it")
    }
    switch elementKind(of: slots) {
    case .field: return entry
    case .method: return slots.values[2]
    case .accessor:
      let getter = slots.values[2]
      if getter.isUndefined {
        throw makeError(.typeError, "'\(description(of: slots))' was defined without a getter")
      }
      return try callFunction(getter, this: object, arguments: [])
    }
  }

  /// PrivateSet ( O, P, value ), after ToObject.
  ///
  /// ECMA-262 section 7.3.32: <https://tc39.es/ecma262/#sec-privateset>
  private mutating func privateSet(_ object: JSValue, _ name: JSValue, _ value: JSValue)
    throws(JSThrow)
  {
    let slots = privateNameSlots(name)
    guard slots.ephemerons[object] != nil, let nameObject = name.object else {
      throw makeError(
        .typeError,
        "Cannot write private member \(description(of: slots)) to an object whose class did "
          + "not declare it")
    }
    switch elementKind(of: slots) {
    case .field: heap.withInternalSlots(of: nameObject) { $0.ephemerons[object] = value }
    case .method:
      throw makeError(.typeError, "Cannot assign to private method \(description(of: slots))")
    case .accessor:
      let setter = slots.values[3]
      if setter.isUndefined {
        throw makeError(.typeError, "'\(description(of: slots))' was defined without a setter")
      }
      _ = try callFunction(setter, this: object, arguments: [value])
    }
  }

  /// `#x in object`: RelationalExpression's evaluation for a
  /// PrivateIdentifier.
  ///
  /// ECMA-262 section 13.10.1: <https://tc39.es/ecma262/#sec-relational-operators-runtime-semantics-evaluation>
  private mutating func privateIn(_ name: JSValue, _ object: JSValue) throws(JSThrow) -> JSValue {
    guard object.isObject else {
      throw makeError(
        .typeError,
        "Cannot use 'in' to look for a private name in a value that is not an object")
    }
    return .boolean(privateNameSlots(name).ephemerons[object] != nil)
  }

  private func privateNameSlots(_ name: JSValue) -> InternalSlots {
    guard let nameObject = name.object, let slots = heap.internalSlots(of: nameObject) else {
      preconditionFailure("A private name that is not a Private Name")
    }
    return slots
  }

  private func elementKind(of slots: InternalSlots) -> PrivateElementKind {
    PrivateElementKind(rawValue: slots.values[1].number ?? 0) ?? .field
  }

  private func description(of slots: InternalSlots) -> String {
    guard let string = slots.values[0].string else { return "#" }
    return heap.repairedSwiftString(of: string)
  }
}
