import DOM
import ScriptEngineInterface
import WPTTestharness

/// A document's policies as a list of markers, which its response's `X-Blocks` header names:
/// a request whose URL holds one is blocked, with a violation that names the marker, and so is
/// an inline script whose text starts with a comment of one. `opaque` is a marker too, of a
/// `sandbox` that gives the document an opaque origin. A marker that lists the origins of the
/// documents a frame is in, its parent's first, blocks the document there.
@MainActor
final class MarkerPolicies: DocumentPolicies {
  private let markers: [String]

  init(markers: [String]) {
    self.markers = markers
  }

  var scriptPolicy: (any ScriptPolicyChecking)? { self }
  var requestPolicy: (any RequestPolicyChecking)? { self }
  var sandboxesOrigin: Bool { markers.contains("opaque") }

  func allowsFraming(
    at url: String, origin: DocumentOrigin, ancestorOrigins: [DocumentOrigin]
  ) -> Bool {
    !markers.contains(ancestorOrigins.map(\.serialized).joined(separator: " "))
  }

  func setServices(of host: DocumentHost) {
    host.baseURLs = MarkerBaseURLs(markers: markers)
  }

  func delivered(by headers: [HeaderEntry]) -> any DocumentPolicies {
    MarkerPolicies(markers: headers.filter { $0.name == "X-Blocks" }.map(\.value))
  }

  func inherited(from document: NodeID, in tree: DOMTree) -> any DocumentPolicies {
    MarkerPolicies(markers: markers)
  }

  private func check(_ isMarked: (String) -> Bool) -> ScriptPolicyCheck {
    guard let marker = markers.first(where: isMarked) else {
      return ScriptPolicyCheck(isBlocked: false)
    }
    let violation = SecurityPolicyViolation(
      effectiveDirective: "default-src", blockedURI: marker, originalPolicy: marker,
      isReportOnly: false)
    return ScriptPolicyCheck(isBlocked: true, violations: [violation])
  }
}

extension MarkerPolicies: RequestPolicyChecking {
  func request(
    _ request: ResourceRequest, document: NodeID, in tree: DOMTree
  ) -> ScriptPolicyCheck {
    check { request.url.contains($0) }
  }
}

extension MarkerPolicies: ScriptPolicyChecking {
  func inlineScript(
    _ element: NodeID, text: String, nonce: String, isParserInserted: Bool, in tree: DOMTree
  ) -> ScriptPolicyCheck {
    check { text.hasPrefix("/* \($0) */") }
  }

  func scriptRequest(
    _ request: ResourceRequest, element: NodeID, nonce: String, isParserInserted: Bool,
    in tree: DOMTree
  ) -> ScriptPolicyCheck {
    check { request.url.contains($0) }
  }
}

/// A base URL that says which markers its document has.
private final class MarkerBaseURLs: DocumentBaseURLs {
  private let markers: [String]

  init(markers: [String]) {
    self.markers = markers
  }

  func baseURL(of node: NodeID, in tree: DOMTree) -> String {
    "http://web-platform.test:8000/support/\(markers.joined(separator: "+"))/"
  }
}
