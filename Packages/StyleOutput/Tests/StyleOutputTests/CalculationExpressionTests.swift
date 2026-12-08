import Testing

@testable import StyleOutput

/// Math functions with a percentage inside a part that is not linear
/// (`min(50%, 300px)`), kept as an expression for layout to resolve:
/// `Tests/Fixtures/math-functions.json`.
@Suite struct CalculationExpressionTests {
  private func styles() throws -> (root: ComputedStyle, child: ComputedStyle) {
    let tree = try Fixture.mathFunctions.styledTree()
    let root = try #require(tree.root)
    let child = try #require(tree.firstChild(of: root))
    return (tree.style(of: root), tree.style(of: child))
  }

  /// A size that was expected to be a length or percentage was a keyword.
  private struct NotALength: Error {}

  private func value(_ size: LengthPercentageOrAuto) throws -> LengthPercentage {
    guard case .lengthPercentage(let value) = size else { throw NotALength() }
    return value
  }

  @Test func minimumMaximumAndClamp() throws {
    let root = try styles().root
    guard case .lengthPercentage(let width) = root.width,
      case .lengthPercentage(let maxWidth) = root.maxWidth
    else { throw NotALength() }
    #expect(width.resolved(against: 200) == 100)
    #expect(width.resolved(against: 1000) == 300)
    #expect(maxWidth.resolved(against: 200) == 80)
    #expect(maxWidth.resolved(against: 1000) == 250)
    #expect(root.paddingLeft.resolved(against: 100) == 10)
    #expect(root.paddingLeft.resolved(against: 400) == 20)
    #expect(root.paddingLeft.resolved(against: 1000) == 40)
  }

  @Test func steppedFunctions() throws {
    let (root, child) = try styles()
    #expect(try value(root.marginTop).resolved(against: 200) == 30)
    #expect(root.paddingRight.resolved(against: 200) == 8)
    #expect(child.paddingBottom.resolved(against: 200) == -10)
  }

  @Test func signAbsoluteValueAndHypot() throws {
    let child = try styles().child
    #expect(try value(child.marginLeft).resolved(against: 200) == 20)
    #expect(try value(child.marginRight).resolved(against: 400) == 7)
    #expect(try value(child.marginRight).resolved(against: 100) == -7)
    #expect(try value(child.marginRight).resolved(against: 200) == 0)
    #expect(child.paddingTop.resolved(against: 100) == 5)
  }

  @Test func anExpressionWithAPercentageHasOne() throws {
    let root = try styles().root
    #expect(root.paddingLeft.hasPercentage)
    let absolute = LengthPercentage.expression(.minimum([.pixels(1), .pixels(2)]))
    #expect(!absolute.hasPercentage)
    #expect(absolute.resolved(against: 100) == 1)
  }

  @Test func nanIsZeroAndInfinityIsTheLargestLength() {
    let nan = LengthPercentage.expression(.modulo(value: .percentage(10), step: .pixels(0)))
    let infinite = LengthPercentage.expression(
      .product([.percentage(10), .invert(.number(0))]))
    #expect(nan.resolved(against: 100) == 0)
    #expect(infinite.resolved(against: 100) == CalculationExpression.largestLength)
  }
}
