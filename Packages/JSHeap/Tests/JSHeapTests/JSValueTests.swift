import Testing

@testable import JSHeap

@Suite struct JSValueTests {
  @Test func valuesAreEightBytes() {
    #expect(MemoryLayout<JSValue>.size == 8)
    #expect(MemoryLayout<JSValue>.stride == 8)
  }

  @Test func undefinedAndNull() {
    #expect(JSValue.undefined.isUndefined)
    #expect(!JSValue.undefined.isNull)
    #expect(JSValue.null.isNull)
    #expect(!JSValue.null.isUndefined)
    #expect(JSValue.undefined.isNullish)
    #expect(JSValue.null.isNullish)
    #expect(!JSValue.number(0).isNullish)
  }

  @Test func booleans() {
    #expect(JSValue.true.boolean == true)
    #expect(JSValue.false.boolean == false)
    #expect(JSValue.boolean(true) == .true)
    #expect(JSValue.undefined.boolean == nil)
    #expect(!JSValue.true.isNumber)
  }

  @Test(arguments: [
    0.0, -0.0, 1.0, -1.5, .infinity, -.infinity, .greatestFiniteMagnitude,
    .leastNonzeroMagnitude, -.leastNonzeroMagnitude, 9_007_199_254_740_992,
  ])
  func numbersRoundTripTheirBits(_ number: Double) {
    let value = JSValue.number(number)
    #expect(value.isNumber)
    #expect(value.number?.bitPattern == number.bitPattern)
    #expect(!value.isObject && !value.isString && !value.isUndefined)
  }

  @Test(arguments: [
    Double.nan, -Double.nan, Double.signalingNaN, Double(bitPattern: 0xFFF8_0000_0000_0001),
    Double(bitPattern: 0xFFFF_FFFF_FFFF_FFFF), Double(bitPattern: 0x7FF0_0000_0000_0001),
  ])
  func everyNaNBecomesTheCanonicalNaN(_ number: Double) {
    let value = JSValue.number(number)
    #expect(value.isNumber)
    #expect(value.number?.isNaN == true)
    #expect(value == JSValue.number(.nan))
  }

  @Test func cellsKeepTheirKindAndIndex() {
    let object = JSValue.object(JSObject(index: 7))
    let string = JSValue.string(JSString(index: 7))
    let symbol = JSValue.symbol(JSSymbol(index: UInt32.max))
    #expect(object.object == JSObject(index: 7))
    #expect(object.string == nil && object.symbol == nil && !object.isNumber)
    #expect(string.string == JSString(index: 7))
    #expect(string.object == nil)
    #expect(symbol.symbol == JSSymbol(index: UInt32.max))
    #expect(object != string)
  }

  @Test func emptyIsNoLanguageValue() {
    let empty = JSValue.empty
    #expect(empty.isEmpty)
    #expect(!empty.isUndefined && !empty.isNumber && !empty.isObject)
    #expect(!JSValue.undefined.isEmpty)
  }
}
