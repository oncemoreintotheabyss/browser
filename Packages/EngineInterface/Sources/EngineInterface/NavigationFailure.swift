public import Foundation

/// Why a navigation did not end with content on screen.
///
/// Engines translate their own errors into this value so the app can explain
/// a failure, and offer to retry it, without knowing which engine it came from.
public struct NavigationFailure: Equatable, Sendable {
  /// The kinds of failure the app tells apart. Anything an engine cannot place
  /// in a more specific case is ``other``.
  public enum Reason: Equatable, Sendable {
    /// The navigation was stopped before it finished, by the person or by a
    /// newer navigation. Not something to show as an error.
    case cancelled

    /// The host was found but refused or dropped the connection.
    case cannotConnectToHost

    /// No host with that name could be found.
    case cannotFindHost

    /// The device has no network connection.
    case noNetwork

    /// Anything else. ``NavigationFailure/description`` says what.
    case other

    /// The host did not answer in time.
    case timedOut

    /// A secure connection could not be made: a bad or untrusted certificate,
    /// or a failed handshake.
    case tlsFailure
  }

  /// The kind of failure.
  public let reason: Reason

  /// The URL that failed to load, when the engine knows it. Loading it again
  /// is how the app retries.
  public let url: URL?

  /// The engine's own description of what went wrong, for display. May be
  /// empty.
  public let description: String

  public init(reason: Reason, url: URL?, description: String) {
    self.reason = reason
    self.url = url
    self.description = description
  }
}
