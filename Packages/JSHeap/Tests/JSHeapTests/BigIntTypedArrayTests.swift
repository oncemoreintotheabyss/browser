import JSNumerics
import Testing

@testable import JSHeap

/// BigInt64Array and BigUint64Array elements (ECMA-262 sections 10.4.5 and
/// 25.1.3.15 to 25.1.3.17).
@Suite struct BigIntTypedArrayTests {
  func makeTypedArray(_ heap: inout JSHeap, _ type: TypedArrayElementType) -> (JSObject, JSObject) {
    TypedArrayTests().makeTypedArray(&heap, type, length: 2)
  }

  @Test func bigIntTypesHoldBigInts() {
    #expect(TypedArrayElementType.bigInt64.isBigInt)
    #expect(TypedArrayElementType.bigUint64.isBigInt)
    #expect(!TypedArrayElementType.float64.isBigInt)
    #expect(TypedArrayElementType.bigInt64.size == 8)
  }

  @Test func aBigInt64ElementWrapsModulo2To64() throws {
    var heap = JSHeap()
    let (typedArray, buffer) = makeTypedArray(&heap, .bigInt64)
    let twoTo64 = try #require(BigInteger(1).shiftedLeft(by: BigInteger(64)))
    let value = twoTo64 - BigInteger(2)
    try heap.set(typedArray, .index(0), .bigInt(heap.makeBigInt(value)))
    let bytes = heap.arrayBufferData(of: buffer)?.bytes ?? []
    #expect(Array(bytes[0..<8]) == [0xFE, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF])
    let element = heap.value(typedArray, .index(0))?.bigInt.map { heap.value(of: $0) }
    #expect(element == BigInteger(-2))
  }

  @Test func aBigUint64ElementIsUnsigned() throws {
    var heap = JSHeap()
    let (typedArray, _) = makeTypedArray(&heap, .bigUint64)
    try heap.set(typedArray, .index(1), .bigInt(heap.makeBigInt(BigInteger(-1))))
    let element = heap.value(typedArray, .index(1))?.bigInt
    #expect(element.map { bigIntToString(heap.value(of: $0)) } == "18446744073709551615")
  }

  @Test func aValueThatIsNotABigIntNeedsConverting() {
    var heap = JSHeap()
    let (typedArray, _) = makeTypedArray(&heap, .bigInt64)
    #expect(throws: ObjectOperationError.needsNumber) {
      try heap.set(typedArray, .index(0), .number(1))
    }
  }

  @Test func aBigIntInANumberTypedArrayIsATypeError() {
    var heap = JSHeap()
    let (typedArray, _) = makeTypedArray(&heap, .float64)
    let value = JSValue.bigInt(heap.makeBigInt(BigInteger(1)))
    #expect(throws: ObjectOperationError.bigIntToNumber) {
      try heap.set(typedArray, .index(0), value)
    }
  }

  @Test func bitsRoundTripInBothTypes() {
    let heap = JSHeap()
    for bits: UInt64 in [0, 1, 0x7FFF_FFFF_FFFF_FFFF, 0x8000_0000_0000_0000, .max] {
      for type in [TypedArrayElementType.bigInt64, .bigUint64] {
        let value = heap.typedArrayValue(ofBits: bits, type)
        #expect(heap.typedArrayBits(of: value, type) == bits)
      }
    }
    #expect(heap.typedArrayBits(of: .number(1), .bigInt64) == nil)
  }
}
