import Infra
import MIMESniffing

extension Fetcher {
  /// Opaque-response blocking (ORB) on the response to a "no-cors" request: the response
  /// as it was, with its body read again from the start, or a network error when ORB blocks
  /// it. There are no media elements yet, so every request's no-cors media request state is
  /// "N/A".
  ///
  /// https://github.com/annevk/orb#orbs-algorithm
  func applyingOpaqueResponseBlocking(_ response: Response) async -> Response {
    let mimeType = response.mimeType
    let nosniff = response.isNoSniff
    if let mimeType, let isAllowed = Self.orbDecision(mimeType, response, nosniff: nosniff) {
      return isAllowed ? response : Self.blockedByORB
    }
    if response.status == 206, !Self.isValidPartialResponse(response) {
      return Self.blockedByORB
    }
    var checked = response
    let reader: PeekingBodyReader?
    let bytes: [UInt8]
    switch response.body {
    case .bytes(let all):
      reader = nil
      bytes = Array(all.prefix(Self.orbPeekLength))
    case .stream(let stream):
      let peeking = PeekingBodyReader(stream)
      reader = peeking
      checked.body = .stream(peeking.stream)
      guard let peeked = try? await peeking.peek(Self.orbPeekLength) else {
        return Self.blockedByORB
      }
      bytes = peeked
    case nil:
      reader = nil
      bytes = []
    }
    let sniffer = MIMETypeSniffer()
    // Media elements are not built, so audio or video is never an "initial" media request.
    if sniffer.matchAudioOrVideoTypePattern(bytes) != nil { return Self.blockedByORB }
    if sniffer.matchImageTypePattern(bytes) != nil { return checked }
    if nosniff || !Status.isOK(response.status) { return Self.blockedByORB }
    guard let mimeType else { return checked }
    if ["audio", "image", "video"].contains(mimeType.type) { return Self.blockedByORB }
    if Self.mayNeverEnd(response, peeked: bytes) {
      return Self.startIsNotScript(bytes) ? Self.blockedByORB : checked
    }
    return await judgingWholeBody(checked, original: response, reader: reader, mimeType: mimeType)
  }

  /// ORB's last step: the body read whole, allowed when it parses as JavaScript and not as
  /// JSON.
  private func judgingWholeBody(
    _ checked: Response, original response: Response, reader: PeekingBodyReader?,
    mimeType: MIMEType
  ) async -> Response {
    var checked = checked
    let all: [UInt8]
    if case .bytes(let whole) = response.body {
      all = whole
    } else {
      guard let whole = try? await reader?.readAll() else { return Self.blockedByORB }
      all = whole
    }
    checked.body = response.body == nil ? nil : .bytes(all)
    return isJavaScriptNotJSON(all, mimeType: mimeType) ? checked : Self.blockedByORB
  }

  /// The steps that decide by the MIME type alone; nil when the body must be looked at.
  static func orbDecision(_ mimeType: MIMEType, _ response: Response, nosniff: Bool) -> Bool? {
    if mimeType.isOpaqueSafelisted { return true }
    if mimeType.isOpaqueBlocklistedNeverSniffed { return false }
    if response.status == 206, mimeType.isOpaqueBlocklisted { return false }
    if nosniff, mimeType.isOpaqueBlocklisted || mimeType.essence == "text/plain" {
      return false
    }
    return nil
  }

  /// Background Fetch's "validate a partial response" given 0: a `Content-Range` of
  /// `bytes <first>-<last>/<complete or *>` whose first byte is 0.
  ///
  /// https://wicg.github.io/background-fetch/#validate-a-partial-response
  static func isValidPartialResponse(_ response: Response) -> Bool {
    guard let value = response.headerList.get("Content-Range"), "bytes ".isCodeUnitPrefix(of: value)
    else {
      return false
    }
    let range = value.dropFirst("bytes ".count).split(separator: "/", maxSplits: 1)
    let bounds = range.first?.split(separator: "-", maxSplits: 1) ?? []
    guard range.count == 2, bounds.count == 2, let first = Int(bounds[0]),
      let last = Int(bounds[1])
    else { return false }
    return first == 0 && first <= last
  }

  /// "The body parses as JavaScript and does not parse as JSON". Without a
  /// `JavaScriptSyntaxChecking`, a body that is not JSON counts as JavaScript.
  func isJavaScriptNotJSON(_ bytes: [UInt8], mimeType: MIMEType) -> Bool {
    let charset = mimeType.parameters.first { $0.name == "charset" }?.value
    guard let text = ScriptText.decode(bytes, charset: charset), !ScriptText.parsesAsJSON(text)
    else { return false }
    return javaScriptSyntax?.parsesAsScript(text) ?? true
  }

  static let blockedByORB = Response.networkError("blocked by opaque-response blocking (ORB)")
}
