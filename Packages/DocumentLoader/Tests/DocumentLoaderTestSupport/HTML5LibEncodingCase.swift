import Foundation

/// One case of html5lib-tests' encoding format: `#data`, the document's bytes on the following
/// lines, then `#encoding` and the expected encoding's label on the line after.
public struct HTML5LibEncodingCase {
  public var number: Int
  public var data: [UInt8]
  public var expectedLabel: String

  /// The case's number and the start of its first line, with bytes outside printable ASCII
  /// written as `\xNN`, so each name is one stable line.
  public var name: String {
    let firstLine = data.prefix { $0 != 0x0A }.prefix(48)
    let text = firstLine.map { byte in
      (0x20...0x7E).contains(byte)
        ? String(UnicodeScalar(byte)) : "\\x" + String(byte, radix: 16, uppercase: true)
    }
    return "\(number): \(text.joined())"
  }

  /// Every case in a file. The file is read as bytes: some inputs are not UTF-8.
  public static func cases(in file: URL) throws -> [Self] {
    let lines = try Data(contentsOf: file).split(separator: 0x0A, omittingEmptySubsequences: false)
    var cases: [Self] = []
    var index = 0
    while index < lines.count {
      guard lines[index].elementsEqual("#data".utf8) else {
        index += 1
        continue
      }
      let dataStart = index + 1
      var encodingLine = dataStart
      while encodingLine < lines.count, !lines[encodingLine].elementsEqual("#encoding".utf8) {
        encodingLine += 1
      }
      guard encodingLine + 1 < lines.count else { break }
      let data = lines[dataStart..<encodingLine].map(Array.init).joined(separator: [0x0A])
      let label = String(decoding: lines[encodingLine + 1], as: UTF8.self)
      cases.append(Self(number: cases.count + 1, data: Array(data), expectedLabel: label))
      index = encodingLine + 2
    }
    return cases
  }
}
