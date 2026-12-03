/// Stands in for a decoder that has not been written yet: every byte is an
/// error. See the decision in `AGENT.md`. To be deleted when no encoding uses it.
struct PendingDecoder: ByteDecoder {
  mutating func handle(_ byte: UInt8?, restored: inout RestoredBytes) -> DecoderResult {
    byte == nil ? .finished : .error
  }
}
