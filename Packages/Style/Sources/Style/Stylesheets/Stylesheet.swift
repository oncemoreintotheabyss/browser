import CSSParser
import DOM
import Selectors

/// Where a stylesheet comes from: CSS Cascading and Inheritance 5, section
/// 6.2. Ordered from lowest to highest precedence for normal declarations.
public enum CascadeOrigin: Int, Sendable, Hashable, Comparable {
  case userAgent
  case user
  case author

  public static func < (lhs: Self, rhs: Self) -> Bool {
    lhs.rawValue < rhs.rawValue
  }
}

/// A stylesheet as Style uses it: its style rules flattened in order of
/// appearance, each with the conditions and cascade layer it sits in.
///
/// Reading one evaluates what does not depend on the document (`@supports`,
/// `@namespace`, nesting) and keeps what does (`@media`, layer order) for
/// when the rules are applied.
public struct Stylesheet: Sendable, Hashable {
  public var origin: CascadeOrigin

  /// The style rules and `@layer` statements, in order of appearance.
  public var items: [StylesheetItem]

  /// The `@import` rules, which are not loaded: there is no loader in the
  /// style stage. Whoever fetches stylesheets reads these, fetches each,
  /// and passes it in as its own `Stylesheet` before this one.
  public var imports: [ImportRule]

  public init(origin: CascadeOrigin, items: [StylesheetItem] = [], imports: [ImportRule] = []) {
    self.origin = origin
    self.items = items
    self.imports = imports
  }

  /// Reads the text of a stylesheet.
  public init(parsing text: String, origin: CascadeOrigin) {
    var parser = CSSSyntaxParser(text)
    var reader = StylesheetReader(text: text)
    reader.read(parser.parseStylesheet())
    self.init(origin: origin, items: reader.items, imports: reader.imports)
  }

  /// Reads the declarations of a `style` attribute: CSS Style Attributes,
  /// section 3, "parse a list of declarations". The result is the rule's
  /// declarations; the attribute has no selector.
  public static func declarations(ofStyleAttribute text: String) -> [CascadeDeclaration] {
    var parser = CSSSyntaxParser(text)
    return StylesheetReader.declarations(parser.parseDeclarationList())
  }
}

/// One entry of a stylesheet, in order of appearance.
public enum StylesheetItem: Sendable, Hashable {
  /// A layer named by an `@layer` rule, which takes its place in the layer
  /// order even when it has no style rules (CSS Cascading and Inheritance
  /// 5, section 6.4.3).
  case layer(LayerName, conditions: [MediaQueryList])
  case styleRule(StyleRule)
  /// An `@keyframes` rule, which takes no part in matching.
  case keyframes(KeyframesRule)
}

/// A style rule: selectors and declarations, and where it sits.
public struct StyleRule: Sendable, Hashable {
  /// The selectors, with every `&` already replaced (CSS Nesting 1,
  /// section 4).
  public var selectors: SelectorList

  public var declarations: [CascadeDeclaration]

  /// The cascade layer, or nil for unlayered.
  public var layer: LayerName?

  /// The `@media` conditions the rule is nested in; all must match.
  public var conditions: [MediaQueryList]

  /// The `@scope` rules the rule is nested in, outermost first. Each
  /// scope's roots are found within the scope around it, and `:scope` in
  /// `selectors` is a root of the innermost.
  public var scopes: [ScopeRange]

  public init(
    selectors: SelectorList,
    declarations: [CascadeDeclaration],
    layer: LayerName? = nil,
    conditions: [MediaQueryList] = [],
    scopes: [ScopeRange] = []
  ) {
    self.selectors = selectors
    self.declarations = declarations
    self.layer = layer
    self.conditions = conditions
    self.scopes = scopes
  }
}

/// The prelude of an `@scope` rule: CSS Cascading and Inheritance 6,
/// section 2.5.1. The scoping roots are the elements `start` matches; an
/// element is in scope when it is a root or a descendant of one, and
/// neither it nor an ancestor below the root matches `end`, the scoping
/// limit.
public struct ScopeRange: Sendable, Hashable {
  /// `<scope-start>`, with `:scope` meaning a root of the enclosing scope,
  /// or nil for an implicit scope: one at the top level of a stylesheet
  /// with no `<scope-start>`, whose root is `implicitRoot`.
  public var start: SelectorList?

  /// `<scope-end>`, with `:scope` meaning the scoping root, or nil for no
  /// limit.
  public var end: SelectorList?

  /// The root of an implicit scope: the parent of the stylesheet's owner
  /// node (section 2.5.1). Nil until the stylesheet is placed in a
  /// document, and then the scope has no root.
  public var implicitRoot: NodeID?

  public init(start: SelectorList?, end: SelectorList? = nil, implicitRoot: NodeID? = nil) {
    self.start = start
    self.end = end
    self.implicitRoot = implicitRoot
  }
}

/// A longhand's declaration with its `!important` flag.
public struct CascadeDeclaration: Sendable, Hashable {
  public var declaration: PropertyDeclaration
  public var isImportant: Bool

  public init(_ declaration: PropertyDeclaration, isImportant: Bool) {
    self.declaration = declaration
    self.isImportant = isImportant
  }
}

/// A cascade layer's name: CSS Cascading and Inheritance 5, section 6.4.2.
/// "Layer names represent the same cascade layer if they contain the same
/// segments in the same order; however anonymous segments have unique
/// identities for each occurrence."
public struct LayerName: Sendable, Hashable {
  public enum Segment: Sendable, Hashable {
    /// An anonymous layer, numbered by occurrence within its stylesheet.
    case anonymous(Int)
    case named(String)
  }

  public var segments: [Segment]

  public init(_ segments: [Segment]) {
    self.segments = segments
  }
}

/// An `@import` rule, kept for a loader: CSS Cascading and Inheritance 5,
/// section 2.
public struct ImportRule: Sendable, Hashable {
  public var url: String
  /// The layer the imported stylesheet goes in, if `layer` or `layer()`
  /// was given.
  public var layer: LayerName?
  public var media: MediaQueryList
  /// Where the rule stood: how many of the stylesheet's `items` came
  /// before it (only `@layer` statements can).
  public var position = 0

  public init(url: String, layer: LayerName?, media: MediaQueryList) {
    self.url = url
    self.layer = layer
    self.media = media
  }
}
