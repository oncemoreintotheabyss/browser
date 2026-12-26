import JSBytecode
import JSHeap

/// Making function objects, and the call instructions with spread
/// arguments or `new`.
extension JSRuntime {
  /// InstantiateOrdinaryFunctionExpression and its relatives:
  /// OrdinaryFunctionCreate, SetFunctionName, and MakeConstructor.
  ///
  /// ECMA-262 section 10.2.3: <https://tc39.es/ecma262/#sec-ordinaryfunctioncreate>
  mutating func makeClosure(
    _ function: FunctionIndex, environment: JSValue, _ state: ExecutionState
  )
    -> JSValue
  {
    let codeID = codes[state.codeID].functions[Int(function.index)]
    var slots = functionSlots(codeID, environment: environment)
    if codes[codeID].kind == .arrow {
      slots.flags.insert(.lexicalThis)
      slots.lexicalThis = lexicalThis(forCode: codeID, state)
      slots.lexicalNewTarget = frames[frames.count - 1].newTarget
      // `super` in an arrow function means its enclosing method's.
      if case .function(let enclosing) = heap.callableSlots(of: value(.callee, state)) {
        slots.homeObject = enclosing.homeObject
      }
    }
    return .object(makeFunctionObject(codeID, slots))
  }

  /// The slots of a function made from loaded code, closing over
  /// `environment`.
  func functionSlots(_ codeID: Int, environment: JSValue) -> FunctionSlots {
    let code = codes[codeID]
    var flags: FunctionFlags = []
    if code.isStrict { flags.insert(.strict) }
    if code.isConstructor { flags.insert(.constructor) }
    return FunctionSlots(
      code: UInt32(codeID), realm: code.realm, environment: environment, flags: flags)
  }

  /// OrdinaryFunctionCreate with the slots, then its `length`, `name`, and
  /// `prototype`.
  mutating func makeFunctionObject(_ codeID: Int, _ slots: FunctionSlots) -> JSObject {
    let code = codes[codeID]
    let flags = slots.flags
    let realm = realms[Int(code.realm)]
    let object = heap.makeFunction(
      slots, prototype: functionPrototype(of: code, in: realm), length: Double(code.block.length),
      name: code.name, keys: FunctionPropertyKeys(length: keys.length, name: keys.name))
    if code.kind == .normal, !code.isStrict, !code.isAsync {
      // The implementation extension ECMA-262 section 17.1 allows: a sloppy
      // function's own `caller`, null so it never exposes a strict caller.
      _ = try? heap.defineOwnProperty(
        object, keys.caller, .data(.null, writable: false, enumerable: false, configurable: false))
    }
    if code.kind == .generator {
      // A generator function's `prototype` is its generators' prototype,
      // with no `constructor` (27.3.4.3 and 27.4.4.3).
      let generatorPrototype =
        code.isAsync ? realm[.asyncGeneratorPrototype] : realm.generatorPrototype
      let prototype = heap.makeObject(prototype: generatorPrototype)
      _ = try? heap.defineOwnProperty(
        object, keys.prototype,
        .data(.object(prototype), writable: true, enumerable: false, configurable: false))
    } else if flags.contains(.constructor) {
      let prototype = heap.makeObject(prototype: realms[Int(code.realm)].objectPrototype)
      _ = try? heap.defineOwnProperty(
        prototype, keys.constructor,
        .data(.object(object), writable: true, enumerable: false, configurable: true))
      _ = try? heap.defineOwnProperty(
        object, keys.prototype,
        .data(.object(prototype), writable: true, enumerable: false, configurable: false))
    }
    return object
  }

  /// The [[Prototype]] of a function made from the code: %Function.prototype%
  /// or the prototype of its kind of generator or async function.
  private func functionPrototype(of code: LoadedCode, in realm: Realm) -> JSObject {
    switch (code.kind == .generator, code.isAsync) {
    case (true, true): realm[.asyncGeneratorFunctionPrototype]
    case (true, false): realm[.generatorFunctionPrototype]
    case (false, true): realm[.asyncFunctionPrototype]
    case (false, false): realm.functionPrototype
    }
  }

  /// The `length` and `name` every function has: read-only, not
  /// enumerable, configurable.
  mutating func defineFunctionProperties(_ function: JSObject, length: Int, name: JSValue) {
    _ = try? heap.defineOwnProperty(
      function, keys.length,
      .data(.number(Double(length)), writable: false, enumerable: false, configurable: true))
    _ = try? heap.defineOwnProperty(
      function, keys.name, .data(name, writable: false, enumerable: false, configurable: true))
  }

  /// SetFunctionName with a key known only at run time, prefixed with `get`
  /// or `set` for an accessor.
  ///
  /// ECMA-262 section 10.2.9: <https://tc39.es/ecma262/#sec-setfunctionname>
  mutating func setFunctionName(_ function: JSValue, key: JSValue) throws(JSThrow) {
    guard let object = function.object, case .function(let slots) = heap.callableSlots(of: function)
    else { return }
    var units: [UInt16] = []
    if let symbol = key.symbol {
      if let description = heap.description(of: symbol) {
        units = Array("[".utf16) + heap.codeUnits(of: description) + Array("]".utf16)
      }
    } else {
      units = Array(heap.codeUnits(of: try toString(key)))
    }
    switch codes[Int(slots.code)].block.kind {
    case .getter: units = Array("get ".utf16) + units
    case .setter: units = Array("set ".utf16) + units
    default: break
    }
    let name = JSValue.string(heap.makeString(units))
    _ = try? heap.defineOwnProperty(
      object, keys.name, .data(name, writable: false, enumerable: false, configurable: true))
  }

  /// MakeMethod: sets [[HomeObject]].
  mutating func setHomeObject(_ function: JSValue, home: JSValue) {
    guard let object = function.object, case .function(var slots) = heap.callableSlots(of: function)
    else { return }
    slots.homeObject = home
    heap.setFunctionSlots(slots, of: object)
  }

  mutating func callWithSpread(
    _ destination: Register, _ first: Register, _ state: inout ExecutionState
  )
    throws(JSThrow)
  {
    let base = state.base + Int(first.index)
    let arguments = try arrayElements(heap[register: base + 2])
    let result = try callFunction(
      heap[register: base], this: heap[register: base + 1], arguments: arguments)
    set(destination, state, result)
  }

  /// `new`: EvaluateNew (13.3.5.1.1).
  mutating func construct(
    _ destination: Register,
    _ first: Register,
    _ count: Int,
    _ state: inout ExecutionState
  ) throws(JSThrow) {
    let base = state.base + Int(first.index)
    let constructor = heap[register: base]
    guard heap.isConstructor(constructor) else {
      throw makeError(.typeError, "\(describeForError(constructor)) is not a constructor")
    }
    guard case .function(let function) = heap.callableSlots(of: constructor) else {
      // Saved for the stack trace of an error the constructor makes.
      frames[frames.count - 1].next = state.next
      let arguments = (0..<count).map { heap[register: base + 2 + $0] }
      set(destination, state, try constructFunction(constructor, arguments: arguments))
      return
    }
    heap[register: base + 1] =
      function.flags.contains(.derived)
      ? .empty : .object(try ordinaryCreateFromConstructor(constructor))
    try safepoint()
    frames[frames.count - 1].next = state.next
    try pushFrame(
      function, base: base, argumentCount: count,
      returnRegister: state.base + Int(destination.index),
      newTarget: constructor)
    state = loadState()
  }

  mutating func constructWithSpread(
    _ destination: Register,
    _ first: Register,
    _ state: inout ExecutionState
  ) throws(JSThrow) {
    let base = state.base + Int(first.index)
    let arguments = try arrayElements(heap[register: base + 2])
    set(destination, state, try constructFunction(heap[register: base], arguments: arguments))
  }

  /// The elements of an array the compiler built, from 0 to its length.
  func arrayElements(_ array: JSValue) throws(JSThrow) -> [JSValue] {
    guard let object = array.object else { return [] }
    let length = heap.length(ofArray: object)
    return (0..<length).map { index in
      if case .value(let element) = heap.get(object, .index(index)) { return element }
      return .undefined
    }
  }
}
