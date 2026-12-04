import Foundation

extension StructuredField.List {
  /// Serializing a list, RFC 9651 section 4.1.1. Nil when a value cannot be serialized; the
  /// empty string for an empty list, which means the field is not sent.
  public var serialized: String? {
    let members = members.map(\.serialized)
    guard !members.contains(nil) else { return nil }

    return members.compactMap(\.self).joined(separator: ", ")
  }
}

extension StructuredField.Dictionary {
  /// Serializing a dictionary, section 4.1.2.
  public var serialized: String? {
    var output: [String] = []
    for member in members {
      guard let key = StructuredField.serialize(key: member.key) else { return nil }

      if case .item(let item) = member.value, item.value == .boolean(true) {
        guard let parameters = item.parameters.serialized else { return nil }

        output.append(key + parameters)
      } else {
        guard let value = member.value.serialized else { return nil }

        output.append(key + "=" + value)
      }
    }
    return output.joined(separator: ", ")
  }
}

extension StructuredField.Member {
  var serialized: String? {
    switch self {
    case .item(let item): item.serialized
    case .innerList(let innerList): innerList.serialized
    }
  }
}

extension StructuredField.InnerList {
  /// Serializing an inner list, section 4.1.1.1.
  var serialized: String? {
    let items = items.map(\.serialized)
    guard !items.contains(nil), let parameters = parameters.serialized else { return nil }

    return "(" + items.compactMap(\.self).joined(separator: " ") + ")" + parameters
  }
}

extension StructuredField.Parameters {
  /// Serializing parameters, section 4.1.1.2.
  var serialized: String? {
    var output = ""
    for parameter in members {
      guard let key = StructuredField.serialize(key: parameter.key) else { return nil }

      output += ";" + key
      if parameter.value != .boolean(true) {
        guard let value = parameter.value.serialized else { return nil }

        output += "=" + value
      }
    }
    return output
  }
}

extension StructuredField.Item {
  /// Serializing an item, section 4.1.3.
  public var serialized: String? {
    guard let value = value.serialized, let parameters = parameters.serialized else { return nil }

    return value + parameters
  }
}

extension StructuredField {
  /// Serializing a key, section 4.1.1.3.
  static func serialize(key: String) -> String? {
    let bytes = Array(key.utf8)
    guard let first = bytes.first, ASCII.isLowercaseAlpha(first) || first == ASCII.asterisk,
      bytes.allSatisfy(StructuredFieldParser.isKeyCharacter)
    else { return nil }

    return key
  }
}
