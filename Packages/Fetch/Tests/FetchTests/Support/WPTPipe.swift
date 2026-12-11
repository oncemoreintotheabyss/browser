@testable import Fetch

/// The one wptserve pipe the ported tests use on a static file, `pipe=header(name,value)`,
/// which adds a header to the response. Several are separated by `|`.
enum WPTPipe {
  static func apply(_ query: String, to response: inout Response) {
    let parameters = WPTRedirect.queryParameters(query)
    guard let pipe = parameters.first(where: { $0.name == "pipe" })?.value else { return }
    for step in pipe.split(separator: "|") where step.hasPrefix("header(") && step.hasSuffix(")") {
      let arguments = step.dropFirst("header(".count).dropLast()
      let parts = arguments.split(separator: ",", maxSplits: 1).map(String.init)
      guard parts.count == 2 else { continue }
      response.headerList.append(name: parts[0], value: parts[1])
    }
  }
}
