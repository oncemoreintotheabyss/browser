extension URLPattern {
  /// What a successful match found, component by component.
  /// https://urlpattern.spec.whatwg.org/#dictdef-urlpatternresult
  public struct Result: Sendable, Hashable {
    /// The input that was matched, followed by the base URL if one was given.
    public var inputs: [Input]
    public var `protocol`: ComponentResult
    public var username: ComponentResult
    public var password: ComponentResult
    public var hostname: ComponentResult
    public var port: ComponentResult
    public var pathname: ComponentResult
    public var search: ComponentResult
    public var hash: ComponentResult
  }

  /// One component's matched value and its groups.
  /// https://urlpattern.spec.whatwg.org/#dictdef-urlpatterncomponentresult
  public struct ComponentResult: Sendable, Hashable {
    /// The component's canonicalized value.
    public var input: String
    /// The component pattern's groups, in the order they appear in it.
    public var groups: [Group]
  }

  /// A matching group of a pattern and the text it matched.
  public struct Group: Sendable, Hashable {
    /// The group's name, or its number for a group without a name.
    public var name: String
    /// What the group matched; nil when an optional group matched nothing.
    public var value: String?
  }
}
