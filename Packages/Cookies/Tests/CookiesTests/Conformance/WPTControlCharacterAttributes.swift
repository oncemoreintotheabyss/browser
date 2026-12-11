/// The thirteen cookies `cookies/attributes/attributes-ctl.sub.html` builds for one control
/// character, in its order, each with the words its test name puts between the character and
/// "is handled correctly". Where the character makes the line be rejected, the same line
/// without it would be stored: a later attribute of the same name overrides the one holding it.
enum WPTControlCharacterAttributes {
  /// `{{host}}`.
  static let host = "web-platform.test"
  static let path = "/cookies/attributes"

  static func cases(code: Int) -> [(cookie: String, subject: String)] {
    let ctl = WPTControlCharacterTests.character(code)
    let expires = "Expires=Fri, 01 Jan 2038 00:00:00 GMT"
    return [
      ("test\(code)domain=t; Domain=test\(ctl).co; Domain=\(host);", "in Domain attribute value"),
      ("test\(code)domain2=t; Domain=\(host)\(ctl);", "after Domain attribute value"),
      ("test\(code)path=t; Path=/te\(ctl)st; Path=\(path)", "in Path attribute value"),
      ("test\(code)path2=t; Path=\(path)\(ctl);", "after Path attribute value"),
      ("test\(code)maxage=t; Max-Age=10\(ctl)00; Max-Age=1000;", "in Max-Age attribute value"),
      ("test\(code)maxage2=t; Max-Age=1000\(ctl);", "after Max-Age attribute value"),
      (
        "test\(code)expires=t; Expires=Fri, 01 Jan 20\(ctl)38 00:00:00 GMT; \(expires);",
        "in Expires attribute value"
      ),
      ("test\(code)expires2=t; \(expires)\(ctl);", "after Expires attribute value"),
      ("test\(code)secure=t; Sec\(ctl)ure;", "in Secure attribute"),
      ("test\(code)secure2=t; Secure\(ctl);", "after Secure attribute"),
      ("test\(code)httponly=t; Http\(ctl)Only;", "in HttpOnly attribute"),
      ("test\(code)samesite=t; SameSite=La\(ctl)x; SameSite=Lax;", "in SameSite attribute value"),
      ("test\(code)samesite2=t; SameSite=Lax\(ctl);", "after SameSite attribute value"),
    ]
  }
}
