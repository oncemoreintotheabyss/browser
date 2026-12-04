import JSHeap

/// Property keys the engine itself uses, made once. Each atom is a
/// persistent root, since atoms die with their last reference.
struct CommonKeys {
  let callee: PropertyKey
  let constructor: PropertyKey
  let done: PropertyKey
  let length: PropertyKey
  let message: PropertyKey
  let name: PropertyKey
  let next: PropertyKey
  let prototype: PropertyKey
  let toString: PropertyKey
  let value: PropertyKey
  let valueOf: PropertyKey
  let iteratedObject: PropertyKey
  let iteratorIndex: PropertyKey
  /// A class constructor's [[Fields]].
  let classFields: PropertyKey
  /// A generator's [[GeneratorState]], its saved registers, the code and
  /// position it resumes at, and where a resumption's value goes.
  let generatorState: PropertyKey
  let generatorRegisters: PropertyKey
  let generatorCode: PropertyKey
  let generatorPosition: PropertyKey
  let generatorResume: PropertyKey
  let returnKey: PropertyKey

  init(_ heap: inout JSHeap) {
    func key(_ text: String) -> PropertyKey {
      let key = heap.propertyKey(text)
      _ = heap.makePersistentRoot(heap.value(of: key))
      return key
    }
    callee = key("callee")
    constructor = key("constructor")
    done = key("done")
    length = key("length")
    message = key("message")
    name = key("name")
    next = key("next")
    prototype = key("prototype")
    toString = key("toString")
    value = key("value")
    valueOf = key("valueOf")
    returnKey = key("return")
    // Internal slots of array iterators, as keys no script can name.
    let iterated = heap.makeSymbol(description: heap.makeString("[[IteratedObject]]"))
    _ = heap.makePersistentRoot(.symbol(iterated))
    iteratedObject = .symbol(iterated)
    let index = heap.makeSymbol(description: heap.makeString("[[ArrayIteratorNextIndex]]"))
    _ = heap.makePersistentRoot(.symbol(index))
    iteratorIndex = .symbol(index)
    let fields = heap.makeSymbol(description: heap.makeString("[[Fields]]"))
    _ = heap.makePersistentRoot(.symbol(fields))
    classFields = .symbol(fields)
    func hidden(_ name: String) -> PropertyKey {
      let symbol = heap.makeSymbol(description: heap.makeString(name))
      _ = heap.makePersistentRoot(.symbol(symbol))
      return .symbol(symbol)
    }
    generatorState = hidden("[[GeneratorState]]")
    generatorRegisters = hidden("[[GeneratorRegisters]]")
    generatorCode = hidden("[[GeneratorCode]]")
    generatorPosition = hidden("[[GeneratorPosition]]")
    generatorResume = hidden("[[GeneratorResume]]")
  }
}

/// The well-known symbols (ECMA-262 table 1), shared by every realm.
struct WellKnownSymbols {
  let hasInstance: JSSymbol
  let iterator: JSSymbol
  let toPrimitive: JSSymbol
  let toStringTag: JSSymbol

  init(_ heap: inout JSHeap) {
    func symbol(_ description: String) -> JSSymbol {
      let symbol = heap.makeSymbol(description: heap.makeString(description))
      _ = heap.makePersistentRoot(.symbol(symbol))
      return symbol
    }
    hasInstance = symbol("Symbol.hasInstance")
    iterator = symbol("Symbol.iterator")
    toPrimitive = symbol("Symbol.toPrimitive")
    toStringTag = symbol("Symbol.toStringTag")
  }
}
