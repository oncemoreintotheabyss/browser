import Infra

/// The pictures a `srcset` attribute offers.
///
/// https://html.spec.whatwg.org/multipage/images.html#parse-a-srcset-attribute
struct SourceSet {
  struct Candidate {
    var address: String
    /// Its width or density, such as `640w` or `2x`, as written. Empty when it has none.
    var descriptor: String
  }

  var candidates: [Candidate] = []

  init(parsing text: String) {
    var rest = Substring(text)
    while true {
      rest = rest.drop { $0.isWhitespace || $0 == "," }
      guard !rest.isEmpty else { return }
      let address = rest.prefix { !$0.isWhitespace }
      rest = rest.dropFirst(address.count)
      // A comma at the end of the address ends the candidate; one inside it does not.
      if address.last == "," {
        candidates.append(
          Candidate(address: String(address.trimmingCommasAtEnd), descriptor: ""))
        continue
      }
      let descriptor = rest.prefix { $0 != "," }
      rest = rest.dropFirst(descriptor.count)
      candidates.append(
        Candidate(
          address: String(address),
          descriptor: String(descriptor).strippingAndCollapsingASCIIWhitespace()))
    }
  }

  /// The attribute's value again.
  var serialized: String {
    candidates.map { $0.descriptor.isEmpty ? $0.address : "\($0.address) \($0.descriptor)" }
      .joined(separator: ", ")
  }

  /// The widest or densest picture.
  var largest: Candidate? {
    candidates.max { $0.size < $1.size }
  }
}

extension SourceSet.Candidate {
  fileprivate var size: Double { Double(descriptor.dropLast()) ?? 1 }
}

extension Substring {
  fileprivate var trimmingCommasAtEnd: Substring {
    var trimmed = self
    while trimmed.last == "," { trimmed.removeLast() }
    return trimmed
  }
}
