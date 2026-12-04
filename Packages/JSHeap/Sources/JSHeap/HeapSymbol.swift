/// A symbol cell: its [[Description]], a String or undefined.
///
/// ECMA-262 section 6.1.5: <https://tc39.es/ecma262/#sec-ecmascript-language-types-symbol-type>
struct SymbolRow {
  var description: JSString?

  static let dead = Self(description: nil)
}

extension JSHeap {
  /// A new symbol, distinct from every other.
  public mutating func makeSymbol(description: JSString?) -> JSSymbol {
    noteAllocation()
    return JSSymbol(index: symbols.allocate(SymbolRow(description: description)))
  }

  /// The symbol's [[Description]], or nil when it is undefined.
  public func description(of symbol: JSSymbol) -> JSString? {
    symbols[symbol.index].description
  }
}
