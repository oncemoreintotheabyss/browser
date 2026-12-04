import Testing
import TextEncoding

/// encoding/replacement-encodings.any.js
///
/// Upstream decodes through `XMLHttpRequest`, which runs the standard's
/// "decode" hook; here the hook is called directly. The loop is ported and the
/// labels come from upstream's `encoding/resources/encodings.js`.
@Suite struct WPTReplacementEncodingTests {
  @Test func replacementEncodings() throws {
    // Upstream's input, '%41%42%43%61%62%63%31%32%33%A0'.
    let input: [UInt8] = [0x41, 0x42, 0x43, 0x61, 0x62, 0x63, 0x31, 0x32, 0x33, 0xA0]
    var results: [ConformanceCaseResult] = []
    for entry in try WPTEncodingsTable().entries where entry.name == "replacement" {
      for label in entry.labels {
        let decoded = Encoding(label: label)?.decode(input)
        results.append(
          ConformanceCaseResult(
            name: "\(label) - non-empty input decodes to one replacement character.",
            failure: decoded == "\u{FFFD}" ? nil : "got \(decoded.debugDescription)"
          )
        )
        let decodedEmpty = Encoding(label: label)?.decode([UInt8]())
        results.append(
          ConformanceCaseResult(
            name: "\(label) - empty input decodes to empty output.",
            failure: decodedEmpty?.isEmpty == true ? nil : "got \(decodedEmpty.debugDescription)"
          )
        )
      }
    }
    #expect(!results.isEmpty)
    try ConformanceRatchet(upstream: "encoding/replacement-encodings.any.js").check(results)
  }
}
