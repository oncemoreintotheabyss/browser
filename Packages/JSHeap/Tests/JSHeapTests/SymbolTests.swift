import Testing

@testable import JSHeap

@Suite struct SymbolTests {
  @Test func everySymbolIsUnique() {
    var heap = JSHeap()
    let description = heap.makeString("tag")
    let first = heap.makeSymbol(description: description)
    let second = heap.makeSymbol(description: description)
    #expect(first != second)
  }

  @Test func aSymbolKeepsItsDescription() {
    var heap = JSHeap()
    let description = heap.makeString("tag")
    let symbol = heap.makeSymbol(description: description)
    #expect(heap.description(of: symbol) == description)
  }

  @Test func aSymbolMayHaveNoDescription() {
    var heap = JSHeap()
    let symbol = heap.makeSymbol(description: nil)
    #expect(heap.description(of: symbol) == nil)
  }
}
