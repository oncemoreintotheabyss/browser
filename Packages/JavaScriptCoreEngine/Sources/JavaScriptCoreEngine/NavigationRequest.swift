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
}

extension NativeArguments {
  /// The navigation the arguments from `index` on ask for: a URL and a referrer policy.
  func navigation(from index: Int) -> NavigationRequest {
    NavigationRequest(url: string(index), referrerPolicy: optionalString(index + 1) ?? "")
  }
}
