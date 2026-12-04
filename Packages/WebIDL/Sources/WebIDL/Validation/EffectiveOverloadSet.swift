/// An effective overload set: the allowable invocations of a set of overloaded operations or
/// constructors. https://webidl.spec.whatwg.org/#dfn-effective-overload-set
struct EffectiveOverloadSet {
  /// https://webidl.spec.whatwg.org/#dfn-optionality-value
  enum Optionality: Equatable {
    case optional
    case required
    case variadic
  }

  struct Item {
    /// The index of the overload, in the list the set was computed from.
    var callable: Int
    var types: [IDLType]
    var optionality: [Optionality]
  }

  var items: [Item]

  /// "Compute the effective overload set" for overloads whose argument lists are `overloads`,
  /// with the argument count taken as the most any of them declares, so it holds every item.
  /// https://webidl.spec.whatwg.org/#compute-the-effective-overload-set
  init(overloads: [[IDLArgument]]) {
    let maximum = overloads.map(\.count).max() ?? 0
    items = []
    for (callable, arguments) in overloads.enumerated() {
      let count = arguments.count
      let types = arguments.map(\.type)
      let optionality = arguments.map { argument -> Optionality in
        if argument.isVariadic {
          return .variadic
        }
        return argument.isOptional ? .optional : .required
      }
      items.append(Item(callable: callable, types: types, optionality: optionality))
      if arguments.last?.isVariadic == true && count < maximum {
        for size in (count + 1)...maximum {
          let extra = size - count
          items.append(
            Item(
              callable: callable,
              types: types + Array(repeating: types[count - 1], count: extra),
              optionality: optionality + Array(repeating: .variadic, count: extra)))
        }
      }
      var index = count - 1
      while index >= 0 && (arguments[index].isOptional || arguments[index].isVariadic) {
        items.append(
          Item(
            callable: callable, types: Array(types[..<index]),
            optionality: Array(optionality[..<index])))
        index -= 1
      }
    }
  }

  /// The items, grouped by the size of their type lists, for sizes that more than one callable
  /// shares.
  var itemsSharingTypeListSize: [[Item]] {
    let groups = Dictionary(grouping: items, by: \.types.count)
    return groups.keys.sorted().compactMap { size in
      let group = groups[size] ?? []
      return Set(group.map(\.callable)).count > 1 ? group : nil
    }
  }
}
