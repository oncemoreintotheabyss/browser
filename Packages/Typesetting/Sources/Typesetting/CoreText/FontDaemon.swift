import Synchronization

/// The system's font daemon, asked one question at a time.
///
/// CoreText answers some calls by sending a message to the font daemon and
/// waiting for the reply: `CTFontDescriptorCreateMatchingFontDescriptors`
/// and `CTFontCreateWithName` among them. With several of those in flight
/// at once from one process, the replies sometimes never come and every
/// caller waits forever while the daemon sits idle (seen on macOS 27.2 and
/// 27.3). Every such call in this package goes through here, and so does
/// every such call in any other package: there is one lock per process.
public enum FontDaemon {
  private static let lock = Mutex(())

  /// The answer to a question that reaches the font daemon, asked while no
  /// other question from this process is in flight.
  public static func ask<Answer>(_ question: () -> Answer) -> Answer {
    lock.withLock { _ in question() }
  }
}
