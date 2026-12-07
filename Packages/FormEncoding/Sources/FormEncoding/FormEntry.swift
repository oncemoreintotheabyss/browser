/// One entry of a form's entry list: a name and a string or file value.
///
/// https://xhr.spec.whatwg.org/#concept-formdata-entry
public struct FormEntry: Sendable, Hashable {
  public enum Value: Sendable, Hashable {
    case string(String)
    case file(FormFile)
  }

  public var name: String
  public var value: Value

  public init(name: String, value: String) {
    self.name = name
    self.value = .string(value)
  }

  public init(name: String, file: FormFile) {
    self.name = name
    value = .file(file)
  }
}
