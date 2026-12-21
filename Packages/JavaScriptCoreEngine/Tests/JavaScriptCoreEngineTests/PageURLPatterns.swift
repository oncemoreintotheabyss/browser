import ScriptEngineInterface
import URLPattern

/// `URLPattern`'s patterns, as a page's `URLPattern` class asks for them through
/// `ScriptEngineInterface`'s seam. Real rather than a fake, so that the bindings' tests check
/// what a page gets.
struct PageURLPatterns: URLPatternCompiling {
  func compile(
    _ input: URLPatternInput, baseURL: String?, ignoreCase: Bool
  ) throws(URLPatternFailure) -> any CompiledURLPattern {
    do throws(URLPatternError) {
      let pattern = try URLPattern(
        Self.input(input), baseURL: baseURL, options: URLPattern.Options(ignoreCase: ignoreCase))
      return PagePattern(pattern: pattern)
    } catch {
      throw URLPatternFailure(message: error.message)
    }
  }

  static func input(_ input: URLPatternInput) -> URLPattern.Input {
    switch input {
    case .string(let string): .string(string)
    case .components(let components):
      .components(
        URLPattern.Init(
          protocol: components.protocol, username: components.username,
          password: components.password, hostname: components.hostname, port: components.port,
          pathname: components.pathname, search: components.search, hash: components.hash,
          baseURL: components.baseURL))
    }
  }
}

/// One of `URLPattern`'s patterns behind the seam.
struct PagePattern: CompiledURLPattern {
  let pattern: URLPattern

  var hasRegExpGroups: Bool { pattern.hasRegExpGroups }

  func patternString(of component: URLPatternComponent) -> String {
    switch component {
    case .hash: pattern.hash
    case .hostname: pattern.hostname
    case .password: pattern.password
    case .pathname: pattern.pathname
    case .port: pattern.port
    case .protocol: pattern.protocol
    case .search: pattern.search
    case .username: pattern.username
    }
  }

  func match(
    _ input: URLPatternInput, baseURL: String?
  ) throws(URLPatternFailure) -> URLPatternMatch? {
    let result: URLPattern.Result?
    do throws(URLPatternError) {
      result = try pattern.exec(PageURLPatterns.input(input), baseURL: baseURL)
    } catch {
      throw URLPatternFailure(message: error.message)
    }
    return result.map(Self.match)
  }

  func compareComponent(_ component: URLPatternComponent, with other: any CompiledURLPattern)
    -> Int
  {
    guard let other = other as? PagePattern else { return 0 }
    return URLPattern.compareComponent(Self.component(component), pattern, other.pattern)
  }

  func generate(
    _ component: URLPatternComponent, groups: [String: String]
  ) throws(URLPatternFailure) -> String {
    do throws(URLPatternError) {
      return try pattern.generate(Self.component(component), groups: groups)
    } catch {
      throw URLPatternFailure(message: error.message)
    }
  }

  private static func component(_ component: URLPatternComponent) -> URLPattern.Component {
    // The two enumerations name the same eight components.
    URLPattern.Component(rawValue: component.rawValue) ?? .pathname
  }

  private static func match(_ result: URLPattern.Result) -> URLPatternMatch {
    let components: [URLPatternComponent: URLPattern.ComponentResult] = [
      .hash: result.hash, .hostname: result.hostname, .password: result.password,
      .pathname: result.pathname, .port: result.port, .protocol: result.protocol,
      .search: result.search, .username: result.username,
    ]
    return URLPatternMatch(
      inputs: result.inputs.map(Self.input), components: components.mapValues(Self.componentMatch))
  }

  private static func input(_ input: URLPattern.Input) -> URLPatternInput {
    switch input {
    case .string(let string): .string(string)
    case .components(let components):
      .components(
        URLPatternInit(
          protocol: components.protocol, username: components.username,
          password: components.password, hostname: components.hostname, port: components.port,
          pathname: components.pathname, search: components.search, hash: components.hash,
          baseURL: components.baseURL))
    }
  }

  private static func componentMatch(_ result: URLPattern.ComponentResult)
    -> URLPatternComponentMatch
  {
    URLPatternComponentMatch(
      input: result.input,
      groups: result.groups.map { URLPatternGroup(name: $0.name, value: $0.value) })
  }
}
