/// The inline checks HTML runs (section 4.2.3) and the string-compilation checks JavaScript
/// and WebAssembly run (sections 4.4 and 4.5).
extension CSPList {
  /// Should the element's inline behavior of `type` be blocked by Content Security Policy?
  /// HTML calls this when preparing a `<script>`, updating a `<style>`, and for event handler
  /// and `style` attributes. `source` is the script, style, or attribute value.
  ///
  /// https://w3c.github.io/webappsec-csp/#should-block-inline
  public func shouldBlockInline(
    _ element: CSPInlineElement,
    type: CSPInlineType,
    source: String
  ) -> CSPCheckResult {
    inlineCheck(element, type: type, source: source)
  }

  /// Every directive's inline check, for an element or (for a `javascript:` URL) none.
  func inlineCheck(_ element: CSPInlineElement?, type: CSPInlineType, source: String)
    -> CSPCheckResult
  {
    let effective = CSPEffectiveDirective.forInline(type)
    var result = CSPCheckResult.allowed
    for policy in policies {
      for directive in policy.directives
      where CSPEffectiveDirective.shouldExecute(effective, directive.name, in: policy)
        && !CSPElementMatching.matches(element, directive.sourceList, type, source: source)
      {
        let sample = CSPViolation.sample(of: source, for: directive)
        result.add(
          CSPViolation(
            policy: policy, effectiveDirective: effective, resource: .inline, sample: sample)
        )
      }
    }
    return result
  }

  /// EnsureCSPDoesNotBlockStringCompilation, from its loop over the policies: `eval()` and
  /// `Function()` are blocked by a `script-src` (or else `default-src`) without
  /// `'unsafe-eval'`, or `'trusted-types-eval'` where an enforced policy requires trusted
  /// types. `source` is the code to compile, for the sample, once the Trusted Types API has
  /// made it compliant.
  ///
  /// https://w3c.github.io/webappsec-csp/#can-compile-strings
  public func shouldBlockStringCompilation(source: String) -> CSPCheckResult {
    let requiresTrustedTypes = requiresTrustedTypes(includingReportOnly: false)
    var result = CSPCheckResult.allowed
    for policy in policies {
      guard let directive = Self.scriptDirective(policy), !directive.contains(.unsafeEval),
        !(requiresTrustedTypes && directive.contains(.trustedTypesEval))
      else { continue }

      let sample = CSPViolation.sample(of: source, for: directive)
      result.add(
        CSPViolation(
          policy: policy, effectiveDirective: "script-src", resource: .eval, sample: sample)
      )
    }
    return result
  }

  /// EnsureCSPDoesNotBlockWasmByteCompilation: blocked by a `script-src` (or else
  /// `default-src`) with neither `'unsafe-eval'` nor `'wasm-unsafe-eval'`.
  ///
  /// https://w3c.github.io/webappsec-csp/#can-compile-wasm-bytes
  public func shouldBlockWasmCompilation() -> CSPCheckResult {
    var result = CSPCheckResult.allowed
    for policy in policies {
      guard let directive = Self.scriptDirective(policy),
        !directive.contains(.unsafeEval), !directive.contains(.wasmUnsafeEval)
      else { continue }

      result.add(
        CSPViolation(policy: policy, effectiveDirective: "script-src", resource: .wasmEval))
    }
    return result
  }

  /// `script-src` if the policy has it, otherwise `default-src`.
  private static func scriptDirective(_ policy: ContentSecurityPolicy) -> CSPDirective? {
    policy.directive(named: "script-src") ?? policy.directive(named: "default-src")
  }
}
