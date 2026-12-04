import Testing
import TextEncoding

/// The web-platform-tests label tests, which are loops over
/// `encoding/resources/encodings.js`. The loops are ported; the data is upstream's.
@Suite struct WPTLabelTests {
  /// encoding/textdecoder-labels.any.js
  @Test func textDecoderLabels() throws {
    let whitespace = [" ", "\t", "\n", "\u{0C}", "\r"]
    var results: [ConformanceCaseResult] = []
    for entry in try WPTEncodingsTable().entries where entry.name != "replacement" {
      let expectedName = entry.name.lowercased()
      for label in entry.labels {
        var candidates = [label, label.uppercased()]
        for space in whitespace {
          candidates += [space + label, label + space, space + label + space]
        }
        let mismatches = candidates.filter {
          TextDecoder(label: $0)?.encoding.name.lowercased() != expectedName
        }
        let failure = mismatches.isEmpty ? nil : "wrong encoding for \(mismatches.debugDescription)"
        results.append(ConformanceCaseResult(name: "\(label) => \(entry.name)", failure: failure))
      }
    }
    try ConformanceRatchet(upstream: "encoding/textdecoder-labels.any.js").check(results)
  }

  /// encoding/api-invalid-label.any.js
  ///
  /// Upstream names each test with testharness.js's `format_value` of the
  /// label; here the label is written with Swift's `debugDescription`.
  @Test func invalidLabels() throws {
    let notWhitespace = ["\u{0}", "\u{0B}", "\u{A0}", "\u{2028}", "\u{2029}"]
    var labels = ["invalid-invalidLabel"]
    for entry in try WPTEncodingsTable().entries {
      for label in entry.labels {
        for space in notWhitespace {
          labels += [space + label, label + space, space + label + space]
        }
      }
    }
    let results = labels.map { label in
      ConformanceCaseResult(
        name: "Invalid label \(label.debugDescription) should be rejected by TextDecoder.",
        failure: TextDecoder(label: label) == nil ? nil : "was accepted"
      )
    }
    try ConformanceRatchet(upstream: "encoding/api-invalid-label.any.js").check(results)
  }

  /// encoding/api-replacement-encodings.any.js
  @Test func replacementLabelsAreRejectedByTextDecoder() throws {
    var results: [ConformanceCaseResult] = []
    for entry in try WPTEncodingsTable().entries where entry.name == "replacement" {
      for label in entry.labels {
        results.append(
          ConformanceCaseResult(
            name: "Label for \"replacement\" should be rejected by API: \(label)",
            failure: TextDecoder(label: label) == nil ? nil : "was accepted"
          )
        )
      }
    }
    #expect(!results.isEmpty)
    try ConformanceRatchet(upstream: "encoding/api-replacement-encodings.any.js").check(results)
  }
}
