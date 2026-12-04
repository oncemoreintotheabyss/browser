import Testing

@testable import JSHeap

/// SameValue (7.2.9), SameValueZero (7.2.10), SameValueNonNumber (7.2.11),
/// and IsStrictlyEqual (7.2.14), checked against the steps of ECMA-262.
@Suite struct EqualityTests {
  struct Answers: Equatable {
    var sameValue: Bool
    var sameValueZero: Bool
    var strictlyEqual: Bool
  }

  func answers(_ left: JSValue, _ right: JSValue, in heap: borrowing JSHeap) -> Answers {
    Answers(
      sameValue: heap.sameValue(left, right),
      sameValueZero: heap.sameValueZero(left, right),
      strictlyEqual: heap.isStrictlyEqual(left, right)
    )
  }

  @Test func numbersDifferOnZeroAndNaN() {
    let heap = JSHeap()
    let zeros = answers(.number(0), .number(-0.0), in: heap)
    #expect(zeros == Answers(sameValue: false, sameValueZero: true, strictlyEqual: true))
    let nans = answers(.number(.nan), .number(-.nan), in: heap)
    #expect(nans == Answers(sameValue: true, sameValueZero: true, strictlyEqual: false))
    let ones = answers(.number(1), .number(1), in: heap)
    #expect(ones == Answers(sameValue: true, sameValueZero: true, strictlyEqual: true))
    let different = answers(.number(1), .number(2), in: heap)
    #expect(different == Answers(sameValue: false, sameValueZero: false, strictlyEqual: false))
  }

  @Test func differentTypesAreNeverEqual() {
    var heap = JSHeap()
    let string = JSValue.string(heap.makeString("1"))
    let pairs: [(JSValue, JSValue)] = [
      (.undefined, .null), (.number(1), string), (.true, .number(1)), (.false, .undefined),
    ]
    for (left, right) in pairs {
      #expect(
        answers(left, right, in: heap)
          == Answers(sameValue: false, sameValueZero: false, strictlyEqual: false))
    }
  }

  @Test func undefinedAndNullEqualThemselves() {
    let heap = JSHeap()
    let all = Answers(sameValue: true, sameValueZero: true, strictlyEqual: true)
    #expect(answers(.undefined, .undefined, in: heap) == all)
    #expect(answers(.null, .null, in: heap) == all)
  }

  @Test func stringsCompareCodeUnits() {
    var heap = JSHeap()
    let first = JSValue.string(heap.makeString("abc"))
    let second = JSValue.string(heap.makeString("abc"))
    let other = JSValue.string(heap.makeString("abd"))
    let lone = JSValue.string(heap.makeString([0xD800] as [UInt16]))
    let loneAgain = JSValue.string(heap.makeString([0xD800] as [UInt16]))
    let all = Answers(sameValue: true, sameValueZero: true, strictlyEqual: true)
    let none = Answers(sameValue: false, sameValueZero: false, strictlyEqual: false)
    #expect(answers(first, second, in: heap) == all)
    #expect(answers(first, other, in: heap) == none)
    #expect(answers(lone, loneAgain, in: heap) == all)
  }

  @Test func booleansCompareByValue() {
    let heap = JSHeap()
    #expect(answers(.true, .boolean(true), in: heap).strictlyEqual)
    #expect(!answers(.true, .false, in: heap).sameValue)
  }

  @Test func symbolsAndObjectsCompareByIdentity() {
    var heap = JSHeap()
    let description = heap.makeString("s")
    let first = JSValue.symbol(heap.makeSymbol(description: description))
    let second = JSValue.symbol(heap.makeSymbol(description: description))
    #expect(answers(first, first, in: heap).sameValue)
    #expect(!answers(first, second, in: heap).sameValue)
  }
}
