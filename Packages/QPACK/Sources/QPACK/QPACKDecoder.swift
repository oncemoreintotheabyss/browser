import HPACK

/// Decodes field sections, keeping the dynamic table the peer's encoder builds on its encoder
/// stream (RFC 9204 section 2.2). A field section that refers to entries not yet inserted is
/// blocked until they are, up to `maximumBlockedStreams` at once; the decoder-stream
/// instructions this end must send (section acknowledgments, insert count increments, stream
/// cancellations) are collected for `takeDecoderStreamInstructions()`.
///
/// https://www.rfc-editor.org/rfc/rfc9204#section-2.2
public struct QPACKDecoder: Sendable {
  /// SETTINGS_QPACK_BLOCKED_STREAMS that this end sent.
  public let maximumBlockedStreams: Int
  private var table: QPACKDynamicTable
  private var encoderStream: [UInt8] = []
  private var blocked: [Blocked] = []
  private var instructions: [UInt8] = []
  /// The insert count the encoder knows this end has received (section 2.1.4).
  private var knownReceivedCount = 0

  private struct Blocked: Sendable {
    var streamID: UInt64
    var block: [UInt8]
    var section: QPACKFieldSection
  }

  /// `maximumTableCapacity` is SETTINGS_QPACK_MAX_TABLE_CAPACITY that this end sent.
  public init(maximumTableCapacity: Int = 0, maximumBlockedStreams: Int = 0) {
    table = QPACKDynamicTable(maximumCapacity: maximumTableCapacity)
    self.maximumBlockedStreams = maximumBlockedStreams
  }

  /// How many entries have been inserted into the dynamic table.
  public var insertCount: Int { table.insertCount }

  /// Decodes a whole field section from a request or push stream, or returns nil when it is
  /// blocked; it is then among what `receiveEncoderStream(_:)` returns once it can be decoded.
  public mutating func decode(_ block: [UInt8], streamID: UInt64) throws(QPACKError)
    -> [HPACKHeaderField]?
  {
    do throws(QPACKFailure) {
      let section = try QPACKFieldSection(block, table: table)
      guard section.requiredInsertCount <= table.insertCount else {
        guard blocked.count < maximumBlockedStreams else {
          throw .invalid("too many blocked streams")
        }
        blocked.append(Blocked(streamID: streamID, block: block, section: section))
        return nil
      }
      return try decoded(section, block, streamID: streamID)
    } catch {
      throw .decompressionFailed(Self.message(error))
    }
  }

  /// Carries out the instructions on the peer's encoder stream as they arrive, a piece at a
  /// time, and returns the blocked field sections they make decodable, in the order they came.
  public mutating func receiveEncoderStream(_ bytes: [UInt8]) throws(QPACKError)
    -> [QPACKDecodedSection]
  {
    encoderStream += bytes
    var index = 0
    do throws(QPACKFailure) {
      while index < encoderStream.count {
        var next = index
        do throws(QPACKFailure) {
          try instruction(encoderStream, at: &next)
        } catch .truncated {
          break
        }
        index = next
      }
    } catch {
      throw .encoderStreamError(Self.message(error))
    }
    encoderStream.removeFirst(index)
    if table.insertCount > knownReceivedCount {
      HPACKInteger.encode(
        table.insertCount - knownReceivedCount, prefixBits: 6, flags: 0x00, into: &instructions)
      knownReceivedCount = table.insertCount
    }
    return try unblock()
  }

  /// The decoder-stream instructions to send, cleared.
  public mutating func takeDecoderStreamInstructions() -> [UInt8] {
    defer { instructions = [] }
    return instructions
  }

  /// A stream this end reset or stopped reading before its field section was decoded: a
  /// blocked section is dropped, and the encoder is told (section 4.4.2).
  public mutating func cancel(streamID: UInt64) {
    blocked.removeAll { $0.streamID == streamID }
    HPACKInteger.encode(Int(streamID), prefixBits: 6, flags: 0x40, into: &instructions)
  }

  private mutating func unblock() throws(QPACKError) -> [QPACKDecodedSection] {
    var decodedSections: [QPACKDecodedSection] = []
    let ready = blocked.filter { $0.section.requiredInsertCount <= table.insertCount }
    blocked.removeAll { $0.section.requiredInsertCount <= table.insertCount }
    for item in ready {
      do throws(QPACKFailure) {
        let fields = try decoded(item.section, item.block, streamID: item.streamID)
        decodedSections.append(QPACKDecodedSection(streamID: item.streamID, fields: fields))
      } catch {
        throw .decompressionFailed(Self.message(error))
      }
    }
    return decodedSections
  }

  /// Decodes the field lines and acknowledges a section that used the dynamic table.
  private mutating func decoded(_ section: QPACKFieldSection, _ block: [UInt8], streamID: UInt64)
    throws(QPACKFailure) -> [HPACKHeaderField]
  {
    let fields = try section.fields(block, table: table)
    if section.requiredInsertCount > 0 {
      HPACKInteger.encode(Int(streamID), prefixBits: 7, flags: 0x80, into: &instructions)
      knownReceivedCount = max(knownReceivedCount, section.requiredInsertCount)
    }
    return fields
  }

  /// One encoder instruction (section 4.3).
  private mutating func instruction(_ bytes: [UInt8], at index: inout Int) throws(QPACKFailure) {
    let octet = bytes[index]
    switch octet {
    case 0x80...:
      let position = try QPACKPrimitives.integer(bytes, at: &index, prefixBits: 6)
      let name =
        octet & 0x40 != 0
        ? try QPACKStaticTable.field(at: position).name
        : try table.field(absolute: table.insertCount - 1 - position).name
      let value = try QPACKPrimitives.string(bytes, at: &index, prefixBits: 7)
      try table.insert(HPACKHeaderField(name: name, value: value))
    case 0x40...:
      let name = try QPACKPrimitives.string(bytes, at: &index, prefixBits: 5)
      let value = try QPACKPrimitives.string(bytes, at: &index, prefixBits: 7)
      try table.insert(HPACKHeaderField(name: name, value: value))
    case 0x20...:
      try table.setCapacity(QPACKPrimitives.integer(bytes, at: &index, prefixBits: 5))
    default:
      let position = try QPACKPrimitives.integer(bytes, at: &index, prefixBits: 5)
      try table.insert(table.field(absolute: table.insertCount - 1 - position))
    }
  }

  private static func message(_ failure: QPACKFailure) -> String {
    switch failure {
    case .truncated: "the field section ends early"
    case .invalid(let message): message
    }
  }
}

/// A field section that was blocked and is now decoded.
public struct QPACKDecodedSection: Sendable, Hashable {
  public var streamID: UInt64
  public var fields: [HPACKHeaderField]

  public init(streamID: UInt64, fields: [HPACKHeaderField]) {
    self.streamID = streamID
    self.fields = fields
  }
}
