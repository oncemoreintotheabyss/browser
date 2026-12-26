import Intl
import Testing

@Suite struct DecimalValueTests {
  @Test(arguments: [
    (0.0, "0"),
    (-0.0, "-0"),
    (1.5, "1.5"),
    (-0.125, "-0.125"),
    (9_007_199_254_740_991.0, "9007199254740991"),
    (4_503_599_627_370_497_000.0, "4503599627370497024"),
    (4_503_599_627_370_495_000_000.0, "4503599627370494951424"),
    (0.1, "0.1000000000000000055511151231257827021181583404541015625"),
  ])
  func aDoubleIsReadExactly(value: Double, exact: String) {
    #expect(DecimalValue(exactly: value) == DecimalValue(parsing: exact))
  }

  @Test func onlyAFiniteDoubleHasAValue() {
    #expect(DecimalValue(exactly: .infinity) == nil)
    #expect(DecimalValue(exactly: .nan) == nil)
  }
}
