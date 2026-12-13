import Compression
import Zstandard

/// Decodes one content coding, a piece at a time (RFC 9110 section 8.4.1). gzip's header and
/// zlib's two-byte header are read here, and the DEFLATE data after them is handed to the
/// `Compression` framework. What comes after the compressed data (gzip's and zlib's checksum
/// and length, or another gzip member) is ignored, as browsers do. `zstd` goes to the
/// `Zstandard` package, whose window limit is RFC 8878 section 7.2's 8 MB.
///
/// https://www.rfc-editor.org/rfc/rfc9110#section-8.4.1
final class ContentDecoder {
  private let coding: ContentCoding
  /// Bytes before the compressed data starts, while its header is incomplete.
  private var header: [UInt8] = []
  private var decoder: CompressionDecoder?
  private var zstandard: ZstandardDecoder?
  private var hasInput = false

  init(_ coding: ContentCoding) throws(ContentDecodingFailure) {
    self.coding = coding
    if coding == .brotli { decoder = try CompressionDecoder(COMPRESSION_BROTLI, name: "br") }
    if coding == .zstd {
      zstandard = try Self.zstandard { () throws(ZstandardError) in try ZstandardDecoder() }
    }
  }

  /// What `bytes` decode to, given everything before them.
  func decode(_ bytes: [UInt8]) throws(ContentDecodingFailure) -> [UInt8] {
    if !bytes.isEmpty { hasInput = true }
    if let zstandard {
      return try Self.zstandard { () throws(ZstandardError) in try zstandard.decode(bytes) }
    }
    if let decoder { return try decoder.decode(bytes).output }
    header += bytes
    guard let start = try compressedDataStart() else { return [] }
    let decoder = try CompressionDecoder(COMPRESSION_ZLIB, name: name)
    self.decoder = decoder
    let rest = header[start...]
    header = []
    return try decoder.decode(rest).output
  }

  /// What the decoder still holds, once the body has ended.
  ///
  /// - Throws: when the compressed data ended early. An empty body is no data, not an error.
  func finish() throws(ContentDecodingFailure) -> [UInt8] {
    guard hasInput else { return [] }
    if let zstandard {
      try Self.zstandard { () throws(ZstandardError) in try zstandard.finish() }
      return []
    }
    guard let decoder else { throw ContentDecodingFailure("the \(name) data ends too soon") }
    let output = try decoder.decode([], isFinal: true).output
    guard decoder.isFinished else { throw ContentDecodingFailure("the \(name) data ends too soon") }
    return output
  }

  private var name: String {
    switch coding {
    case .brotli: "br"
    case .deflate: "deflate"
    case .gzip: "gzip"
    case .zstd: "zstd"
    }
  }

  /// Where the DEFLATE data starts in `header`, or `nil` before enough of it has arrived.
  private func compressedDataStart() throws(ContentDecodingFailure) -> Int? {
    switch coding {
    case .gzip: return try GzipHeader.length(of: header)
    case .deflate: return try zlibHeaderLength()
    case .brotli, .zstd: return 0
    }
  }

  /// Runs a call into `Zstandard`, its error described as a decoding failure.
  private static func zstandard<Result>(
    _ body: () throws(ZstandardError) -> Result
  ) throws(ContentDecodingFailure) -> Result {
    do {
      return try body()
    } catch {
      switch error {
      case .corrupt(let reason): throw ContentDecodingFailure("the zstd data is corrupt: \(reason)")
      case .truncated: throw ContentDecodingFailure("the zstd data ends too soon")
      case .windowTooLarge: throw ContentDecodingFailure("the zstd window is larger than 8 MB")
      }
    }
  }

  /// `deflate` is the zlib format (RFC 1950): a two-byte header, then DEFLATE. Some servers
  /// send raw DEFLATE instead, which browsers accept, so data without a zlib header is taken
  /// as raw.
  ///
  /// https://www.rfc-editor.org/rfc/rfc1950#section-2.2
  private func zlibHeaderLength() throws(ContentDecodingFailure) -> Int? {
    guard header.count >= 2 else { return nil }
    let method = header[0]
    let flags = header[1]
    let isZlib = method & 0x0F == 8 && method >> 4 <= 7 && (Int(method) << 8 | Int(flags)) % 31 == 0
    guard isZlib else { return 0 }
    // FDICT: a preset dictionary, which HTTP never has.
    if flags & 0x20 != 0 { throw ContentDecodingFailure("the deflate data needs a dictionary") }
    return 2
  }
}
