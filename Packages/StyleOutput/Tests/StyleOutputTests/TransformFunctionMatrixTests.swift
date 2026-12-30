import StyleOutput
import Testing

/// The matrix of each transform function (CSS Transforms 1, section 12).
@Suite struct TransformFunctionMatrixTests {
  static let functions: [(function: TransformFunction, entries: [Double])] = [
    (
      .matrix(TransformMatrix(m11: 1, m12: 2, m21: 3, m22: 4, m41: 5, m42: 6)),
      [1, 2, 3, 4, 5, 6]
    ),
    (.rotate(degrees: 90), [0, 1, -1, 0, 0, 0]),
    (.scale(horizontal: 2, vertical: 3), [2, 0, 0, 3, 0, 0]),
    (.skew(horizontal: 45, vertical: 0), [1, 0, 1, 1, 0, 0]),
    (
      .translate(horizontal: .percentage(percent: 50), vertical: .percentage(percent: 10)),
      [1, 0, 0, 1, 100, 5]
    ),
  ]

  @Test(arguments: functions)
  func matrixOfEachFunction(function: TransformFunction, entries: [Double]) {
    let matrix = function.matrix(referenceWidth: 200, referenceHeight: 50)

    for (entry, expected) in zip(matrix.entries, entries) {
      #expect(abs(entry - expected) < 1e-12)
    }
  }
}
