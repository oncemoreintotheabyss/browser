import Foundation
import Testing
import TextEncoding
import XMLDecoding
import XMLSyntax

@Suite struct XMLEncodingTests {
  static func decoder(_ path: String, transportEncoding: Encoding? = nil) throws
    -> XMLDocumentDecoder
  {
    let data = try Data(contentsOf: XMLReaderTests.fixtures.appending(path: path))
    return XMLDocumentDecoder(bytes: data, transportEncoding: transportEncoding)
  }

  static func reader(_ path: String, transportEncoding: Encoding? = nil) throws -> XMLReader {
    XMLReader(decoded: try decoder(path, transportEncoding: transportEncoding).decoded)
  }

  static func encoding(_ path: String, transportEncoding: Encoding? = nil) throws -> Encoding {
    try decoder(path, transportEncoding: transportEncoding).encoding()
  }

  static func rootText(_ path: String, transportEncoding: Encoding? = nil) throws -> String {
    var reader = try reader(path, transportEncoding: transportEncoding)
    var isInsideRoot = false
    var text = ""
    while let token = try reader.nextToken() {
      switch token {
      case .startTag: isInsideRoot = true
      case .endTag: isInsideRoot = false
      case .text(let content) where isInsideRoot: text += content
      default: break
      }
    }
    return text
  }

  static func error(_ path: String) throws -> XMLSyntaxError? {
    var reader = try reader(path)
    do {
      try reader.readToEnd()
    } catch {
      return error
    }
    return nil
  }

  @Test(arguments: [
    "utf-8-byte-order-mark.xml",
    "utf-16le-byte-order-mark.xml",
    "utf-16be-byte-order-mark.xml",
    "utf-16le-declared.xml",
    "iso-8859-1-declared.xml",
  ])
  func decodesTheDetectedEncoding(fixture: String) throws {
    #expect(try Self.rootText("Encodings/\(fixture)") == "caf\u{E9}")
  }

  @Test func decodesALegacyMultibyteEncoding() throws {
    #expect(try Self.rootText("Encodings/shift-jis-declared.xml") == "\u{65E5}\u{672C}")
  }

  @Test func reportsTheEncodingItDecodesWith() throws {
    #expect(try Self.encoding("Encodings/iso-8859-1-declared.xml") == .windows1252)
    #expect(try Self.encoding("Encodings/utf-16be-byte-order-mark.xml") == .utf16BE)
    #expect(try Self.encoding("WellFormed/every-token.xml") == .utf8)
  }

  @Test func theTransportEncodingOverridesTheDeclaration() throws {
    let path = "Encodings/utf-8-declared-windows-1252.xml"
    #expect(try Self.rootText(path, transportEncoding: .utf8) == "caf\u{E9}")
    #expect(try Self.encoding(path, transportEncoding: .utf8) == .utf8)
  }

  @Test func aByteOrderMarkOverridesTheTransportEncoding() throws {
    let path = "Encodings/utf-16le-byte-order-mark.xml"
    #expect(try Self.rootText(path, transportEncoding: .windows1252) == "caf\u{E9}")
  }

  @Test func rejectsADeclarationThatContradictsTheByteOrderMark() throws {
    let error = try Self.error("NotWellFormed/byte-order-mark-contradicts-declaration.xml")
    #expect(error == XMLSyntaxError(code: .encodingMismatch, position: .start))
  }

  @Test func rejectsUTF16DeclaredInSingleBytes() throws {
    let error = try Self.error("NotWellFormed/declares-utf-16-in-single-bytes.xml")
    #expect(error == XMLSyntaxError(code: .encodingMismatch, position: .start))
  }

  @Test func rejectsAnEncodingTextEncodingDoesNotKnow() throws {
    let error = try Self.error("NotWellFormed/unknown-encoding.xml")
    #expect(error == XMLSyntaxError(code: .unsupportedEncoding, position: .start))
  }

  @Test func rejectsBytesNotLegalInTheEncodingWhereTheyAre() throws {
    let error = try Self.error("NotWellFormed/invalid-utf-8.xml")
    let position = XMLSourcePosition(line: 2, column: 3, offset: 9)
    #expect(error == XMLSyntaxError(code: .invalidByteSequence, position: position))
  }
}
