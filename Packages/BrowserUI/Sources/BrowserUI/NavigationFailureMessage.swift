import EngineInterface

/// The words that explain a failed navigation to the person looking at it.
struct NavigationFailureMessage {
  let failure: NavigationFailure

  /// A short statement of what went wrong.
  var headline: String {
    switch failure.reason {
    case .cancelled: "The Page Stopped Loading"
    case .cannotConnectToHost: "Can't Connect to the Server"
    case .cannotFindHost: "Can't Find the Server"
    case .noNetwork: "You're Not Connected to the Internet"
    case .other: "Can't Open the Page"
    case .timedOut: "The Server Took Too Long to Respond"
    case .tlsFailure: "Can't Establish a Secure Connection"
    }
  }

  /// A sentence or two on why, and what to try.
  var explanation: String {
    switch failure.reason {
    case .cancelled:
      "Loading was stopped before the page finished."
    case .cannotConnectToHost:
      "\(capitalizedServer) refused the connection or dropped it. It may be down; try again in a moment."
    case .cannotFindHost:
      "No server named \(quotedHost ?? "that") could be found. Check the address for typing mistakes."
    case .noNetwork:
      "Check your network connection, then try again."
    case .other:
      failure.description.isEmpty
        ? "Something went wrong while loading this page." : failure.description
    case .timedOut:
      "\(capitalizedServer) did not answer in time. It may be busy, or your connection may be slow."
    case .tlsFailure:
      "\(capitalizedServer) could not prove its identity, or the connection to it could not be secured."
        + " Your information would not be safe, so the page was not loaded."
    }
  }

  private var quotedHost: String? {
    guard let host = failure.url?.host(), !host.isEmpty else { return nil }

    return "“\(host)”"
  }

  private var capitalizedServer: String {
    quotedHost ?? "The server"
  }
}
