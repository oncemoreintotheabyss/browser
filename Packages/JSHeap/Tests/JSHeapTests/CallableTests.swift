import Testing

@testable import JSHeap

/// Function objects: ECMAScript functions (10.2), bound functions (10.4.1),
/// built-in functions (10.3), IsCallable (7.2.3), IsConstructor (7.2.4).
@Suite struct CallableTests {
  @Test func functionsAreCallableAndTypeOfFunction() {
    var heap = JSHeap()
    let function = heap.makeFunction(FunctionSlots(code: 7, realm: 0, flags: []), prototype: nil)
    let host = heap.makeHostFunction(
      HostFunctionSlots(function: 3, realm: 0, isConstructor: true), prototype: nil)
    let plain = heap.makeObject(prototype: nil)
    let functionIsCallable = heap.isCallable(.object(function))
    let plainIsCallable = heap.isCallable(.object(plain))
    #expect(functionIsCallable)
    #expect(!plainIsCallable)
    #expect(heap.typeOf(.object(function)) == .function)
    #expect(heap.typeOf(.object(host)) == .function)
    #expect(heap.typeOf(.object(plain)) == .object)
    #expect(heap.callableSlots(of: .object(plain)) == nil)
    #expect(heap.callableSlots(of: .number(1)) == nil)
    guard case .function(let slots) = heap.callableSlots(of: .object(function)) else {
      Issue.record("Expected an ECMAScript function")
      return
    }
    #expect(slots.code == 7)
  }

  @Test func aFunctionCanBeMadeWithItsLengthAndName() throws {
    var heap = JSHeap()
    let lengthKey = heap.propertyKey("length")
    let nameKey = heap.propertyKey("name")
    let name = heap.rootedString("adder")
    var made: [JSObject] = []
    for _ in 0..<2 {
      let function = heap.makeFunction(
        FunctionSlots(code: 0, realm: 0, flags: []), prototype: nil,
        length: 2, name: name, keys: FunctionPropertyKeys(length: lengthKey, name: nameKey))
      _ = heap.root(.object(function))
      made.append(function)
    }
    #expect(heap.keyNames(made[0]) == ["length", "name"])
    #expect(heap.shapeID(of: made[0]) == heap.shapeID(of: made[1]))
    let length = heap.getOwnProperty(made[1], lengthKey)
    #expect(length == .data(.number(2), writable: false, enumerable: false, configurable: true))
    let found = heap.getOwnProperty(made[1], nameKey)
    #expect(found == .data(name, writable: false, enumerable: false, configurable: true))
    let plain = heap.makeFunction(FunctionSlots(code: 0, realm: 0, flags: []), prototype: nil)
    try heap.defineOwnProperty(
      plain, lengthKey, .data(.number(2), writable: false, enumerable: false, configurable: true))
    try heap.defineOwnProperty(
      plain, nameKey, .data(name, writable: false, enumerable: false, configurable: true))
    #expect(heap.shapeID(of: plain) == heap.shapeID(of: made[0]))
  }

  @Test func constructorsFollowBoundTargets() {
    var heap = JSHeap()
    let plain = heap.makeFunction(FunctionSlots(code: 0, realm: 0, flags: []), prototype: nil)
    let constructor = heap.makeFunction(
      FunctionSlots(code: 0, realm: 0, flags: [.constructor]), prototype: nil)
    let boundPlain = heap.makeBoundFunction(
      BoundFunctionSlots(target: plain, boundThis: .undefined, boundArguments: []), prototype: nil)
    let boundConstructor = heap.makeBoundFunction(
      BoundFunctionSlots(target: constructor, boundThis: .null, boundArguments: [.number(1)]),
      prototype: nil)
    let results = [plain, constructor, boundPlain, boundConstructor].map {
      heap.isConstructor(.object($0))
    }
    #expect(results == [false, true, false, true])
    #expect(heap.typeOf(.object(boundPlain)) == .function)
  }

  @Test(arguments: policies)
  func slotsKeepTheirValuesAlive(_ policy: CollectionPolicy) {
    var heap = JSHeap(policy: policy)
    let environment = heap.makeEnvironment(parent: nil, slotCount: 1)
    let home = heap.makeObject(prototype: nil)
    let function = heap.makeFunction(
      FunctionSlots(
        code: 0, realm: 0, environment: .object(environment), homeObject: .object(home),
        flags: []),
      prototype: nil)
    let argument = heap.makeString("argument")
    let bound = heap.makeBoundFunction(
      BoundFunctionSlots(target: function, boundThis: .null, boundArguments: [.string(argument)]),
      prototype: nil)
    _ = heap.root(.object(bound))
    heap.collectGarbageIfDue()
    heap.collectGarbage()
    #expect(heap.statistics.objects == 4)
    #expect(heap.statistics.strings == 1)
    guard case .bound(let slots) = heap.callableSlots(of: .object(bound)) else {
      Issue.record("Expected a bound function")
      return
    }
    #expect(slots.target == function)
    #expect(heap.repairedSwiftString(of: argument) == "argument")
  }

  @Test func unreachableFunctionsAreCollected() {
    var heap = JSHeap()
    _ = heap.makeFunction(FunctionSlots(code: 0, realm: 0, flags: []), prototype: nil)
    _ = heap.makeHostFunction(
      HostFunctionSlots(function: 0, realm: 0, isConstructor: false), prototype: nil)
    heap.collectGarbage()
    #expect(heap.statistics.objects == 0)
    let reused = heap.makeObject(prototype: nil)
    #expect(heap.callableSlots(of: .object(reused)) == nil)
  }

  @Test func setFunctionSlotsReplacesThem() {
    var heap = JSHeap()
    let function = heap.makeFunction(FunctionSlots(code: 1, realm: 0, flags: []), prototype: nil)
    let home = heap.makeObject(prototype: nil)
    var slots = FunctionSlots(code: 1, realm: 0, homeObject: .object(home), flags: [.strict])
    heap.setFunctionSlots(slots, of: function)
    #expect(heap.callableSlots(of: .object(function)) == .function(slots))
    slots.flags = []
    #expect(heap.callableSlots(of: .object(function)) != .function(slots))
  }

  @Test func functionsHaveOrdinaryProperties() throws {
    var heap = JSHeap()
    let function = heap.makeFunction(FunctionSlots(code: 0, realm: 0, flags: []), prototype: nil)
    let key = heap.propertyKey("name")
    #expect(try heap.set(function, key, .number(1)) == .completed(true))
    #expect(heap.value(function, key) == .number(1))
  }
}
