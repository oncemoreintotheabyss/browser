import WebURL

@testable import Fetch

/// A subresource kind of the security-features tests, as the request its element or API makes.
/// Imports and worklets are scripts; `link-prefetch-tag` is a prefetch; a WebSocket's URL is
/// fetched as `http` or `https` in mode "websocket"; an iframe is a nested navigation. Every
/// other request is "no-cors", including `fetch()`, XHR, and module scripts, which are "cors"
/// in a browser: these tests are about mixed content, and the targets would answer CORS, which
/// `Fetch` does not do yet.
struct SecurityFeaturesSubresource {
  var destination: Destination
  var initiator: Initiator = .none
  var mode: RequestMode = .noCORS

  init?(_ name: String) {
    switch name {
    case "audio-tag": destination = .audio
    case "beacon", "fetch", "xhr": destination = .none
    case "iframe-tag":
      destination = .iframe
      mode = .navigate
    case "img-tag": destination = .image
    case "link-css-tag": destination = .style
    case "link-prefetch-tag":
      destination = .none
      initiator = .prefetch
    case "object-tag": destination = .object
    case "picture-tag":
      destination = .image
      initiator = .imageset
    case "sharedworker-classic", "sharedworker-module": destination = .sharedworker
    case "video-tag": destination = .video
    case "websocket":
      destination = .none
      mode = .webSocket
    case "worker-classic", "worker-module": destination = .worker
    case "worklet-audio", "worklet-audio-import-data": destination = .audioworklet
    case "worklet-paint", "worklet-paint-import-data": destination = .paintworklet
    default:
      guard name.contains("import") || name.hasPrefix("worklet-") || name.hasPrefix("script-tag")
      else {
        return nil
      }

      destination = .script
    }
  }

  /// The request for `url` from the page.
  func request(to url: WebURL, from page: WebURL, client: RequestClient) -> Request {
    var target = url
    if url.scheme == "ws" { target.attributes.protocol = "http" }
    if url.scheme == "wss" { target.attributes.protocol = "https" }
    var request = Request(url: target)
    request.destination = destination
    request.initiator = initiator
    request.mode = mode
    request.origin = .origin(page.origin)
    request.referrer = .noReferrer
    request.client = client
    return request
  }
}
