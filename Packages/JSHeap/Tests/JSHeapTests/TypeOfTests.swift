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

  /// An object with [[IsHTMLDDA]] is "undefined" (B.3.6.3), and stays an
  /// object everywhere else.
  @Test func htmlDDAObject() {
    var heap = JSHeap()
    let object = heap.makeObject(prototype: nil)
    let other = heap.makeObject(prototype: nil)
    #expect(heap.isHTMLDDA(.object(object)) == false)
    heap.markHTMLDDA(object)
    #expect(heap.isHTMLDDA(.object(object)) == true)
    #expect(heap.isHTMLDDA(.object(other)) == false)
    #expect(heap.isHTMLDDA(.undefined) == false)
    #expect(heap.typeOf(.object(object)) == .undefined)
    #expect(heap.typeOf(.object(other)) == .object)
  }
}
