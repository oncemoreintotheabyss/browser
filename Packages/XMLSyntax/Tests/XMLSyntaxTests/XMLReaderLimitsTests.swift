import Testing
import XMLSyntax

/// Each limit stops a document that is otherwise well-formed, at the place it was passed.
@Suite struct XMLReaderLimitsTests {
  static func error(with limits: XMLLimits) throws -> XMLSyntaxError? {
    var reader = XMLReader(try XMLReaderTests.text("WellFormed/limits.xml"), limits: limits)
    do {
      try reader.readToEnd()
      return nil
    } catch {
      return error
    }
  }

  @Test func acceptsTheDocumentWithinTheDefaults() throws {
    #expect(try Self.error(with: XMLLimits()) == nil)
  }

  @Test func nestingDepth() throws {
    let error = try Self.error(with: XMLLimits(nestingDepth: 1))
    #expect(error?.code == .nestingTooDeep)
    #expect(error?.position == XMLSourcePosition(line: 1, column: 23, offset: 22))
  }

  @Test func attributesPerElement() throws {
    let error = try Self.error(with: XMLLimits(attributesPerElement: 1))
    #expect(error?.code == .tooManyAttributes)
    #expect(error?.position == XMLSourcePosition(line: 1, column: 17, offset: 16))
  }

  @Test func nameLength() throws {
    let error = try Self.error(with: XMLLimits(nameLength: 4))
    #expect(error?.code == .nameTooLong)
    #expect(error?.position == XMLSourcePosition(line: 1, column: 24, offset: 23))
  }

  @Test func contentLength() throws {
    let error = try Self.error(with: XMLLimits(contentLength: 4))
    #expect(error?.code == .contentTooLong)
    #expect(error?.position == XMLSourcePosition(line: 1, column: 9, offset: 8))
  }
}
