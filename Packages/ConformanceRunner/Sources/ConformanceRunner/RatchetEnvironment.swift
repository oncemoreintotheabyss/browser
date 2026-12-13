import Foundation

/// The switches every ratchet shares, read from the environment.
///
/// - `CONFORMANCE_RATCHET=tighten` drops the cases that no longer fail from the expected-failure
///   lists; `CONFORMANCE_RATCHET=record` rewrites the lists from the current failures, so they
///   may grow. Check the diff either way.
/// - `CI` (set to anything but `false` or `0`, as CI services set it) makes a skip without a
///   reason a problem rather than a warning.
/// - `CONFORMANCE_REQUIRE_TEST_SERVER=1` turns a `needsTestServer` skip into an error: set it
///   where web-platform-tests' server is meant to be running, as CI will once it runs one.
/// - `CONFORMANCE_VERBOSE=1` prints every failure and error with its details.
public struct RatchetEnvironment: Sendable {
  public enum Mode: Sendable {
    /// Check the outcomes against the lists, which only shrink.
    case check
    /// Rewrite the lists from the current failures.
    case record
    /// Drop the cases that no longer fail from the lists.
    case tighten
  }

  public var mode: Mode
  public var isStrict: Bool
  public var isVerbose: Bool
  public var requiresTestServer: Bool

  public init(
    mode: Mode = .check, isStrict: Bool = false, isVerbose: Bool = false,
    requiresTestServer: Bool = false
  ) {
    self.mode = mode
    self.isStrict = isStrict
    self.isVerbose = isVerbose
    self.requiresTestServer = requiresTestServer
  }

  /// The switches as these variables set them.
  public init(variables: [String: String]) {
    let modes: [String: Mode] = ["record": .record, "tighten": .tighten]
    self.init(
      mode: variables["CONFORMANCE_RATCHET"].flatMap { modes[$0] } ?? .check,
      isStrict: Self.isOn(variables["CI"]),
      isVerbose: Self.isOn(variables["CONFORMANCE_VERBOSE"]),
      requiresTestServer: Self.isOn(variables["CONFORMANCE_REQUIRE_TEST_SERVER"])
    )
  }

  /// The switches of this process.
  public static var current: RatchetEnvironment {
    RatchetEnvironment(variables: ProcessInfo.processInfo.environment)
  }

  static func isOn(_ value: String?) -> Bool {
    guard let value, !value.isEmpty else { return false }
    return !["0", "false"].contains(value.lowercased())
  }
}
