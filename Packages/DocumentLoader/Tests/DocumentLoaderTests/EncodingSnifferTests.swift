import DocumentLoaderTestSupport
import Foundation
import Testing
import TextEncoding

@testable import DocumentLoader

/// The steps of the encoding sniffing algorithm, in order, on the files in
/// `Tests/Fixtures/Sniffing/`.
@Suite struct EncodingSnifferTests {
  static let folder = Fixtures.folder.appending(path: "Sniffing")

  static func bytes(_ name: String) throws -> Data {
    try Data(contentsOf: folder.appending(path: name))
  }

  static func sniff(_ name: String, _ sniffer: EncodingSniffer = EncodingSniffer()) throws
    -> SniffedEncoding
  {
    sniffer.sniff(try bytes(name))
  }

  /// The cases of `prescan.dat`, in html5lib-tests' encoding format, all run with the defaults.
  @Test func prescanCases() throws {
    let cases = try HTML5LibEncodingCase.cases(in: Self.folder.appending(path: "prescan.dat"))
    #expect(cases.count > 20)
    for testCase in cases {
      let expected = try #require(Encoding(label: testCase.expectedLabel), "\(testCase.name)")
      #expect(EncodingSniffer().sniff(testCase.data).encoding == expected, "\(testCase.name)")
    }
  }

  @Test func aByteOrderMarkWinsAndIsCertain() throws {
    let sniffer = EncodingSniffer(transportCharset: "windows-1251")
    let sniffed = try Self.sniff("utf-8-bom-and-meta-koi8-r.html", sniffer)

    #expect(sniffed == SniffedEncoding(encoding: .utf8, confidence: .certain))
  }

  @Test func theTransportCharsetBeatsAMetaAndIsCertain() throws {
    let sniffer = EncodingSniffer(transportCharset: " Windows-1251 ")
    let sniffed = try Self.sniff("meta-koi8-r.html", sniffer)

    #expect(sniffed == SniffedEncoding(encoding: .windows1251, confidence: .certain))
  }

  @Test func aTransportCharsetThatIsNotALabelIsIgnored() throws {
    let sniffed = try Self.sniff("meta-koi8-r.html", EncodingSniffer(transportCharset: "bogus"))

    #expect(sniffed == SniffedEncoding(encoding: .koi8R, confidence: .tentative))
  }

  @Test func theUTF16XMLDeclarationPrefixesAreSniffed() throws {
    let littleEndian = try Self.sniff("utf-16le-xml-declaration.html")
    let bigEndian = try Self.sniff("utf-16be-xml-declaration.html")

    #expect(littleEndian == SniffedEncoding(encoding: .utf16LE, confidence: .tentative))
    #expect(bigEndian == SniffedEncoding(encoding: .utf16BE, confidence: .tentative))
  }

  @Test func theDefaultIsWindows1252AndTentative() throws {
    let sniffed = try Self.sniff("utf-8-without-declaration.html")

    #expect(sniffed == SniffedEncoding(encoding: .windows1252, confidence: .tentative))
  }

  @Test func theDefaultCanBeChanged() throws {
    let sniffer = EncodingSniffer(defaultEncoding: .shiftJIS)

    #expect(try Self.sniff("ascii-without-declaration.html", sniffer).encoding == .shiftJIS)
  }

  @Test func aParentsEncodingBeatsTheDefaultAndIsTentative() throws {
    let sniffer = EncodingSniffer(parentEncoding: .windows1253)
    let sniffed = try Self.sniff("ascii-without-declaration.html", sniffer)

    #expect(sniffed == SniffedEncoding(encoding: .windows1253, confidence: .tentative))
  }

  @Test func aParentsEncodingBeatsUTF8Detection() throws {
    let sniffer = EncodingSniffer(detectsUTF8: true, parentEncoding: .windows1253)

    #expect(try Self.sniff("utf-8-without-declaration.html", sniffer).encoding == .windows1253)
  }

  @Test func aMetaBeatsAParentsEncoding() throws {
    let sniffer = EncodingSniffer(parentEncoding: .windows1253)

    #expect(try Self.sniff("meta-koi8-r.html", sniffer).encoding == .koi8R)
  }

  @Test func utf8DetectionFindsValidUTF8WithNonASCIIBytes() throws {
    let sniffer = EncodingSniffer(detectsUTF8: true)
    let sniffed = try Self.sniff("utf-8-without-declaration.html", sniffer)

    #expect(sniffed == SniffedEncoding(encoding: .utf8, confidence: .tentative))
  }

  @Test func utf8DetectionLeavesOtherBytesAndPlainASCIIToTheDefault() throws {
    let sniffer = EncodingSniffer(detectsUTF8: true)

    #expect(
      try Self.sniff("windows-1252-without-declaration.html", sniffer).encoding == .windows1252)
    #expect(try Self.sniff("ascii-without-declaration.html", sniffer).encoding == .windows1252)
  }

  @Test func aMetaThatStartsInTheFirstKilobyteIsReadToItsEnd() throws {
    let sniffed = try Self.sniff("meta-koi8-r-from-byte-1023.html")

    #expect(sniffed == SniffedEncoding(encoding: .koi8R, confidence: .tentative))
  }

  @Test func aMetaThatStartsAfterTheFirstKilobyteIsNotPrescanned() throws {
    let sniffed = try Self.sniff("meta-koi8-r-from-byte-1024.html")

    #expect(sniffed == SniffedEncoding(encoding: .windows1252, confidence: .tentative))
  }

  @Test func aMetaBeatsUTF8Detection() throws {
    let sniffed = try Self.sniff("meta-koi8-r.html", EncodingSniffer(detectsUTF8: true))

    #expect(sniffed.encoding == .koi8R)
  }
}
