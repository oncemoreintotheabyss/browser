import Infra
import MIMESniffing

extension Header {
  /// "CORS-safelisted request-header": a header a cross-origin request may carry without a
  /// CORS-preflight request.
  ///
  /// https://fetch.spec.whatwg.org/#cors-safelisted-request-header
  public var isCORSSafelistedRequestHeader: Bool {
    guard value.unicodeScalars.count <= 128 else { return false }
    switch name.asciiLowercased() {
    case "accept":
      return !value.unicodeScalars.contains(where: Self.isCORSUnsafeRequestHeaderByte)
    case "accept-language", "content-language":
      return value.unicodeScalars.allSatisfy(Self.isLanguageByte)
    case "content-type":
      guard !value.unicodeScalars.contains(where: Self.isCORSUnsafeRequestHeaderByte),
        let mimeType = MIMEType(parsing: value)
      else { return false }
      return ["application/x-www-form-urlencoded", "multipart/form-data", "text/plain"]
        .contains(mimeType.essence)
    case "range":
      guard let range = RangeHeaderValue(parsing: value, allowingWhitespace: false) else {
        return false
      }
      return range.start != nil
    default:
      return false
    }
  }

  /// "CORS-unsafe request-header byte": a control byte other than HT, or one of
  /// `"():<>?@[\]{}` and DEL.
  ///
  /// https://fetch.spec.whatwg.org/#cors-unsafe-request-header-byte
  static func isCORSUnsafeRequestHeaderByte(_ scalar: Unicode.Scalar) -> Bool {
    if scalar.value < 0x20 { return scalar != "\t" }
    return "\"():<>?@[\\]{}\u{7F}".unicodeScalars.contains(scalar)
  }

  /// The bytes `Accept-Language` and `Content-Language` may hold: ASCII alphanumerics, space,
  /// and `*,-.;=`.
  private static func isLanguageByte(_ scalar: Unicode.Scalar) -> Bool {
    switch scalar {
    case "0"..."9", "A"..."Z", "a"..."z", " ", "*", ",", "-", ".", ";", "=": true
    default: false
    }
  }
}

extension HeaderList {
  /// "CORS-unsafe request-header names": the lowercased, sorted names of headers that are not
  /// CORS-safelisted, and of all safelisted ones too when their values exceed 1024 bytes.
  ///
  /// https://fetch.spec.whatwg.org/#cors-unsafe-request-header-names
  public var corsUnsafeRequestHeaderNames: [String] {
    var unsafeNames: [String] = []
    var potentiallyUnsafeNames: [String] = []
    var safelistValueSize = 0
    for header in headers {
      if header.isCORSSafelistedRequestHeader {
        potentiallyUnsafeNames.append(header.name)
        safelistValueSize += header.value.unicodeScalars.count
      } else {
        unsafeNames.append(header.name)
      }
    }
    if safelistValueSize > 1024 { unsafeNames += potentiallyUnsafeNames }
    return Set(unsafeNames.map { $0.asciiLowercased() })
      .sorted { $0.unicodeScalars.lexicographicallyPrecedes($1.unicodeScalars) }
  }
}

extension Request {
  /// The CORS-unsafe request-header names of the request's header list, without the `Accept`
  /// fetch step 12 appended. The standard counts that default toward the 1,024-byte safelist
  /// value size, so ten 128-byte `Content-Language` values would ask for `accept` too;
  /// Chromium, Gecko, and WebKit add it out of CORS's sight, and web-platform-tests'
  /// `cors-preflight-safelist-value-size.any.js` expects that.
  var corsUnsafeRequestHeaderNames: [String] {
    guard hasDefaultAccept else { return headerList.corsUnsafeRequestHeaderNames }
    let pageHeaders = headerList.headers.filter { header in
      !header.name.isASCIICaseInsensitiveMatch("Accept")
    }
    return HeaderList(pageHeaders).corsUnsafeRequestHeaderNames
  }
}
