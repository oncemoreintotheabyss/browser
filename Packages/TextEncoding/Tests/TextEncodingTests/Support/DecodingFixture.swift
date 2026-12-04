import Foundation
import TextEncoding

/// A JSON fixture of decoding cases, each a script of `TextDecoder` calls.
///
/// Bytes and expected scalar values are written as space-separated hexadecimal
/// numbers, so the fixtures have no invisible or unpaired characters in them:
///
///     {
///       "upstream": "encoding/textdecoder-eof.any.js",
///       "cases": [
///         {
///           "name": "the name of the upstream test",
///           "decoders": [
///             {
///               "label": "utf-8", "fatal": false, "ignoreBOM": false,
///               "calls": [
///                 { "bytes": "F0 9F", "stream": true, "expected": "" },
///                 { "bytes": "41", "expected": "FFFD 41" },
///                 { "bytes": "FF", "throws": true }
///               ]
///             }
///           ]
///         }
///       ]
///     }
///
/// `label` defaults to "utf-8", the booleans to false, `bytes` to none.
/// `unexpected` is for upstream's `assert_not_equals`. A decoder may also have
/// a `windowLength`, for upstream tests that feed the input in fixed windows.
struct DecodingFixture: Decodable {
  struct Case: Decodable {
    let name: String
    let decoders: [DecoderScript]
  }

  struct DecoderScript: Decodable {
    let label: String?
    let fatal: Bool?
    let ignoreBOM: Bool?
    /// When set, each call's bytes are fed to the decoder this many at a time
    /// with `stream` true, then the stream is ended, and `expected` is the
    /// concatenation of everything returned.
    let windowLength: Int?
    /// When set, what all the calls return, joined, has to be this. For
    /// upstream tests that split an input and only check the joined output.
    let expectedConcatenation: String?
    let calls: [Call]
  }

  struct Call: Decodable {
    let bytes: String?
    let stream: Bool?
    let expected: String?
    let unexpected: String?
    let `throws`: Bool?
  }

  /// The upstream file the cases were ported from, relative to the suite's
  /// root, or `nil` for cases written for this package.
  let upstream: String?
  let cases: [Case]

  init(path: String) throws {
    let url = Fixtures.root.appending(path: path)
    self = try JSONDecoder().decode(DecodingFixture.self, from: Data(contentsOf: url))
  }

  /// Runs every case and returns its name with a description of what went
  /// wrong, or `nil` when the case passed.
  func run() -> [ConformanceCaseResult] {
    cases.map { ConformanceCaseResult(name: $0.name, failure: $0.failure()) }
  }
}

extension DecodingFixture.Case {
  func failure() -> String? {
    for (index, script) in decoders.enumerated() {
      if let failure = script.failure() { return "decoder \(index): \(failure)" }
    }
    return nil
  }
}

extension DecodingFixture.DecoderScript {
  func failure() -> String? {
    let label = label ?? "utf-8"
    guard
      var decoder = TextDecoder(label: label, fatal: fatal ?? false, ignoreBOM: ignoreBOM ?? false)
    else { return "no decoder for label \(label)" }

    var concatenation = ""
    for (index, call) in calls.enumerated() {
      let bytes = Hexadecimal.bytes(call.bytes ?? "")
      let result: String?
      if let windowLength {
        result = try? Self.decodeInWindows(bytes, of: windowLength, with: &decoder)
      } else {
        result = try? decoder.decode(bytes, stream: call.stream ?? false)
      }
      if let failure = call.failure(result: result) { return "call \(index): \(failure)" }
      concatenation += result ?? ""
    }

    guard let expectedConcatenation else { return nil }
    let scalars = Hexadecimal.scalars(concatenation)
    guard Hexadecimal.normalized(expectedConcatenation) != scalars else { return nil }
    return "expected the calls to return \(expectedConcatenation) in total, got \(scalars)"
  }

  /// Feeds `bytes` to the decoder `windowLength` bytes at a time as a stream,
  /// ends the stream, and returns everything that came out.
  private static func decodeInWindows(
    _ bytes: [UInt8],
    of windowLength: Int,
    with decoder: inout TextDecoder
  ) throws -> String {
    var output = ""
    for start in stride(from: 0, to: bytes.count, by: windowLength) {
      let window = bytes[start..<min(start + windowLength, bytes.count)]
      output += try decoder.decode(window, stream: true)
    }
    output += try decoder.decode()
    return output
  }
}

extension DecodingFixture.Call {
  /// Compares the outcome of the call, `nil` meaning it threw, with what the
  /// fixture expects.
  func failure(result: String?) -> String? {
    guard let result else { return `throws` == true ? nil : "threw" }
    let scalars = Hexadecimal.scalars(result)
    if `throws` == true { return "did not throw, returned \(scalars)" }
    if let expected, Hexadecimal.normalized(expected) != scalars {
      return "expected \(expected), got \(scalars)"
    }
    if let unexpected, Hexadecimal.normalized(unexpected) == scalars {
      return "got \(scalars), which must not be the result"
    }
    return nil
  }
}
