import CSSParser
import Selectors

/// Walks the rules `CSSParser` produced and flattens them into style rules.
///
/// What each at-rule does here:
///
/// - `@media`: its rules carry the media query list as a condition.
/// - `@supports`: evaluated now; its rules are kept when true.
/// - `@layer`: a statement names layers; a block puts its rules in one.
/// - `@namespace`: declares a prefix or the default namespace for the
///   selectors after it, when it comes before every other rule but
///   `@charset`, `@import`, and `@layer` statements.
/// - `@import`: kept in `imports` for a loader, when it comes first.
/// - `@scope`: its rules carry the scope (see `readScope`).
/// - `@keyframes`: kept as an item, for animations (see `readKeyframes`).
/// - Everything else (`@font-face`, `@page`, `@container`,
///   unknown at-rules): dropped with its contents.
struct StylesheetReader {
  private(set) var items: [StylesheetItem] = []
  private(set) var imports: [ImportRule] = []
  private(set) var namespaces = SelectorNamespaces()
  /// The stylesheet's text, which the component values' source ranges
  /// point into, so that forgiven selectors keep their text.
  let text: String?
  private var anonymousLayerCount = 0
  /// Whether a rule has been seen that ends the prologue where `@import`
  /// and `@namespace` are allowed.
  var isPastImports = false
  var isPastNamespaces = false

  init(text: String? = nil) {
    self.text = text
  }

  /// A number for the next anonymous layer, unique in this stylesheet.
  mutating func nextAnonymousLayer() -> Int {
    anonymousLayerCount += 1
    return anonymousLayerCount
  }

  mutating func appendKeyframes(_ rule: KeyframesRule) {
    items.append(.keyframes(rule))
  }

  mutating func appendLayer(_ layer: LayerName, in context: Context) {
    items.append(.layer(layer, conditions: context.conditions))
  }

  /// Where the rules being read sit.
  struct Context {
    var layer: LayerName?
    var conditions: [MediaQueryList] = []
    /// The enclosing style rule's resolved selectors, for nested rules.
    var parentSelectors: SelectorList?
    /// The `@scope` rules the rules sit in, outermost first.
    var scopes: [ScopeRange] = []
    /// Whether the rules are directly in an `@scope` rule, where their
    /// selectors are scoped selectors.
    var isScopeBody = false
  }

  mutating func read(_ rules: [CSSRule]) {
    read(rules, in: Context())
  }

  mutating func read(_ rules: [CSSRule], in context: Context) {
    for rule in rules {
      switch rule {
      case .atRule(let atRule):
        readAtRule(atRule, in: context)
      case .nestedDeclarations(let declarations):
        // CSS Nesting 1, section 5: declarations after nested rules are a
        // nested declarations rule, matching what the parent rule matches.
        guard let parent = context.parentSelectors else { continue }
        appendRule(parent, Self.declarations(declarations), in: context)
      case .qualifiedRule(let qualifiedRule):
        isPastImports = true
        isPastNamespaces = true
        readStyleRule(qualifiedRule, in: context)
      }
    }
  }

  private mutating func readStyleRule(_ rule: CSSQualifiedRule, in context: Context) {
    let parser = SelectorParser(namespaces: namespaces, source: text)
    let selectors: SelectorList?
    if context.isScopeBody {
      selectors = scopedSelectors(rule.prelude)
    } else if let parent = context.parentSelectors {
      selectors = parser.parseNestedSelectorList(rule.prelude)?.replacingNestingSelector(
        with: parent)
    } else {
      selectors = parser.parseSelectorList(rule.prelude)
    }
    // CSS Syntax 3, section 9: a style rule whose prelude is not a valid
    // selector list is invalid, and dropped with its block.
    guard let selectors else { return }
    appendRule(selectors, Self.declarations(rule.declarations), in: context)
    var nested = context
    nested.parentSelectors = selectors
    nested.isScopeBody = false
    read(rule.childRules, in: nested)
  }

  private mutating func appendRule(
    _ selectors: SelectorList,
    _ declarations: [CascadeDeclaration],
    in context: Context
  ) {
    let rule = StyleRule(
      selectors: selectors,
      declarations: declarations,
      layer: context.layer,
      conditions: context.conditions,
      scopes: context.scopes
    )
    items.append(.styleRule(rule))
  }

  /// The longhands of a block's declarations, invalid ones dropped.
  static func declarations(_ declarations: [CSSDeclaration]) -> [CascadeDeclaration] {
    declarations.flatMap { declaration in
      DeclarationParser.parse(declaration).map {
        CascadeDeclaration($0, isImportant: declaration.isImportant)
      }
    }
  }

  private mutating func readAtRule(_ rule: CSSAtRule, in context: Context) {
    let name = rule.name.lowercased()
    switch name {
    case "charset":
      return
    case "import":
      if !isPastImports, context.parentSelectors == nil, context.layer == nil,
        let parsed = ImportRuleParser.parse(rule.prelude), parsed.isSupported
      {
        let layer: LayerName? =
          switch parsed.layer {
          case .anonymous: LayerName([.anonymous(nextAnonymousLayer())])
          case .named(let name): name
          case .none: nil
          }
        var importRule = ImportRule(url: parsed.url, layer: layer, media: parsed.media)
        importRule.position = items.count
        imports.append(importRule)
      }
      return
    case "namespace":
      if !isPastNamespaces { readNamespace(rule.prelude) }
      return
    case "layer":
      readLayer(rule, in: context)
      return
    default:
      break
    }
    isPastImports = true
    isPastNamespaces = true
    guard let children = rule.childRules else { return }
    switch name {
    case "media":
      var nested = context
      nested.conditions.append(MediaQueryParser.parseList(rule.prelude))
      read(children, in: nested)
    case "supports":
      if SupportsCondition.evaluate(rule.prelude, namespaces: namespaces) == true {
        read(children, in: context)
      }
    case "keyframes":
      readKeyframes(rule, children: children, in: context)
    case "scope":
      readScope(rule, children: children, in: context)
    default:
      break
    }
  }

  /// `@namespace <namespace-prefix>? [ <string> | <url> ]`: CSS Namespaces
  /// 3, section 2.
  private mutating func readNamespace(_ prelude: [CSSComponentValue]) {
    var cursor = ValueCursor(prelude)
    var prefix: String?
    if case .identifier(let name) = cursor.next?.tokenKind {
      prefix = name
      _ = cursor.consume()
    }
    let namespace: String
    switch cursor.consume() {
    case .token(let token):
      switch token.kind {
      case .string(let value), .url(let value): namespace = value
      default: return
      }
    case .function(let function) where function.name.lowercased() == "url":
      guard case .string(let value) = ValueCursor(function.value).next?.tokenKind else { return }
      namespace = value
    default:
      return
    }
    guard cursor.isAtEnd else { return }
    if let prefix {
      namespaces.prefixes[prefix] = namespace
    } else {
      namespaces.defaultNamespace = namespace
    }
  }
}
