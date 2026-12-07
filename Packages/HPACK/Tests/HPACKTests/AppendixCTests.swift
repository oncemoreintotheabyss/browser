import Foundation
import HPACK
import Testing

/// RFC 7541's worked examples (Appendix C.3 to C.6), extracted into
/// `Tests/Fixtures/rfc7541-appendix-c.json`: each section's blocks decoded in order by one
/// decoder, and the sections with Huffman coding (C.4, C.6) encoded byte for byte as the RFC
/// does, since this encoder indexes every literal and codes strings when that is shorter.
@Suite struct AppendixCTests {
  struct Fixture: Decodable {
    var stories: [Story]
  }

  static func stories() throws -> [Story] {
    let data = try Data(contentsOf: Paths.fixture("rfc7541-appendix-c.json"))
    return try JSONDecoder().decode(Fixture.self, from: data).stories
  }

  @Test func decodesEverySection() throws {
    let stories = try Self.stories()
    #expect(stories.map(\.name) == ["C.3", "C.4", "C.5", "C.6"])
    for story in stories {
      var decoder = HPACKDecoder(maximumTableSize: story.cases[0].headerTableSize ?? 4096)
      for item in story.cases {
        #expect(
          try decoder.decode(item.wireBytes ?? []) == item.fields, "\(story.name) #\(item.seqno)")
      }
    }
  }

  @Test(arguments: ["C.4", "C.6"])
  func encodesAsTheRFCDoes(section: String) throws {
    let story = try #require(try Self.stories().first { $0.name == section })
    var encoder = HPACKEncoder(maximumTableSize: story.cases[0].headerTableSize ?? 4096)
    for item in story.cases {
      let encoded = encoder.encode(item.fields)
      let hex = encoded.map { String($0, radix: 16) }.joined(separator: " ")
      #expect(encoded == item.wireBytes, "\(section) #\(item.seqno): \(hex)")
    }
  }
}
