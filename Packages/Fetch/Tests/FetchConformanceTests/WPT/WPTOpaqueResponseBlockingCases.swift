/// The `fetch()` subtests of `fetch/orb/tentative/*.sub.any.js`, by file, as their scripts
/// write them. `content-range.sub.any.js` also passes a `Range` header, which a "no-cors"
/// request drops (it is a privileged no-CORS request-header), so it is left out here too.
enum WPTOpaqueResponseBlockingCases {
  typealias Case = WPTOpaqueResponseBlockingTests.Case

  static let files = cases.keys.sorted()

  static func type(_ type: String) -> String { "header(Content-Type,\(type))" }

  static let cases: [String: [Case]] = [
    "content-range.sub.any": [
      .allow(
        "image.png", ["header(Content-Range,bytes 0-99/1010)", "slice(null,100)", "status(206)"],
        "ORB shouldn't block opaque range of image/png starting at zero"),
      .block(
        "image.png", ["header(Content-Range,bytes 10-99/1010)", "slice(10,100)", "status(206)"],
        "ORB should block opaque range of image/png not starting at zero, that isn't subsequent"),
    ],
    "known-mime-type.sub.any": [
      .block("font.ttf", [type("font/ttf")], "ORB should block opaque font/ttf"),
      .block("text.txt", [type("text/plain")], "ORB should block opaque text/plain"),
      .block(
        "data.json", [type("application/json")],
        "ORB should block opaque application/json (non-empty)"),
      .block(
        "empty.json", [type("application/json")],
        "ORB should block opaque application/json (empty)"),
      .block(
        "data_non_ascii.json", [type("application/json")],
        "ORB should block opaque application/json which contains non ascii characters"),
      .allow("image.png", [type("image/png")], "ORB shouldn't block opaque image/png"),
      .allow(
        "script.js", [type("text/javascript")], "ORB shouldn't block opaque text/javascript"),
      .allow(
        "script-utf16-bom.js", [type("application/json")],
        "ORB shouldn't block opaque text/javascript (utf16 encoded with BOM)"),
      .allow(
        "script-utf16-without-bom.js", [type("application/json; charset=utf-16")],
        "ORB shouldn't block opaque text/javascript (utf16 encoded without BOM but charset is"
          + " provided in content-type)"),
      .allow(
        "script-iso-8559-1.js", [type("application/json")],
        "ORB shouldn't block opaque text/javascript (iso-8559-1 encoded)"),
      .allow(
        "script-asm-js-valid.js", [type("application/json")],
        "ORB shouldn't block text/javascript with valid asm.js"),
      .allow(
        "script-asm-js-invalid.js", [type("application/json")],
        "ORB shouldn't block text/javascript with invalid asm.js"),
    ],
    "nosniff.sub.any": [
      .block(
        "text.txt", [type("text/plain"), "header(X-Content-Type-Options,nosniff)"],
        "ORB should block opaque text/plain with nosniff"),
      .block(
        "data.json", [type("application/json"), "header(X-Content-Type-Options,nosniff)"],
        "ORB should block opaque-response-blocklisted MIME type with nosniff"),
      .block(
        "data.json", ["header(X-Content-Type-Options,nosniff)"],
        "ORB should block opaque response with empty Content-Type and nosniff"),
      .allow(
        "image.png", [type(""), type("text/javascript")],
        "ORB shouldn't block opaque image with empty Content-Type and nosniff"),
    ],
    "status.sub.any": [
      .block(
        "data.json", [type("application/json"), "status(206)"],
        "ORB should block opaque-response-blocklisted MIME type with status 206"),
      .block(
        "data.json", [type("application/json"), "status(302)"],
        "ORB should block opaque response with non-ok status"),
    ],
    "unknown-mime-type.sub.any": [
      .allow(
        "font.ttf", [type("")],
        "ORB shouldn't block opaque failed missing MIME type (font/ttf)"),
      .allow(
        "text.ttf", [type("")],
        "ORB shouldn't block opaque failed missing MIME type (text/plain)"),
      .allow(
        "data.json", [type("")],
        "ORB shouldn't block opaque failed missing MIME type (application/json)"),
      .allow(
        "image.png", [type("")],
        "ORB shouldn't block opaque failed missing MIME type (image/png)"),
      .allow(
        "script.js", [type("")],
        "ORB shouldn't block opaque failed missing MIME type (text/javascript)"),
    ],
  ]
}
