import Foundation
import Testing

@testable import Fetch

/// Feeds a recorded HTTP/1.1 byte stream from `Tests/Fixtures/HTTP1/` to `HTTP1ResponseParser`
/// in pieces, as a connection would deliver it, and records what the parser made of it.
struct HTTP1Feed: Equatable, CustomStringConvertible {
  var status: Int?
  var statusMessage = ""
  var headers: [String] = []
  var body: [UInt8] = []
  var isPersistent = false
  var failure: HTTP1Failure.Kind?

  var description: String {
    let text = String(decoding: body, as: UTF8.self)
    return
      "\(status.map(String.init) ?? "-") \(headers) \(text) persistent:\(isPersistent) \(failure.map { "\($0)" } ?? "")"
  }

  static func bytes(_ name: String) throws -> [UInt8] {
    let url = Fixtures.root.appending(path: "HTTP1/\(name).http")
    return Array(try Data(contentsOf: url))
  }

  /// The parse of `bytes` delivered in the pieces `cuts` divides it into, then the end of the
  /// stream.
  static func parse(_ bytes: [UInt8], cuts: [Int] = [], isHeadRequest: Bool = false) -> HTTP1Feed {
    var parser = HTTP1ResponseParser(isHeadRequest: isHeadRequest)
    var feed = HTTP1Feed()
    var start = 0
    for end in cuts + [bytes.count] {
      parser.append(bytes[start..<end])
      start = end
      if feed.read(from: &parser, isEndOfStream: end == bytes.count) { break }
    }
    return feed
  }

  /// Every way of delivering `bytes` in two pieces, and one byte at a time, must agree with
  /// delivering it whole. Returns the whole-stream parse.
  static func parseSplitEverywhere(_ name: String, isHeadRequest: Bool = false) throws -> HTTP1Feed
  {
    let bytes = try bytes(name)
    let whole = parse(bytes, isHeadRequest: isHeadRequest)
    for cut in 0...bytes.count {
      let split = parse(bytes, cuts: [cut], isHeadRequest: isHeadRequest)
      #expect(split == whole, "\(name) split at \(cut)")
    }
    let byteByByte = parse(bytes, cuts: Array(0..<bytes.count), isHeadRequest: isHeadRequest)
    #expect(byteByByte == whole, "\(name) one byte at a time")
    return whole
  }

  /// Reads events until the parser needs more bytes; true once it has finished or failed.
  private mutating func read(from parser: inout HTTP1ResponseParser, isEndOfStream: Bool) -> Bool {
    do {
      while let event = try parser.next(isEndOfStream: isEndOfStream) {
        switch event {
        case .head(let response):
          status = response.status
          statusMessage = response.statusMessage
          headers = response.headerList.map { "\($0.name): \($0.value)" }
        case .body(let bytes):
          #expect(!bytes.isEmpty, "an empty body event")
          body += bytes
        case .end:
          isPersistent = parser.isPersistent
          return true
        }
      }
      return false
    } catch {
      failure = error.kind
      return true
    }
  }
}
