import Testing

@testable import JSHeap

@Suite struct StringTests {
  @Test func stringsKeepTheirCodeUnits() {
    var heap = JSHeap()
    let string = heap.makeString("héllo, 世界 🎉")
    #expect(Array(heap.codeUnits(of: string)) == Array("héllo, 世界 🎉".utf16))
    #expect(heap.length(of: string) == "héllo, 世界 🎉".utf16.count)
  }

  @Test func loneSurrogatesAreKept() {
    var heap = JSHeap()
    let units: [UInt16] = [0x61, 0xD800, 0x62, 0xDC00]
    let string = heap.makeString(units)
    #expect(Array(heap.codeUnits(of: string)) == units)
  }

  @Test func convertingToSwiftRepairsLoneSurrogates() {
    var heap = JSHeap()
    let string = heap.makeString([0x61, 0xD800, 0x62] as [UInt16])
    #expect(heap.repairedSwiftString(of: string) == "a\u{FFFD}b")
    let paired = heap.makeString("🎉")
    #expect(heap.repairedSwiftString(of: paired) == "🎉")
  }

  @Test func everyMakeStringIsANewCell() {
    var heap = JSHeap()
    let first = heap.makeString("x")
    let second = heap.makeString("x")
    let other = heap.makeString("y")
    let sameUnits = heap.stringsEqual(first, second)
    let differentUnits = heap.stringsEqual(first, other)
    #expect(first != second)
    #expect(sameUnits)
    #expect(!differentUnits)
  }

  @Test func atomsAreInterned() {
    var heap = JSHeap()
    let first = heap.atom("length")
    let second = heap.atom("length")
    #expect(first == second)
    #expect(heap.atom("size") != first)
    let isAtom = heap.isAtom(first)
    #expect(isAtom)
  }

  @Test func atomizingAStringFindsTheExistingAtom() {
    var heap = JSHeap()
    let atom = heap.atom("name")
    let string = heap.makeString("name")
    let isAtom = heap.isAtom(string)
    #expect(!isAtom)
    #expect(heap.atomize(string) == atom)
    #expect(heap.atomize(atom) == atom)
  }

  @Test func atomizingANewStringMakesItTheAtom() {
    var heap = JSHeap()
    let string = heap.makeString("fresh")
    let atom = heap.atomize(string)
    #expect(atom == string)
    #expect(heap.atom("fresh") == string)
  }

  @Test func theEmptyStringIsAString() {
    var heap = JSHeap()
    let empty = heap.makeString("")
    #expect(heap.length(of: empty) == 0)
    let emptyAtom = heap.atom("")
    let equal = heap.stringsEqual(empty, emptyAtom)
    #expect(equal)
  }
}
