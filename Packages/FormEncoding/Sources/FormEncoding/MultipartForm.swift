/// A form encoded as `multipart/form-data` (RFC 7578), as HTML's algorithm
/// does: a part per entry, names and filenames with LF, CR, and `"`
/// escaped, string values with their newlines made CR LF.
///
/// https://html.spec.whatwg.org/multipage/form-control-infrastructure.html#multipart/form-data-encoding-algorithm
public struct MultipartForm: Sendable {
  public let boundary: String
  public let body: [UInt8]

  /// The `Content-Type` header the body goes with.
  public var contentType: String {
    "multipart/form-data; boundary=\(boundary)"
  }

  /// - Parameter boundary: The part delimiter; a new random one when nil.
  public init(_ entries: [FormEntry], boundary: String? = nil) {
    let boundary = boundary ?? Self.newBoundary()
    var body: [UInt8] = []
    for entry in entries {
      body += Array("--\(boundary)\r\n".utf8)
      let name = Self.escaped(Newlines.normalized(entry.name))
      switch entry.value {
      case .string(let text):
        body += Array("Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n".utf8)
        body += Array(Newlines.normalized(text).utf8)
      case .file(let file):
        let type = file.type.isEmpty ? "application/octet-stream" : file.type
        body += Array(
          "Content-Disposition: form-data; name=\"\(name)\"; filename=\"\(Self.escaped(file.name))\"\r\n"
            .utf8)
        body += Array("Content-Type: \(type)\r\n\r\n".utf8)
        body += file.bytes
      }
      body += Array("\r\n".utf8)
    }
    body += Array("--\(boundary)--\r\n".utf8)
    self.boundary = boundary
    self.body = body
  }

  /// LF, CR, and `"` as `%0A`, `%0D`, and `%22`. By scalar, since a
  /// `Character` holds CR LF as one.
  static func escaped(_ text: String) -> String {
    var result = ""
    for scalar in text.unicodeScalars {
      switch scalar {
      case "\n": result += "%0A"
      case "\r": result += "%0D"
      case "\"": result += "%22"
      default: result.unicodeScalars.append(scalar)
      }
    }
    return result
  }

  /// A boundary no form content is likely to hold: a fixed prefix and
  /// random letters and digits.
  static func newBoundary() -> String {
    let characters = Array("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")
    let random = (0..<16).map { _ in characters.randomElement() ?? "x" }
    return "----formdata-" + String(random)
  }
}
