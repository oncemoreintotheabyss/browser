public import Foundation
public import Observation

/// A proxy asking for a user name and password, as the sign-in sheet shows
/// it.
public struct SignInRequest: Sendable, Hashable, Identifiable {
  public let id = UUID()
  public var host: String
  public var port: Int
  /// The protection space the proxy named, if it did.
  public var realm: String?
  /// The user name to fill in: one the proxy just refused, or empty.
  public var userName: String

  /// Whether the proxy refused the last user name and password.
  public var isRetry: Bool { !userName.isEmpty }

  public init(host: String, port: Int, realm: String?, userName: String) {
    self.host = host
    self.port = port
    self.realm = realm
    self.userName = userName
  }
}

/// What the user typed into the sign-in sheet, and whether to save it.
public struct SignInAnswer: Sendable, Hashable {
  public var userName: String
  public var password: String
  public var save: Bool

  public init(userName: String, password: String, save: Bool) {
    self.userName = userName
    self.password = password
    self.save = save
  }
}

/// The sign-ins proxies ask for, shown one at a time in the browser window
/// in front. Whoever asks waits for the user's answer; the app hands
/// ``ask(_:)`` to the engine's proxy credential provider.
@MainActor
@Observable
public final class SignInPrompts {
  private struct Waiting {
    var request: SignInRequest
    var continuation: CheckedContinuation<SignInAnswer?, Never>
  }

  /// The sign-in being shown, if any.
  public private(set) var current: SignInRequest?
  @ObservationIgnored private var currentContinuation: CheckedContinuation<SignInAnswer?, Never>?
  @ObservationIgnored private var waiting: [Waiting] = []

  public init() {}

  /// How many sign-ins wait behind the one shown.
  var waitingCount: Int { waiting.count }

  /// Shows `request` once those before it are answered, and returns the
  /// user's answer, or nil when they cancel.
  public func ask(_ request: SignInRequest) async -> SignInAnswer? {
    await withCheckedContinuation { continuation in
      waiting.append(Waiting(request: request, continuation: continuation))
      showNext()
    }
  }

  /// Answers the sign-in shown, nil for Cancel, and shows the next.
  func answer(_ answer: SignInAnswer?) {
    currentContinuation?.resume(returning: answer)
    currentContinuation = nil
    current = nil
    showNext()
  }

  private func showNext() {
    guard current == nil, !waiting.isEmpty else { return }
    let next = waiting.removeFirst()
    current = next.request
    currentContinuation = next.continuation
  }
}
