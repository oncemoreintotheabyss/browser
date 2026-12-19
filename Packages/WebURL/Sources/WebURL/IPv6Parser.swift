import Infra

/// The IPv6 parser. https://url.spec.whatwg.org/#concept-ipv6-parser
///
/// The steps follow the standard one for one, including its pointer
/// arithmetic, so the two can be read side by side.
struct IPv6Parser: Sendable {
  /// Parses the text between the brackets of an IPv6 host, for example
  /// `2001:db8::1` or `::ffff:192.168.0.1`.
  func parse(_ input: String) -> WebURL.IPv6Address? {
    var state = State(input: Array(input.unicodeScalars))
    return state.parse()
  }

  private struct State {
    let input: [Unicode.Scalar]
    var address = [UInt16](repeating: 0, count: 8)
    var pieceIndex = 0
    var compress: Int?
    var pointer = 0

    init(input: [Unicode.Scalar]) {
      self.input = input
    }

    /// The code point at the pointer, or nil for the EOF code point.
    private var current: Unicode.Scalar? {
      pointer < input.count ? input[pointer] : nil
    }

    private var next: Unicode.Scalar? {
      pointer + 1 < input.count ? input[pointer + 1] : nil
    }

    mutating func parse() -> WebURL.IPv6Address? {
      if current == ":" {
        guard next == ":" else { return nil }
        pointer += 2
        pieceIndex += 1
        compress = pieceIndex
      }

      var isAtEnd = false
      while current != nil, !isAtEnd {
        guard pieceIndex != 8 else { return nil }
        if current == ":" {
          guard compress == nil else { return nil }
          pointer += 1
          pieceIndex += 1
          compress = pieceIndex
          continue
        }
        guard let endedWithIPv4 = parsePiece() else { return nil }
        isAtEnd = endedWithIPv4
      }

      guard expandCompression() else { return nil }
      return WebURL.IPv6Address(pieces: address)
    }

    /// Parses one hexadecimal piece and the colon after it, or hands over to
    /// the embedded IPv4 steps when the piece turns out to be dotted decimal.
    /// Returns nil on failure, and otherwise whether an IPv4 address ended the
    /// input.
    private mutating func parsePiece() -> Bool? {
      var value: UInt16 = 0
      var length = 0
      while length < 4, let digit = current, digit.isASCIIHexDigit {
        value = value * 0x10 + UInt16(ASCII.hexDigitValue(UInt8(digit.value)) ?? 0)
        pointer += 1
        length += 1
      }

      if current == "." {
        guard length != 0 else { return nil }
        pointer -= length
        return parseEmbeddedIPv4() ? true : nil
      }
      if current == ":" {
        pointer += 1
        guard current != nil else { return nil }
      } else if current != nil {
        return nil
      }
      address[pieceIndex] = value
      pieceIndex += 1
      return false
    }

    /// Moves the pieces after a `::` to the end of the address. Returns false
    /// when there is no `::` and fewer than eight pieces were given.
    private mutating func expandCompression() -> Bool {
      guard let compress else { return pieceIndex == 8 }
      var swaps = pieceIndex - compress
      pieceIndex = 7
      while pieceIndex != 0, swaps > 0 {
        address.swapAt(pieceIndex, compress + swaps - 1)
        pieceIndex -= 1
        swaps -= 1
      }
      return true
    }

    /// Parses a dotted-decimal IPv4 address into the current and the next
    /// piece. Returns false on failure.
    private mutating func parseEmbeddedIPv4() -> Bool {
      guard pieceIndex <= 6 else { return false }
      var numbersSeen = 0
      while current != nil {
        var ipv4Piece: UInt16?
        if numbersSeen > 0 {
          guard current == ".", numbersSeen < 4 else { return false }
          pointer += 1
        }
        guard let first = current, first.isASCIIDigit else { return false }
        while let digit = current, digit.isASCIIDigit {
          let number = UInt16(digit.value - 0x30)
          if let piece = ipv4Piece {
            guard piece != 0 else { return false }
            ipv4Piece = piece * 10 + number
          } else {
            ipv4Piece = number
          }
          guard let piece = ipv4Piece, piece <= 255 else { return false }
          pointer += 1
        }
        address[pieceIndex] = address[pieceIndex] * 0x100 + (ipv4Piece ?? 0)
        numbersSeen += 1
        if numbersSeen == 2 || numbersSeen == 4 {
          pieceIndex += 1
        }
      }
      return numbersSeen == 4
    }
  }
}
