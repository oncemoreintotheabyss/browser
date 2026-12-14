import Testing

@testable import Fetch

/// The fake QUIC connection the HTTP/3 tests run on.
@Suite struct HTTP3TestSessionTests {
  /// A stream handed to a client already waiting is not handed out again (#1422): served
  /// twice, its two readers would wait on it at once, and one would wait forever.
  @Test func aServerStreamIsAcceptedOnce() async {
    let session = HTTP3TestSession()
    let waiting = Task { await session.acceptUnidirectionalStream() }
    for _ in 0..<1_000 where session.state.withLock({ $0.acceptWaiter == nil }) {
      await Task.yield()
    }
    let stream = session.openServerStream([0x00])
    #expect(await waiting.value?.id == stream.id)
    session.close(code: 0)
    #expect(await session.acceptUnidirectionalStream() == nil)
  }
}
