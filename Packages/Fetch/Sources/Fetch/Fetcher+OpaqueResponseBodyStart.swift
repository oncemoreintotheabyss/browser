import MIMESniffing

extension Fetcher {
  /// How much of a body ORB looks at before it reads the rest.
  static let orbPeekLength = 1024

  /// Whether ORB must judge a streamed body by its start: one with no `Content-Length` that
  /// goes on past what was peeked may never end, and ORB must not wait for it (#1947).
  static func mayNeverEnd(_ response: Response, peeked: [UInt8]) -> Bool {
    guard case .stream = response.body else { return false }
    return response.headerList.get("Content-Length") == nil && peeked.count >= orbPeekLength
  }

  /// What ORB blocks in a body it judges by its start, as Chromium's sniffing does: anything
  /// the rules for an unknown MIME type do not take for plain text (HTML, XML, PDF, fonts,
  /// archives, binary data), and the start of a JSON object or a JSON security prefix.
  static func startIsNotScript(_ bytes: [UInt8]) -> Bool {
    let sniffed = MIMETypeSniffer().unknownMIMEType(of: bytes, sniffsScriptable: true)
    if sniffed.essence != "text/plain" { return true }
    let text = bytes.drop(while: isASCIIWhitespace)
    let securityPrefixes = [")]}'", "{}&&", "for(;;);", "while(1);"]
    if securityPrefixes.contains(where: { text.starts(with: Array($0.utf8)) }) { return true }
    guard text.first == UInt8(ascii: "{") else { return false }
    return text.dropFirst().drop(while: isASCIIWhitespace).first == UInt8(ascii: "\"")
  }

  /// https://infra.spec.whatwg.org/#ascii-whitespace
  private static func isASCIIWhitespace(_ byte: UInt8) -> Bool {
    [0x09, 0x0A, 0x0C, 0x0D, 0x20].contains(byte)
  }
}
