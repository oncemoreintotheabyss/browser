import HPACK
import Testing

@testable import Fetch

/// The header block rules HTTP/2 and HTTP/3 responses share.
@Suite struct HTTP2ResponseHeadTests {
  /// Unlike an HTTP/1.1 response's fields, which are trimmed or skipped as browsers do.
  @Test(arguments: ["spaced ", "two words", ""])
  func aFieldNameThatIsNotATokenIsMalformed(name: String) {
    let fields = [
      HPACKHeaderField(name: ":status", value: "200"), HPACKHeaderField(name: name, value: "x"),
    ]
    #expect(throws: HTTP2Error.self) {
      try HTTP2ResponseHead.response(from: fields, streamID: 1)
    }
  }
}
