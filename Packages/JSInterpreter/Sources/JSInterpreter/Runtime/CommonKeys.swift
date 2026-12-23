import JSHeap

/// Property keys the engine itself uses, made once. Each atom is a
/// persistent root, since atoms die with their last reference.
struct CommonKeys {
  let callee: PropertyKey
  let caller: PropertyKey
  let constructor: PropertyKey
  let done: PropertyKey
  let length: PropertyKey
  let message: PropertyKey
  let name: PropertyKey
  let next: PropertyKey
  let prototype: PropertyKey
  let then: PropertyKey
  let toString: PropertyKey
  let value: PropertyKey
  let valueOf: PropertyKey
  let returnKey: PropertyKey

  init(_ heap: inout JSHeap) {
    func key(_ text: String) -> PropertyKey {
      let key = heap.propertyKey(text)
      _ = heap.makePersistentRoot(heap.value(of: key))
      return key
    }
    callee = key("callee")
    caller = key("caller")
    constructor = key("constructor")
    done = key("done")
    length = key("length")
    message = key("message")
    name = key("name")
    next = key("next")
    prototype = key("prototype")
    then = key("then")
    toString = key("toString")
    value = key("value")
    valueOf = key("valueOf")
    returnKey = key("return")
  }
}

/// The well-known symbols (ECMA-262 table 1), shared by every realm.
///
/// ECMA-262 section 6.1.5.1: <https://tc39.es/ecma262/#sec-well-known-symbols>
struct WellKnownSymbols {
  let asyncDispose: JSSymbol
  let asyncIterator: JSSymbol
  let dispose: JSSymbol
  let hasInstance: JSSymbol
  let isConcatSpreadable: JSSymbol
  let iterator: JSSymbol
  let match: JSSymbol
  let matchAll: JSSymbol
  let replace: JSSymbol
  let search: JSSymbol
  let species: JSSymbol
  let split: JSSymbol
  let toPrimitive: JSSymbol
  let toStringTag: JSSymbol
  let unscopables: JSSymbol

  init(_ heap: inout JSHeap) {
    func symbol(_ description: String) -> JSSymbol {
      let symbol = heap.makeSymbol(description: heap.makeString(description))
      _ = heap.makePersistentRoot(.symbol(symbol))
      return symbol
    }
    asyncDispose = symbol("Symbol.asyncDispose")
    asyncIterator = symbol("Symbol.asyncIterator")
    dispose = symbol("Symbol.dispose")
    hasInstance = symbol("Symbol.hasInstance")
    isConcatSpreadable = symbol("Symbol.isConcatSpreadable")
    iterator = symbol("Symbol.iterator")
    match = symbol("Symbol.match")
    matchAll = symbol("Symbol.matchAll")
    replace = symbol("Symbol.replace")
    search = symbol("Symbol.search")
    species = symbol("Symbol.species")
    split = symbol("Symbol.split")
    toPrimitive = symbol("Symbol.toPrimitive")
    toStringTag = symbol("Symbol.toStringTag")
    unscopables = symbol("Symbol.unscopables")
  }

  /// Every well-known symbol with the name of its `Symbol` property.
  var all: [(String, JSSymbol)] {
    [
      ("asyncDispose", asyncDispose), ("asyncIterator", asyncIterator), ("dispose", dispose),
      ("hasInstance", hasInstance),
      ("isConcatSpreadable", isConcatSpreadable), ("iterator", iterator), ("match", match),
      ("matchAll", matchAll), ("replace", replace), ("search", search), ("species", species),
      ("split", split), ("toPrimitive", toPrimitive), ("toStringTag", toStringTag),
      ("unscopables", unscopables),
    ]
  }
}
