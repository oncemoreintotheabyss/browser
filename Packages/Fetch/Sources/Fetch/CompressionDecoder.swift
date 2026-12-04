import Compression

/// Why a body could not be decoded from its content coding.
struct ContentDecodingFailure: Error, Sendable, Equatable, CustomStringConvertible {
  var description: String

  init(_ description: String) {
    self.description = description
  }
}

/// A `Compression` framework decoding stream, fed a piece at a time: raw DEFLATE or Brotli.
/// It stops at the end of the compressed data and says how many input bytes were after it.
final class CompressionDecoder {
  private let stream = UnsafeMutablePointer<compression_stream>.allocate(capacity: 1)
  private let name: String
  private(set) var isFinished = false
  /// Whether `compression_stream_init` succeeded, so `deinit`, which runs even when `init`
  /// throws, destroys only a stream that was set up.
  private var isStreamInitialized = false

  init(_ algorithm: compression_algorithm, name: String) throws(ContentDecodingFailure) {
    self.name = name
    guard
      compression_stream_init(stream, COMPRESSION_STREAM_DECODE, algorithm)
        == COMPRESSION_STATUS_OK
    else {
      throw ContentDecodingFailure("could not start a \(name) decoder")
    }
    isStreamInitialized = true
  }

  deinit {
    if isStreamInitialized { compression_stream_destroy(stream) }
    stream.deallocate()
  }

  /// Decodes `input`, returning what it decodes to and how many of its bytes come after the
  /// end of the compressed data (0 until the end is reached). `isFinal` says no more input
  /// will come, so the decoder hands over everything it holds.
  func decode(_ input: some Collection<UInt8>, isFinal: Bool = false) throws(ContentDecodingFailure)
    -> (output: [UInt8], unusedCount: Int)
  {
    guard !isFinished else { return ([], input.count) }
    let bytes = Array(input)
    var output: [UInt8] = []
    var outputBuffer = [UInt8](repeating: 0, count: 65_536)
    var remaining = bytes.count
    var status = COMPRESSION_STATUS_OK
    let flags = isFinal ? Int32(COMPRESSION_STREAM_FINALIZE.rawValue) : 0
    bytes.withUnsafeBufferPointer { source in
      outputBuffer.withUnsafeMutableBufferPointer { destination in
        // An empty input has no address; the decoder reads none of it.
        stream.pointee.src_ptr = source.baseAddress ?? UnsafePointer(destination.baseAddress!)
        stream.pointee.src_size = source.count
        repeat {
          stream.pointee.dst_ptr = destination.baseAddress!
          stream.pointee.dst_size = destination.count
          status = compression_stream_process(stream, flags)
          output += destination.prefix(destination.count - stream.pointee.dst_size)
        } while status == COMPRESSION_STATUS_OK
          && (stream.pointee.src_size > 0 || stream.pointee.dst_size == 0)
        remaining = stream.pointee.src_size
      }
    }
    if status == COMPRESSION_STATUS_ERROR {
      throw ContentDecodingFailure("the \(name) data is corrupt")
    }
    if status == COMPRESSION_STATUS_END {
      isFinished = true
      return (output, remaining)
    }
    return (output, 0)
  }
}
