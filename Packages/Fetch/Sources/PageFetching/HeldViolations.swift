import Fetch
import ScriptEngineInterface
import Synchronization
import WebSecurity

/// Keeps the violations of a synchronous request until it is answered: the main thread, where
/// they are reported, is blocked until then, and a fetch that waited for it would never end.
final class HeldViolations: CSPViolationReporter {
  private let held = Mutex<[CSPViolation]>([])

  func report(_ violation: CSPViolation) async {
    held.withLock { $0.append(violation) }
  }

  /// The violations held, as a document reports them.
  var violations: [SecurityPolicyViolation] {
    held.withLock { $0 }.map(SecurityPolicyViolation.init)
  }
}
