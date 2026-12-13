import libzstd

/// Decodes Zstandard data (RFC 8878) with the reference library, a piece at a time. Frames
/// that follow one another decode one after another, and skippable frames decode to nothing.
///
/// https://www.rfc-editor.org/rfc/rfc8878
public final class ZstandardDecoder {
  /// RFC 8878 section 3.1.1.1.2 recommends that decoders accept windows up to 8 MB, and
  /// Content-Encoding `zstd` (RFC 8878 section 7.2) limits a window to that.
  public static let recommendedMaximumWindowSize = 8 * 1024 * 1024

  private let context: OpaquePointer
  private var hasInput = false
  /// Whether the input so far ends where a frame ends.
  private var isAtFrameEnd = true

  /// - Parameter maximumWindowSize: the largest window a frame may ask for, in bytes, at
  ///   least 1 KiB; it is rounded down to a power of two.
  public init(maximumWindowSize: Int = recommendedMaximumWindowSize) throws(ZstandardError) {
    precondition(maximumWindowSize >= 1024, "a Zstandard window is at least 1 KiB")
    guard let context = ZSTD_createDCtx() else {
      throw .corrupt("could not create a decoder")
    }
    self.context = context
    let windowLog = Int32(Int.bitWidth - maximumWindowSize.leadingZeroBitCount - 1)
    let result = ZSTD_DCtx_setParameter(context, ZSTD_d_windowLogMax, windowLog)
    if ZSTD_isError(result) != 0 { throw Self.error(for: result) }
  }

  deinit {
    ZSTD_freeDCtx(context)
  }

  /// Decodes all of `bytes` as one body.
  ///
  /// - Throws: when the data is not Zstandard, ends inside a frame, or a frame's window is
  ///   larger than `maximumWindowSize`. No bytes are no frames, and decode to nothing.
  public static func decompress(
    _ bytes: [UInt8],
    maximumWindowSize: Int = recommendedMaximumWindowSize
  ) throws(ZstandardError) -> [UInt8] {
    let decoder = try ZstandardDecoder(maximumWindowSize: maximumWindowSize)
    let output = try decoder.decode(bytes)
    try decoder.finish()
    return output
  }

  /// What `bytes` decode to, given everything before them.
  public func decode(_ bytes: [UInt8]) throws(ZstandardError) -> [UInt8] {
    // Each call flushes all it can, so no input has nothing to give, and calling the library
    // with none after a frame's end would begin reading a next frame's header.
    guard !bytes.isEmpty else { return [] }
    hasInput = true
    var output: [UInt8] = []
    var chunk = [UInt8](repeating: 0, count: ZSTD_DStreamOutSize())
    let result = bytes.withUnsafeBytes { input in
      var inBuffer = ZSTD_inBuffer(src: input.baseAddress, size: input.count, pos: 0)
      while true {
        let (result, produced) = decodeStep(&inBuffer, into: &chunk)
        if ZSTD_isError(result) != 0 { return result }
        output += chunk[..<produced]
        isAtFrameEnd = result == 0
        // A full chunk may leave more to flush, unless the frame just ended: calling again
        // with no input would start reading the next frame's header.
        let isFlushed = produced < chunk.count || isAtFrameEnd
        if inBuffer.pos == inBuffer.size, isFlushed { return result }
      }
    }
    if ZSTD_isError(result) != 0 { throw Self.error(for: result) }
    return output
  }

  /// Checks that the data did not end inside a frame, once it has all been decoded.
  public func finish() throws(ZstandardError) {
    if hasInput, !isAtFrameEnd { throw .truncated }
  }

  /// One call to the library: what it returned, and how many bytes of `chunk` it filled.
  private func decodeStep(
    _ input: inout ZSTD_inBuffer,
    into chunk: inout [UInt8]
  ) -> (result: Int, produced: Int) {
    chunk.withUnsafeMutableBytes { output in
      var outBuffer = ZSTD_outBuffer(dst: output.baseAddress, size: output.count, pos: 0)
      let result = ZSTD_decompressStream(context, &outBuffer, &input)
      return (result, outBuffer.pos)
    }
  }

  private static func error(for result: Int) -> ZstandardError {
    if ZSTD_getErrorCode(result) == ZSTD_error_frameParameter_windowTooLarge {
      return .windowTooLarge
    }
    return .corrupt(String(cString: ZSTD_getErrorName(result)))
  }
}
