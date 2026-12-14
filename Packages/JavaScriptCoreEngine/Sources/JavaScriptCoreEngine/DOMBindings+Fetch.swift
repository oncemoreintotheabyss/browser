import JavaScriptCore
import ScriptEngineInterface

/// Native functions behind `fetch()`: `Bindings/Fetch.js` makes the request, the page's
/// ``ResourceFetching`` fetches it, and the answer goes back to the script's callback. A
/// header list crosses as one flat array of strings, name then value; a body as a byte
/// string, one code point per byte, as header values do.
///
/// https://fetch.spec.whatwg.org/#fetch-method
extension DOMBindings {
  func installFetchFunctions() {
    define("hasFetcher") { _ in .boolean(self.host.fetcher != nil) }
    // `fetch(fields, headers, body, answer)`: `fields` is the method, URL, mode, credentials,
    // cache, redirect, referrer, referrer policy, and integrity. `answer` gets the type,
    // status, status text, headers, body, and URL list, or nothing for a network error.
    define("fetch") { arguments in
      guard let fetcher = self.host.fetcher, arguments.values.count > 3 else { return .nothing }
      let answer = arguments.values[3]
      fetcher.fetch(Self.request(arguments)) { response in
        _ = answer.call(withArguments: response.map(Self.answerArguments) ?? [])
      }
      return .nothing
    }
  }

  private static func request(_ arguments: NativeArguments) -> ResourceRequest {
    let fields = arguments.strings(0)
    let field = { (index: Int) in index < fields.count ? fields[index] : "" }
    let flat = arguments.strings(1)
    let headers = stride(from: 0, to: flat.count - 1, by: 2).map {
      HeaderEntry(name: flat[$0], value: flat[$0 + 1])
    }
    return ResourceRequest(
      method: field(0), url: field(1), headers: headers,
      body: arguments.optionalString(2).map(bytes(of:)), mode: field(2), credentials: field(3),
      cache: field(4), redirect: field(5), referrer: field(6), referrerPolicy: field(7),
      integrity: field(8))
  }

  private static func answerArguments(_ response: ResourceResponse) -> [Any] {
    [
      response.type, response.status, response.statusText,
      response.headers.flatMap { [$0.name, $0.value] }, byteString(of: response.body),
      response.urlList,
    ]
  }

  private static func bytes(of byteString: String) -> [UInt8] {
    byteString.unicodeScalars.map { UInt8(truncatingIfNeeded: $0.value) }
  }

  private static func byteString(of bytes: [UInt8]) -> String {
    String(String.UnicodeScalarView(bytes.map { Unicode.Scalar($0) }))
  }
}
