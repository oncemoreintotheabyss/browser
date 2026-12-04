import Testing

@testable import JSHeap

/// Array indices are the canonical numeric strings of integers from 0 to
/// 2^32 − 2 (ECMA-262 6.1.7).
@Suite struct PropertyKeyTests {
  @Test(arguments: [("0", 0), ("7", 7), ("10", 10), ("4294967294", 4_294_967_294)])
  func arrayIndicesBecomeIndexKeys(_ string: String, _ index: UInt32) {
    var heap = JSHeap()
    #expect(heap.propertyKey(string).arrayIndex == index)
    let cell = heap.makeString(string)
    #expect(heap.propertyKey(cell).arrayIndex == index)
  }

  @Test(arguments: [
    "4294967295", "4294967296", "01", "-0", "-1", "", "1.0", "1e3", " 1", "+1", "0x1",
  ])
  func otherStringsAreNamedKeys(_ string: String) {
    var heap = JSHeap()
    let key = heap.propertyKey(string)
    #expect(key.arrayIndex == nil)
    #expect(key.atom.map { heap.repairedSwiftString(of: $0) } == string)
  }

  @Test func equalStringsMakeEqualKeys() {
    var heap = JSHeap()
    let first = heap.makeString("name")
    let second = heap.makeString("name")
    #expect(heap.propertyKey(first) == heap.propertyKey(second))
    #expect(heap.propertyKey("name") == heap.propertyKey(first))
  }

  @Test func symbolKeysAreTheirSymbols() {
    var heap = JSHeap()
    let symbol = heap.makeSymbol(description: nil)
    #expect(PropertyKey.symbol(symbol).symbol == symbol)
    #expect(PropertyKey.symbol(symbol) != heap.propertyKey("symbol"))
  }

  @Test func aKeyBecomesAValue() {
    var heap = JSHeap()
    let indexValue = heap.value(of: .index(42))
    #expect(indexValue.string.map { heap.repairedSwiftString(of: $0) } == "42")
    let named = heap.propertyKey("x")
    #expect(heap.value(of: named) == .string(heap.atom("x")))
  }
}
