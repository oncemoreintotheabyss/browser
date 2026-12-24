import Testing
import XMLSyntax

/// The billion laughs attack, ten entities each referring ten times to the one before, is
/// stopped by whichever entity limit it passes first, at the reference in the document.
@Suite struct XMLEntityLimitsTests {
  static let reference = XMLSourcePosition(line: 14, column: 7, offset: 780)

  static func error(with limits: XMLLimits) throws -> XMLSyntaxError? {
    let text = try XMLReaderTests.text("NotWellFormed/billion-laughs.xml")
    var reader = XMLReader(text, limits: limits)
    do {
      try reader.readToEnd()
      return nil
    } catch {
      return error
    }
  }

  @Test func theDefaultsStopIt() throws {
    let error = try Self.error(with: XMLLimits())
    #expect([.tooManyEntityExpansions, .amplificationTooLarge].contains(error?.code))
    #expect(error?.position == Self.reference)
  }

  @Test func entityExpansions() throws {
    let error = try Self.error(with: XMLLimits(entityExpansions: 50))
    #expect(error == XMLSyntaxError(code: .tooManyEntityExpansions, position: Self.reference))
  }

  @Test func amplification() throws {
    let limits = XMLLimits(amplificationThreshold: 1000, amplificationRatio: 1)
    let error = try Self.error(with: limits)
    #expect(error == XMLSyntaxError(code: .amplificationTooLarge, position: Self.reference))
  }

  @Test func entityNesting() throws {
    let error = try Self.error(with: XMLLimits(entityNesting: 3))
    #expect(error == XMLSyntaxError(code: .entityNestingTooDeep, position: Self.reference))
  }
}
