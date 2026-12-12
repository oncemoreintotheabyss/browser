import JSNumerics
import Testing

@testable import JSHeap

@Suite struct BigIntTests {
  @Test func aBigIntKeepsItsValue() {
    let heap = JSHeap()
    let value = BigInteger(-42).shiftedLeft(by: BigInteger(100)) ?? .zero
    let bigInt = heap.makeBigInt(value)
    #expect(heap.value(of: bigInt) == value)
  }

  @Test func equalValuesShareOneCell() {
    let heap = JSHeap()
    let first = heap.makeBigInt(BigInteger(7))
    let second = heap.makeBigInt(BigInteger(3) + BigInteger(4))
    let other = heap.makeBigInt(BigInteger(-7))
    #expect(first == second)
    #expect(first != other)
  }

  @Test func aBigIntValueIsABigInt() {
    let heap = JSHeap()
    let bigInt = heap.makeBigInt(BigInteger(1))
    let value = JSValue.bigInt(bigInt)
    #expect(value.isBigInt)
    #expect(value.bigInt == bigInt)
    #expect(!value.isObject && !value.isNumber && !value.isString)
    #expect(JSValue.number(1).bigInt == nil)
    let type = heap.typeOf(value)
    #expect(type == .bigint)
  }

  @Test func equalityComparesValues() {
    let heap = JSHeap()
    let one = JSValue.bigInt(heap.makeBigInt(BigInteger(1)))
    let otherOne = JSValue.bigInt(heap.makeBigInt(BigInteger(1)))
    let two = JSValue.bigInt(heap.makeBigInt(BigInteger(2)))
    let results = [
      heap.isStrictlyEqual(one, otherOne), heap.sameValue(one, otherOne),
      heap.sameValueZero(one, otherOne), heap.isStrictlyEqual(one, two),
      heap.isStrictlyEqual(one, .number(1)),
    ]
    #expect(results == [true, true, true, false, false])
  }

  @Test func toNumberOfABigIntThrows() {
    let heap = JSHeap()
    let value = JSValue.bigInt(heap.makeBigInt(BigInteger(1)))
    #expect(throws: ObjectOperationError.bigIntToNumber) {
      _ = try heap.toNumber(value)
    }
  }

  @Test func anUnreachableBigIntIsCollectedAndMadeAgain() {
    var heap = JSHeap()
    let kept = heap.makeBigInt(BigInteger(1))
    _ = heap.makeBigInt(BigInteger(2))
    let scope = heap.openRootScope()
    _ = heap.root(.bigInt(kept))
    heap.collectGarbage()
    #expect(heap.statistics.bigInts == 1)
    #expect(heap.value(of: kept) == BigInteger(1))
    let again = heap.makeBigInt(BigInteger(2))
    #expect(heap.value(of: again) == BigInteger(2))
    #expect(heap.statistics.bigInts == 2)
    heap.closeRootScope(scope)
  }

  @Test func aBigIntInAPropertyIsKeptAlive() throws {
    var heap = JSHeap()
    let object = heap.makeObject(prototype: nil)
    let bigInt = heap.makeBigInt(BigInteger(99))
    try heap.createDataProperty(object, heap.propertyKey("value"), .bigInt(bigInt))
    let scope = heap.openRootScope()
    _ = heap.root(.object(object))
    heap.collectGarbage()
    #expect(heap.value(of: bigInt) == BigInteger(99))
    heap.closeRootScope(scope)
  }

  @Test func bigIntsCountTowardTheNextCollection() {
    let policy = CollectionPolicy(
      minimumAllocationsBetweenCollections: 10, collectsAtEverySafepoint: false)
    var heap = JSHeap(policy: policy)
    for value in 0..<20 { _ = heap.makeBigInt(BigInteger(value)) }
    heap.collectGarbageIfDue()
    #expect(heap.statistics.collections == 1)
  }
}
