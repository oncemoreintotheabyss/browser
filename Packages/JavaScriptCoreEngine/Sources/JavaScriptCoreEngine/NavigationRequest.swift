import ScriptEngineInterface

/// What a script's navigation of a window asks for: setting `location`, following a
/// hyperlink, or opening a window.
///
/// https://html.spec.whatwg.org/multipage/browsing-the-web.html#navigate
struct NavigationRequest {
  /// The URL to navigate to, parsed and serialized.
  var url: String

  /// The referrer policy of the navigation's request, which a hyperlink sets, or empty.
  var referrerPolicy = ""

  /// What a form's submission posts, or nil for a GET.
  var post: POSTResource?

  /// The document a form or a hyperlink is in, as the client of the navigation's request; nil
  /// for the document that holds the window.
  var client: ResourceClient?
}

extension NativeArguments {
  /// The navigation the arguments from `index` on ask for: a URL, a referrer policy, and, for
  /// a submission that posts, a content type and a body.
  func navigation(from index: Int) -> NavigationRequest {
    let body = optionalString(index + 3).map(ByteString.bytes(of:))
    return NavigationRequest(
      url: string(index), referrerPolicy: optionalString(index + 1) ?? "",
      post: body.map { POSTResource(body: $0, contentType: string(index + 2)) })
  }
}
