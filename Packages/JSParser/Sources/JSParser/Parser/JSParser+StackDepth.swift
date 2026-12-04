import Darwin

/// The guard against running out of stack.
///
/// The parser is recursive descent, so source text nested deeply enough would overflow the stack of
/// whatever thread it runs on. Instead of counting levels against a guessed limit, the parser
/// measures the stack it actually has, and reports an error when little of it is left.
extension JSParser {
  /// How much stack must remain. It has to hold everything the parser pushes between two checks, in
  /// a debug build, plus what an error needs on its way out.
  private static let stackReserve: UInt = 192 * 1024

  /// The lowest stack address the parser may reach on the current thread.
  static func stackLimitAddress() -> UInt {
    let thread = pthread_self()
    let highestAddress = UInt(bitPattern: pthread_get_stackaddr_np(thread))
    let size = UInt(pthread_get_stacksize_np(thread))
    return highestAddress - size + min(stackReserve, size / 2)
  }

  /// Called wherever the grammar recurses: statements, unary expressions, and binding patterns.
  ///
  /// - Throws: if the source is nested too deeply for the stack that is left.
  func checkStackDepth() throws(JSSyntaxError) {
    var marker: UInt8 = 0
    let address = withUnsafeMutablePointer(to: &marker) { UInt(bitPattern: $0) }
    if address < stackLimitAddress {
      throw JSSyntaxError(
        message: "The source is nested too deeply", utf8Offset: startOffset, isResourceLimit: true)
    }
  }
}
