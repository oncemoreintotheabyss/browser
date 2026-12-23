import DOM
import ScriptEngineInterface

/// The request for an external `script` element's script: destination "script", the mode
/// and credentials its `crossorigin` attribute asks for, its `integrity` and
/// `referrerpolicy`, from its document's origin, with its document as the client.
///
/// https://html.spec.whatwg.org/multipage/scripting.html#prepare-the-script-element
/// https://html.spec.whatwg.org/multipage/urls-and-fetching.html#create-a-potential-cors-request
struct ScriptRequest {
  let resourceRequest: ResourceRequest

  init(_ element: NodeID, url: String, in dom: DOMTree, client: ResourceClient? = nil) {
    let crossOrigin = dom.attribute("crossorigin", of: element)?.lowercased()
    let mode = crossOrigin == nil ? "no-cors" : "cors"
    let credentials =
      switch crossOrigin {
      case nil, "use-credentials": "include"
      default: "same-origin"
      }
    resourceRequest = ResourceRequest(
      url: url, mode: mode, credentials: credentials,
      // An ASCII case-insensitive attribute; the fetcher takes a value that names no policy
      // for the empty string, as the attribute's invalid value default is.
      referrerPolicy: dom.attribute("referrerpolicy", of: element)?.lowercased() ?? "",
      integrity: dom.attribute("integrity", of: element) ?? "",
      origin: dom.origin(of: dom.nodeDocument(of: element)), destination: "script",
      client: client)
  }
}
