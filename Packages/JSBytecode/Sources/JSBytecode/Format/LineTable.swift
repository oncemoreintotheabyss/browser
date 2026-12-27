/// A line and column in the source, both counted from 1. The column counts
/// UTF-16 code units, as JavaScript's own positions do.
public struct SourceLocation: Hashable, Sendable, CustomStringConvertible {
  public var line: UInt32
  public var column: UInt32

  public init(line: UInt32, column: UInt32) {
    self.line = line
    self.column = column
  }

  public var description: String { "\(line):\(column)" }
}

/// Which source location each instruction came from: entries in increasing
/// instruction order, each covering the instructions up to the next.
public struct LineTable: Hashable, Sendable {
  public struct Entry: Hashable, Sendable {
    public var instruction: UInt32
    public var location: SourceLocation
  }

  public private(set) var entries: [Entry] = []

  public init() {}

  /// Records that instructions from `instruction` on come from `location`.
  public mutating func add(instruction: UInt32, location: SourceLocation) {
    if let last = entries.last {
      if last.location == location { return }
      if last.instruction == instruction {
        entries[entries.count - 1].location = location
        return
      }
    }
    entries.append(Entry(instruction: instruction, location: location))
  }

  /// The location of the instruction, or nil before the first entry.
  public func location(of instruction: UInt32) -> SourceLocation? {
    var low = 0
    var high = entries.count
    while low < high {
      let middle = (low + high) / 2
      if entries[middle].instruction <= instruction {
        low = middle + 1
      } else {
        high = middle
      }
    }
    return low == 0 ? nil : entries[low - 1].location
  }
}

/// Turns UTF-8 offsets, which the syntax tree records, into lines and
/// columns. Line terminators are those of ECMA-262 section 12.3: LF, CR (a
/// CR LF pair is one), LS, and PS.
public struct SourceLines: Sendable {
  /// The UTF-8 offset where each line starts.
  private var lineStarts: [Int] = [0]
  /// The UTF-16 offset where each line starts.
  private var lineStartsUTF16: [Int] = []
  private let utf8: [UInt8]

  public init(_ source: String) {
    utf8 = Array(source.utf8)
    var offset = 0
    while offset < utf8.count {
      let byte = utf8[offset]
      if byte == 0x0A {
        lineStarts.append(offset + 1)
      } else if byte == 0x0D {
        if offset + 1 < utf8.count, utf8[offset + 1] == 0x0A { offset += 1 }
        lineStarts.append(offset + 1)
      } else if byte == 0xE2, offset + 2 < utf8.count, utf8[offset + 1] == 0x80,
        utf8[offset + 2] == 0xA8 || utf8[offset + 2] == 0xA9
      {
        offset += 2
        lineStarts.append(offset + 1)
      }
      offset += 1
    }
    lineStartsUTF16 = Self.utf16Starts(of: lineStarts, in: utf8)
  }

  /// The line and UTF-16 column of a UTF-8 offset.
  public func location(of offset: Int) -> SourceLocation {
    var low = 0
    var high = lineStarts.count
    while low < high {
      let middle = (low + high) / 2
      if lineStarts[middle] <= offset { low = middle + 1 } else { high = middle }
    }
    let lineStart = lineStarts[max(low - 1, 0)]
    var column = 1
    var position = lineStart
    while position < min(offset, utf8.count) {
      let byte = utf8[position]
      if byte & 0xC0 != 0x80 { column += byte >= 0xF0 ? 2 : 1 }
      position += 1
    }
    return SourceLocation(line: UInt32(low), column: UInt32(column))
  }

  /// The UTF-16 offset of a UTF-8 offset.
  public func utf16Offset(of offset: Int) -> Int {
    let location = location(of: offset)
    return lineStartsUTF16[Int(location.line) - 1] + Int(location.column) - 1
  }

  /// The UTF-16 offset where each line starts.
  private static func utf16Starts(of lineStarts: [Int], in utf8: [UInt8]) -> [Int] {
    var starts: [Int] = []
    var units = 0
    var position = 0
    for lineStart in lineStarts {
      while position < lineStart {
        let byte = utf8[position]
        if byte & 0xC0 != 0x80 { units += byte >= 0xF0 ? 2 : 1 }
        position += 1
      }
      starts.append(units)
    }
    return starts
  }

  /// Up to `count` bytes of the source's UTF-8 from `offset`.
  func bytes(from offset: Int, count: Int) -> ArraySlice<UInt8> {
    utf8[min(offset, utf8.count)..<min(offset + count, utf8.count)]
  }
}
