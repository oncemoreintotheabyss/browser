import DOM
import ScriptEngineInterface

/// The elements' [[CryptographicNonce]] slots, which `Bindings/HTMLOrSVGElement.js` keeps, as
/// the page reads them for its Content Security Policy checks. The bindings are their host's
/// `cryptographicNonces` once installed.
extension DOMBindings: CryptographicNonces {
  /// The slot of `element`, or nil when a script never reached it, so no change could have
  /// set its slot. Neither side reads the tree, so the page may ask while the parser holds it.
  func cryptographicNonce(of element: NodeID) -> String? {
    guard let handle = existingHandle(for: element),
      let nonce = shared.invokeMethod("cryptographicNonce", withArguments: [handle]),
      nonce.isString
    else { return nil }
    return nonce.toString()
  }
}
