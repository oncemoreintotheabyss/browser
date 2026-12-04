import Foundation

/// Reads an HTTP/1.1 response message (RFC 9112) as its bytes arrive: the status line, the
/// header fields, and the body framed by `Transfer-Encoding: chunked`, `Content-Length`, or
/// the end of the connection. Interim 1xx responses other than 101 are skipped.
///
/// https://www.rfc-editor.org/rfc/rfc9112#section-6.3
struct HTTP1ResponseParser: Sendable {
  struct Malformed: Error, CustomStringConvertible {
    var description: String
  }

  private var buffer: [UInt8] = []

  /// Whether the request was `HEAD`, whose response has no body whatever its headers say.
  let isHeadRequest: Bool

  init(isHeadRequest: Bool = false) {
    self.isHeadRequest = isHeadRequest
  }

  mutating func append(_ bytes: some Sequence<UInt8>) {
    buffer.append(contentsOf: bytes)
  }

  /// The response once the bytes so far hold all of it, else `nil`. At the end of the stream
  /// a response without length framing ends there, and anything shorter than its framing says
  /// is an error.
  mutating func response(isEndOfStream: Bool) throws -> Response? {
    while true {
      guard let head = Self.headEnd(in: buffer) else {
        if isEndOfStream {
          throw Malformed(description: "the connection closed before the headers ended")
        }
        return nil
      }
      var response = try Self.parseHead(Array(buffer[..<head.start]))
      let rest = Array(buffer[head.end...])
      if (100...199).contains(response.status), response.status != 101 {
        buffer = rest
        continue
      }
      guard let body = try body(of: response, in: rest, isEndOfStream: isEndOfStream) else {
        return nil
      }
      response.body = .bytes(body)
      return response
    }
  }

  /// The body, if `bytes` hold all of it.
  private func body(of response: Response, in bytes: [UInt8], isEndOfStream: Bool) throws
    -> [UInt8]?
  {
    if isHeadRequest || Status.isNullBody(response.status) || response.status == 101 { return [] }
    let codings = response.headerList.getDecodeAndSplit("Transfer-Encoding") ?? []
    if let last = codings.last, HTTPByte.lowercased(last) == "chunked" {
      if let decoded = try ChunkedBody.decode(bytes) { return decoded }
      if isEndOfStream { throw Malformed(description: "the connection closed inside a chunk") }
      return nil
    }
    if let lengthValue = response.headerList.getDecodeAndSplit("Content-Length")?.first {
      guard let length = Int(lengthValue), length >= 0 else {
        throw Malformed(description: "Content-Length is not a number")
      }
      if bytes.count >= length { return Array(bytes.prefix(length)) }
      if isEndOfStream {
        throw Malformed(description: "the connection closed before the body ended")
      }
      return nil
    }
    return isEndOfStream ? bytes : nil
  }

  /// Where the blank line after the headers starts and where the body starts: CRLF CRLF, or
  /// a bare LF LF, which RFC 9112 section 2.2 lets a recipient accept.
  static func headEnd(in bytes: [UInt8]) -> (start: Int, end: Int)? {
    var index = 0
    while index < bytes.count {
      if bytes[index] == 0x0A {
        if index + 1 < bytes.count, bytes[index + 1] == 0x0A { return (index, index + 2) }
        if index + 2 < bytes.count, bytes[index + 1] == 0x0D, bytes[index + 2] == 0x0A {
          return (index, index + 3)
        }
      }
      index += 1
    }
    return nil
  }

  /// The status line and the header fields. Obsolete line folding joins a line to the one
  /// before it with a space (RFC 9112 section 5.2).
  static func parseHead(_ bytes: [UInt8]) throws -> Response {
    // Lines are split on bytes: as a `Character`, CR LF is one, not a CR and an LF.
    var lines = bytes.split(separator: 0x0A, omittingEmptySubsequences: false)
      .map { line in HTTPByte.isomorphicDecode(line.last == 0x0D ? line.dropLast() : line) }
    let statusLine = lines.removeFirst()
    let parts = statusLine.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: false)
    guard parts.count >= 2, parts[0].hasPrefix("HTTP/"), parts[1].count == 3,
      let status = Int(parts[1])
    else { throw Malformed(description: "not an HTTP status line: \(statusLine)") }
    var headers: [Header] = []
    for line in lines where !line.isEmpty {
      if let first = line.unicodeScalars.first, HTTPByte.isTabOrSpace(first), !headers.isEmpty {
        headers[headers.count - 1].value += " " + Header.normalize(line)
        continue
      }
      guard let colon = line.firstIndex(of: ":") else { continue }
      let name = String(line[..<colon])
      guard Header.isName(name) else { continue }
      headers.append(
        Header(name: name, value: Header.normalize(String(line[line.index(after: colon)...]))))
    }
    return Response(
      status: status,
      statusMessage: parts.count > 2 ? String(parts[2]) : "",
      headerList: HeaderList(headers)
    )
  }
}

/// The chunked transfer coding (RFC 9112 section 7.1).
enum ChunkedBody {
  /// The decoded body, or `nil` when `bytes` end before the last chunk and the trailer do.
  static func decode(_ bytes: [UInt8]) throws -> [UInt8]? {
    var body: [UInt8] = []
    var position = 0
    while true {
      guard let sizeLine = lineEnd(in: bytes, from: position) else { return nil }
      let sizeText = HTTPByte.isomorphicDecode(bytes[position..<sizeLine.start])
        .prefix { $0 != ";" }.trimmingCharacters(in: .init(charactersIn: " \t"))
      guard let size = Int(sizeText, radix: 16), size >= 0 else {
        throw HTTP1ResponseParser.Malformed(description: "a chunk size is not hexadecimal")
      }
      position = sizeLine.end
      if size == 0 { return trailerEnds(in: bytes, from: position) ? body : nil }
      guard bytes.count >= position + size else { return nil }
      body += bytes[position..<position + size]
      position += size
      guard let dataEnd = lineEnd(in: bytes, from: position) else { return nil }
      position = dataEnd.end
    }
  }

  /// Whether the trailer section, lines up to an empty one, is all there.
  private static func trailerEnds(in bytes: [UInt8], from start: Int) -> Bool {
    var position = start
    while let line = lineEnd(in: bytes, from: position) {
      if line.start == position { return true }
      position = line.end
    }
    return false
  }

  /// The next LF from `start`, with a CR before it not counted in the line.
  private static func lineEnd(in bytes: [UInt8], from start: Int) -> (start: Int, end: Int)? {
    guard let newline = bytes[start...].firstIndex(of: 0x0A) else { return nil }
    let lineStart = newline > start && bytes[newline - 1] == 0x0D ? newline - 1 : newline
    return (lineStart, newline + 1)
  }
}
