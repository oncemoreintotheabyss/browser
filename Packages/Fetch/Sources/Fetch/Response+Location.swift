import Infra
import WebURL

extension Response {
  /// What "location URL" can be: none (not a redirect, or no `Location`), failure (it does not
  /// parse, or there is more than one), or a URL.
  public enum LocationURL: Sendable, Hashable {
    case none
    case failure
    case url(WebURL)
  }

  /// "Location URL": for a redirect status, `Location` parsed against the response's URL, with
  /// the request's fragment when it has none of its own.
  ///
  /// https://fetch.spec.whatwg.org/#concept-response-location-url
  public func locationURL(requestFragment: String?) -> LocationURL {
    guard Status.isRedirect(status) else { return .none }
    // "Extract header list values": `Location` allows one value, and its ABNF is a
    // URI-reference, which the URL parser stands in for.
    let values = headerList.filter { $0.name.isASCIICaseInsensitiveMatch("Location") }
    guard let value = values.first?.value else { return .none }
    guard values.count == 1 else { return .failure }
    guard var location = WebURL(Self.percentEncodingNonASCII(value), base: url) else {
      return .failure
    }
    if location.fragment == nil, let requestFragment {
      location.attributes.hash = "#" + requestFragment
    }
    return .url(location)
  }

  /// A header value's bytes above 0x7F as `%XX`, so the URL parser keeps them as they are,
  /// UTF-8 or not, as browsers do (whatwg/fetch#883).
  static func percentEncodingNonASCII(_ value: String) -> String {
    var result = ""
    for scalar in value.unicodeScalars {
      if scalar.isASCII {
        result.unicodeScalars.append(scalar)
      } else {
        let hex = String(scalar.value, radix: 16, uppercase: true)
        result += "%" + (hex.count < 2 ? "0" : "") + hex
      }
    }
    return result
  }
}
