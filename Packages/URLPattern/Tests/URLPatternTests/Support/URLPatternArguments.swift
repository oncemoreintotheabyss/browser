import URLPattern
import WebURL

/// Calls `URLPattern` the way upstream's tests call the JavaScript
/// constructor and methods, with arguments as the data file holds them:
/// strings and dictionaries.
///
/// It stands in for the bindings' overload resolution: a second argument
/// that is a string is the base URL, a dictionary is the options. A third
/// argument after a dictionary throws, because the base URL overload then
/// cannot convert the options.
struct URLPatternArguments {
  /// The upstream arguments.
  var values: [Any]

  /// `new URLPattern(...values)`.
  func makePattern() throws -> URLPattern {
    guard let first = values.first else { return try URLPattern() }
    let input = Self.input(first)
    guard values.count > 1 else { return try URLPattern(input) }
    let baseURL = values[1] as? String
    if values.count == 2 {
      if let baseURL {
        return try URLPattern(input, baseURL: baseURL)
      }
      return try URLPattern(input, options: Self.options(values[1]))
    }
    guard let baseURL else { throw ArgumentError() }
    return try URLPattern(input, baseURL: baseURL, options: Self.options(values[2]))
  }

  /// `pattern.exec(...values)`.
  func exec(_ pattern: URLPattern) throws -> URLPattern.Result? {
    guard let first = values.first else { return try pattern.exec() }
    return try pattern.exec(
      Self.input(first), baseURL: values.count > 1 ? values[1] as? String : nil)
  }

  /// `pattern.test(...values)`.
  func test(_ pattern: URLPattern) throws -> Bool {
    guard let first = values.first else { return try pattern.test() }
    return try pattern.test(
      Self.input(first), baseURL: values.count > 1 ? values[1] as? String : nil)
  }

  /// A string argument, or a `URLPatternInit` dictionary.
  static func input(_ value: Any) -> URLPattern.Input {
    if let string = value as? String {
      return .string(string)
    }
    let fields = value as? [String: Any] ?? [:]
    return .components(
      URLPattern.Init(
        protocol: fields["protocol"] as? String,
        username: fields["username"] as? String,
        password: fields["password"] as? String,
        hostname: fields["hostname"] as? String,
        port: fields["port"] as? String,
        pathname: fields["pathname"] as? String,
        search: fields["search"] as? String,
        hash: fields["hash"] as? String,
        baseURL: fields["baseURL"] as? String
      ))
  }

  private static func options(_ value: Any) -> URLPattern.Options {
    let fields = value as? [String: Any] ?? [:]
    return URLPattern.Options(ignoreCase: fields["ignoreCase"] as? Bool ?? false)
  }

  /// The `TypeError` the bindings throw for arguments no overload takes.
  struct ArgumentError: Error {}
}
