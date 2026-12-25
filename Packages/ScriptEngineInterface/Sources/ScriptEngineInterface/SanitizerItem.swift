/// A `SanitizerElement` or `SanitizerAttribute`: a string, or a dictionary whose `namespace`
/// is there, Web IDL having filled in its default. `get()` gives only dictionaries.
public enum SanitizerItem: Sendable, Hashable {
  case string(String)
  case dictionary(name: String, namespace: String?)
}
