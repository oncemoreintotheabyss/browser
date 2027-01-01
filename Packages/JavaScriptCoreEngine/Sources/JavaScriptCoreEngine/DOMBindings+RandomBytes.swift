/// The native function behind `crypto.getRandomValues()` and `crypto.randomUUID()`: bytes of
/// the system's generator, which is cryptographically secure on Apple's platforms, as a byte
/// string, one code point per byte.
///
/// https://w3c.github.io/webcrypto/#crypto-interface
extension DOMBindings {
  func installRandomByteFunctions() {
    // `randomBytes(count)`: that many random bytes.
    define("randomBytes") { arguments in
      let bytes = (0..<arguments.integer(0)).map { _ in UInt8.random(in: .min ... .max) }
      return .string(ByteString.string(of: bytes))
    }
  }
}
