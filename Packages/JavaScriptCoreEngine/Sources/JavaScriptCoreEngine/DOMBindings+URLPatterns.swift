import JavaScriptCore
import ScriptEngineInterface

/// Native functions that make and match URL patterns with the page's
/// ``URLPatternCompiling``, for the `URLPattern` class.
///
/// An input crosses as a string, or as an array of the nine `URLPatternInit` members in the
/// order `URLPatternInit` declares them, each a string or null.
///
/// https://urlpattern.spec.whatwg.org/#urlpattern-class
extension DOMBindings {
  func installURLPatternFunctions() {
    define("hasURLPatterns") { [unowned self] _ in .boolean(self.host.urlPatterns != nil) }
    // `compileURLPattern(input, baseURL, ignoreCase)`: the pattern, held by the script, or
    // the message of the `TypeError` to throw.
    define("compileURLPattern") { [unowned self] arguments in
      guard let patterns = self.host.urlPatterns else { return .nothing }
      do throws(URLPatternFailure) {
        let pattern = try patterns.compile(
          arguments.urlPatternInput(0), baseURL: arguments.optionalString(1),
          ignoreCase: arguments.boolean(2))
        return .object(NativeURLPattern(pattern))
      } catch {
        return .string(error.message)
      }
    }
    define("urlPatternString") { arguments in
      let component = URLPatternComponent(rawValue: arguments.string(1))
      return .string(component.flatMap { arguments.urlPattern(0)?.pattern.patternString(of: $0) })
    }
    define("urlPatternHasRegExpGroups") { arguments in
      .boolean(arguments.urlPattern(0)?.pattern.hasRegExpGroups ?? false)
    }
    // `matchURLPattern(pattern, input, baseURL)`: see ``URLPatternMatchFlattening``.
    define("matchURLPattern") { arguments in
      guard let pattern = arguments.urlPattern(0)?.pattern else { return .strings([]) }
      do throws(URLPatternFailure) {
        let match = try pattern.match(
          arguments.urlPatternInput(1), baseURL: arguments.optionalString(2))
        return .strings(match.map(URLPatternMatchFlattening.flattened) ?? [])
      } catch {
        return .strings(["error", error.message])
      }
    }
    installProposedURLPatternFunctions()
  }

  /// The proposed `compareComponent()` and `generate()`, not in the standard.
  private func installProposedURLPatternFunctions() {
    // `compareURLPatternComponent(component, left, right)`: -1, 0, or 1.
    define("compareURLPatternComponent") { arguments in
      guard let component = URLPatternComponent(rawValue: arguments.string(0)),
        let left = arguments.urlPattern(1)?.pattern, let right = arguments.urlPattern(2)?.pattern
      else { return .number(0) }
      return .number(left.compareComponent(component, with: right))
    }
    // `generateURLPattern(pattern, component, names, values)`: `["ok", generated]`, or
    // `["error", message]` for a `TypeError`.
    define("generateURLPattern") { arguments in
      guard let pattern = arguments.urlPattern(0)?.pattern,
        let component = URLPatternComponent(rawValue: arguments.string(1))
      else { return .strings(["error", "Not a URL pattern component"]) }
      let groups = Dictionary(
        zip(arguments.strings(2), arguments.strings(3)), uniquingKeysWith: { _, last in last })
      do throws(URLPatternFailure) {
        return .strings(["ok", try pattern.generate(component, groups: groups)])
      } catch {
        return .strings(["error", error.message])
      }
    }
  }
}

/// A `URLPattern`'s pattern as its script holds it: the wrapper keeps it alive for as long
/// as the `URLPattern` is.
@MainActor
final class NativeURLPattern: NSObject {
  let pattern: any CompiledURLPattern

  init(_ pattern: any CompiledURLPattern) {
    self.pattern = pattern
  }
}

/// A match as the flat array of strings `matchURLPattern` answers: empty for no match,
/// `["error", message]` for a `TypeError`, else `"match"` and then, for each component, its
/// name, its input, and its number of groups, and for each group its name, `"1"` and its
/// value, or `"0"` and an empty string for a group that took no part.
enum URLPatternMatchFlattening {
  static func flattened(_ match: URLPatternMatch) -> [String] {
    var strings = ["match"]
    for component in URLPatternComponent.allCases {
      guard let componentMatch = match.components[component] else { continue }
      strings += [component.rawValue, componentMatch.input, String(componentMatch.groups.count)]
      for group in componentMatch.groups {
        strings += [group.name, group.value == nil ? "0" : "1", group.value ?? ""]
      }
    }
    return strings
  }
}

extension NativeArguments {
  func urlPattern(_ index: Int) -> NativeURLPattern? {
    guard index < values.count else { return nil }
    return values[index].toObject() as? NativeURLPattern
  }

  /// A string, or the nine members of a `URLPatternInit`.
  func urlPatternInput(_ index: Int) -> URLPatternInput {
    guard index < values.count, !values[index].isString else { return .string(string(index)) }
    let members = values[index]
    let member = { (position: Int) -> String? in
      guard let value = members.atIndex(position), !value.isNull, !value.isUndefined else {
        return nil
      }
      return value.toString()
    }
    return .components(
      URLPatternInit(
        protocol: member(0), username: member(1), password: member(2), hostname: member(3),
        port: member(4), pathname: member(5), search: member(6), hash: member(7),
        baseURL: member(8)))
  }
}
