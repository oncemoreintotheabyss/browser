import Testing

@testable import JSHeap

/// The `typeof` operator (13.5.3.1).
@Suite struct TypeOfTests {
  @Test func everyKindOfValue() throws {
    var heap = JSHeap()
    let string = JSValue.string(heap.makeString("s"))
    let symbol = JSValue.symbol(heap.makeSymbol(description: nil))
    let object = JSValue.object(heap.makeObject(prototype: nil))
    let array = JSValue.object(try heap.makeArray(prototype: nil))
    #expect(heap.typeOf(.undefined) == .undefined)
    #expect(heap.typeOf(.null) == .object)
    #expect(heap.typeOf(.true) == .boolean)
    #expect(heap.typeOf(.number(.nan)) == .number)
    #expect(heap.typeOf(string) == .string)
    #expect(heap.typeOf(symbol) == .symbol)
    #expect(heap.typeOf(object) == .object)
    #expect(heap.typeOf(array) == .object)
    #expect(TypeOfResult.function.rawValue == "function")
  }
}
