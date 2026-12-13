# WebIDL

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

A parser and validator for [Web IDL](https://webidl.spec.whatwg.org/), the interface definition language of every web standard, producing a plain-data model of IDL definitions with partials and mixins merged in. It is the base for the JavaScript bindings (the plan's J11 and J12), and for DevTools and documentation. It does not generate bindings and does not depend on the JavaScript engine.

The parser follows the LL(1) grammar of the specification's [IDL grammar](https://webidl.spec.whatwg.org/#idl-grammar) appendix production by production. Each `parse<Production>` method in `Sources/WebIDL/Parser/` cites the production it implements; each file holds one family of productions. Each validation rule in `Sources/WebIDL/Validation/` quotes the sentence of the specification it checks.

## Contract

- `IDLParser(source:sourceName:).parse() -> IDLFragment`: the definitions of one IDL source, in source order, and its syntax errors as `IDLDiagnostic`s.
- `IDLModel(fragments:)`: the definitions of many fragments merged and validated. `interfaces` (`IDLMergedInterface`: the interface's own members, then its partials', then its included mixins', each an `IDLMergedMember` with an `IDLMemberOrigin` saying where it was declared), `interfaceMixins` and `namespaces` (`IDLMergedMemberContainer`), `dictionaries` (partials appended), `enumerations`, `typedefs`, `callbackFunctions`, `callbackInterfaces`, all keyed by identifier, and `diagnostics` (syntax errors, merge errors, validation errors and warnings; `errors` filters the warnings). Helpers: `namedTypeKind(_:)`, `resolvingTypedefs(_:)`, and on `IDLType`: `flattenedMemberTypes`, `numberOfNullableMemberTypes`, `includesNullableType`, `selfAndNestedTypes`.
- The model, all `Sendable`, `Codable`, `Hashable` plain data: `IDLDefinition` (interface, interface mixin, callback interface, callback function, namespace, dictionary, enumeration, typedef, includes statement), `IDLMember` (constant, attribute, operation, constructor, `stringifier;`, iterable, async iterable, maplike, setlike), `IDLDictionaryMember`, `IDLArgument`, `IDLType` (with nullability and annotations), `IDLExtendedAttribute` (each syntax a case of its `Value`), `IDLConstantValue` (with `integerValue`), `IDLDefaultValue`. Definitions, members, arguments and extended attributes carry a `SourceLocation`.
- `IDLWriter` writes definitions back as IDL text, one member per line, optionally with each line's source location; `writeFlattened(_:in:)` writes a merged interface with everything it inherits and includes, each group of members headed by where it was declared. The model's types are `CustomStringConvertible` as IDL.
- `Lexer` and `Token` are public for tools that want the tokens.

It consumes nothing from other packages. Its tests use `WPTSubtests` to count web-platform-tests' subtests.

## Conformance

`script/bootstrap` fetches from two suites:

- web-platform-tests' `interfaces/`, at the commit the other packages pin (`81d7e265`). It holds the IDL of every standard, copied from `@webref/idl`. `WPTInterfacesParseTests` parses every `.idl` file; files that do not parse are listed in `Tests/ExpectedFailures/wpt/interfaces.txt`. `WPTInterfacesValidationTests` merges and validates all of them together, as a browser would see them; every error found is listed, one per line, in `Validate/wpt/interfaces.txt` (kept apart with `keepingLists(under:)`, and not reported, since only the errors are known). Errors rather than files are listed so that one known error in `html.idl` cannot hide a new one.
- web-platform-tests' `webidl/`, at the same commit: the ECMAScript binding rules (exceptions, conversions, legacy extended attributes). Its tests need generated bindings (#444) and a script engine, so `WPTWebIDLNotRunYetTests` skips every subtest `WPTSubtestCases` finds, in the "wpt webidl" row. `common/` and `resources/` are fetched so the counter can load their helpers.
- [webidl2.js](https://github.com/w3c/webidl2.js) (MIT licensed) at `f4ceaded`, its `test/syntax` and `test/invalid` folders. `WebIDL2CorpusTests` checks that each file in `test/syntax/idl` parses (`webidl2.js/test/syntax/idl.txt` lists the ones that do not), and that parsing and validating each file in `test/invalid/idl` gives an error on the line webidl2.js's baseline names (`webidl2.js/test/invalid/idl.txt` would list the ones that do not).

The ratchets run on ConformanceRunner. After making cases pass, run `CONFORMANCE_RATCHET=tighten script/test` to drop them from the lists. A new failure must be fixed, not listed. `WEBIDL_PRINT_DIAGNOSTICS=1` prints every diagnostic of the WPT and webidl2.js runs.

### Known failures

How many pass is on the conformance site's rows for [WPT `interfaces/` parsing](https://oncemoreintotheabyss.github.io/browser/spec/javascript/wpt-interfaces-parse/), [webidl2.js syntax](https://oncemoreintotheabyss.github.io/browser/spec/javascript/webidl2-js-syntax/), and [webidl2.js invalid](https://oncemoreintotheabyss.github.io/browser/spec/javascript/webidl2-js-invalid/).

The files that do not parse, `mediacapture-surface-control.idl` and `webrtc-ice.idl`, declare a `constructor()` in a partial interface, which the grammar does not allow ([PartialInterfaceMember](https://webidl.spec.whatwg.org/#prod-PartialInterfaceMember) has no `Constructor`). The rest of each partial interface is kept.

The validation errors of the merged set are, as far as checked, real departures from the specification's text in the upstream IDL, not bugs here:

| Rule | What |
|---|---|
| `invalid-member-extended-attribute` | `[SameObject]` on `FrozenArray`, `ArrayBuffer` and SVG types, `[NewObject]` returning an unknown SVG type |
| `unknown-type` | `WindowProxy` (which HTML uses as a type but no IDL defines), `SVGPoint`, `SVGRect`, `SVGMatrix` (legacy aliases, not types), some in a tentative file |
| `invalid-frozen-array` | `FrozenArray` of dictionaries, or as an argument's type |
| `duplicate-definition` | a `.tentative.idl` file redefining what another file defines |
| `duplicate-member` | the same, for members |
| `invalid-union` | dictionaries, or an interface and its parent, in one union |
| `invalid-default-value` | `{}` as the default of a `record`, `null` for a non-nullable dictionary |
| `nullable-dictionary` | a nullable dictionary as a dictionary member's type |
| `dictionary-includes-itself` | `HIDCollectionInfo`, `RouterCondition` |
| `syntax` | the files above that do not parse |
| `extended-attribute-target` | `[SameObject]` on an operation, `[EnforceRange]` on an attribute rather than its type |
| `typedef-of-typedef` | `HashAlgorithmIdentifier` |
| `overload-prefix-mismatch` | `URLPattern`'s constructors differ in optionality before the distinguishing argument |
| `invalid-attribute-type` | a nullable dictionary attribute |
| `invalid-annotated-type` | `[EnforceRange]` in a read only attribute |

webidl2.js: every invalid file is rejected on the right line. The valid files that do not parse use syntax the specification has since dropped or never had: `stringifier DOMString ();` (stringifier operations), and extended attributes whose right-hand side is a list of strings or decimals. A syntax error in a member drops only that member, not its definition, so `operation-nameless.webidl`'s stringifier operation does not hide the nameless operations above it. A few invalid files pass on the right line for a different error than webidl2.js reports (an unknown type where webidl2.js names a migration, for example).

### What is checked

Merging ([Using mixins and partials](https://webidl.spec.whatwg.org/#using-mixins-and-partials)): duplicate definitions, partials without a definition, includes of unknown interfaces or mixins.

Validation, by rule name: `reserved-identifier`, `unknown-inheritance`, `inheritance-cycle`, `unknown-type`, `invalid-nullable`, `invalid-union` (including pairwise [distinguishability](https://webidl.spec.whatwg.org/#dfn-distinguishable) of flattened member types), `invalid-undefined`, `nullable-dictionary`, `invalid-attribute-type`, `invalid-frozen-array`, `invalid-observable-array`, `typedef-of-typedef`, `typedef-cycle`, `duplicate-member`, `duplicate-enum-value`, `duplicate-argument`, `variadic-not-last`, `dictionary-argument-optional`, `invalid-default-value`, `dictionary-includes-itself`, `unnamed-operation`, `static-prototype`, `invalid-special-operation`, `duplicate-special-operation`, `missing-getter`, `overload-promise-mix`, `overload-across-definitions`, `overload-not-distinguishable`, `overload-prefix-mismatch`, `overload-bigint-numeric` (all over the [effective overload set](https://webidl.spec.whatwg.org/#compute-the-effective-overload-set)), `declaration-conflict`, `declaration-reserved-name`, `async-iterable-argument`, `invalid-constant-name`, `invalid-constant-type`, `invalid-constant-value`, `invalid-stringifier`, `duplicate-stringifier`, `callback-interface-operation`, `missing-exposed`, `unknown-global`, `duplicate-global`, `global-interface`, `extended-attribute-syntax`, `extended-attribute-target`, `renamed-extended-attribute`, `invalid-annotated-type`, `invalid-member-extended-attribute`, and the warning `unknown-extended-attribute`.

Not yet checked: exposure sets being subsets of their interface's or parent's ([Exposed] on members and partials), [SecureContext] and [CrossOriginIsolated] consistency, [Global] interfaces' member name uniqueness across their inheritance chain, [LegacyFactoryFunction] and [LegacyWindowAlias] name clashes, [LegacyUnforgeable] shadowing, [Default] needing default method steps, the value iterator's value type matching the indexed getter's, the `length` attribute of interfaces with indexed properties, and where extended attributes from other specifications (HTML's `[CEReactions]`, `[Reflect]` and so on) may appear: those are recognized by name only.

## Example: `Node` and `Element`

`IDLWriter().writeFlattened(_:in:)` over the whole of WPT's `interfaces/`, as `WPTFlattenedInterfaceTests` checks against `Tests/Fixtures/Flattened/`. `Node`:

```webidl
[Exposed=Window]
interface Node : EventTarget {
  // interface Node [Exposed=Window], dom.idl:209:11
  const unsigned short ELEMENT_NODE = 1;
  const unsigned short ATTRIBUTE_NODE = 2;
  const unsigned short TEXT_NODE = 3;
  const unsigned short CDATA_SECTION_NODE = 4;
  const unsigned short ENTITY_REFERENCE_NODE = 5;
  const unsigned short ENTITY_NODE = 6;
  const unsigned short PROCESSING_INSTRUCTION_NODE = 7;
  const unsigned short COMMENT_NODE = 8;
  const unsigned short DOCUMENT_NODE = 9;
  const unsigned short DOCUMENT_TYPE_NODE = 10;
  const unsigned short DOCUMENT_FRAGMENT_NODE = 11;
  const unsigned short NOTATION_NODE = 12;
  readonly attribute unsigned short nodeType;
  readonly attribute DOMString nodeName;
  readonly attribute USVString baseURI;
  readonly attribute boolean isConnected;
  readonly attribute Document? ownerDocument;
  Node getRootNode(optional GetRootNodeOptions options = {});
  readonly attribute Node? parentNode;
  readonly attribute Element? parentElement;
  boolean hasChildNodes();
  [SameObject] readonly attribute NodeList childNodes;
  readonly attribute Node? firstChild;
  readonly attribute Node? lastChild;
  readonly attribute Node? previousSibling;
  readonly attribute Node? nextSibling;
  [CEReactions] attribute DOMString? nodeValue;
  [CEReactions] attribute DOMString? textContent;
  [CEReactions] undefined normalize();
  [CEReactions, NewObject] Node cloneNode(optional boolean subtree = false);
  boolean isEqualNode(Node? otherNode);
  boolean isSameNode(Node? otherNode);
  const unsigned short DOCUMENT_POSITION_DISCONNECTED = 0x01;
  const unsigned short DOCUMENT_POSITION_PRECEDING = 0x02;
  const unsigned short DOCUMENT_POSITION_FOLLOWING = 0x04;
  const unsigned short DOCUMENT_POSITION_CONTAINS = 0x08;
  const unsigned short DOCUMENT_POSITION_CONTAINED_BY = 0x10;
  const unsigned short DOCUMENT_POSITION_IMPLEMENTATION_SPECIFIC = 0x20;
  unsigned short compareDocumentPosition(Node other);
  boolean contains(Node? other);
  DOMString? lookupPrefix(DOMString? namespace);
  DOMString? lookupNamespaceURI(DOMString? prefix);
  boolean isDefaultNamespace(DOMString? namespace);
  [CEReactions] Node insertBefore(Node node, Node? child);
  [CEReactions] Node appendChild(Node node);
  [CEReactions] Node replaceChild(Node node, Node child);
  [CEReactions] Node removeChild(Node child);
};

// inherited by Node
[Exposed=*]
interface EventTarget {
  // interface EventTarget [Exposed=*], dom.idl:63:11
  constructor();
  undefined addEventListener(DOMString type, EventListener? callback, optional (AddEventListenerOptions or boolean) options = {});
  undefined removeEventListener(DOMString type, EventListener? callback, optional (EventListenerOptions or boolean) options = {});
  boolean dispatchEvent(Event event);
  // partial interface EventTarget, observable.idl:104:19
  Observable when(DOMString type, optional ObservableEventListenerOptions options = {});
};
```

`Element`, its own part; `Node` and `EventTarget` follow it as above:

```webidl
[Exposed=Window]
interface Element : Node {
  // interface Element [Exposed=Window], dom.idl:362:11
  readonly attribute DOMString? namespaceURI;
  readonly attribute DOMString? prefix;
  readonly attribute DOMString localName;
  readonly attribute DOMString tagName;
  [CEReactions] attribute DOMString id;
  [CEReactions] attribute DOMString className;
  [SameObject, PutForwards=value] readonly attribute DOMTokenList classList;
  [CEReactions, Unscopable] attribute DOMString slot;
  boolean hasAttributes();
  [SameObject] readonly attribute NamedNodeMap attributes;
  sequence<DOMString> getAttributeNames();
  DOMString? getAttribute(DOMString qualifiedName);
  DOMString? getAttributeNS(DOMString? namespace, DOMString localName);
  [CEReactions] undefined setAttribute(DOMString qualifiedName, (TrustedType or DOMString) value);
  [CEReactions] undefined setAttributeNS(DOMString? namespace, DOMString qualifiedName, (TrustedType or DOMString) value);
  [CEReactions] undefined removeAttribute(DOMString qualifiedName);
  [CEReactions] undefined removeAttributeNS(DOMString? namespace, DOMString localName);
  [CEReactions] boolean toggleAttribute(DOMString qualifiedName, optional boolean force);
  boolean hasAttribute(DOMString qualifiedName);
  boolean hasAttributeNS(DOMString? namespace, DOMString localName);
  Attr? getAttributeNode(DOMString qualifiedName);
  Attr? getAttributeNodeNS(DOMString? namespace, DOMString localName);
  [CEReactions] Attr? setAttributeNode(Attr attr);
  [CEReactions] Attr? setAttributeNodeNS(Attr attr);
  [CEReactions] Attr removeAttributeNode(Attr attr);
  ShadowRoot attachShadow(ShadowRootInit init);
  readonly attribute ShadowRoot? shadowRoot;
  readonly attribute CustomElementRegistry? customElementRegistry;
  Element? closest(DOMString selectors);
  boolean matches(DOMString selectors);
  boolean webkitMatchesSelector(DOMString selectors);
  HTMLCollection getElementsByTagName(DOMString qualifiedName);
  HTMLCollection getElementsByTagNameNS(DOMString? namespace, DOMString localName);
  HTMLCollection getElementsByClassName(DOMString classNames);
  [CEReactions] Element? insertAdjacentElement(DOMString where, Element element);
  undefined insertAdjacentText(DOMString where, DOMString data);
  // partial interface Element, css-conditional-5.idl:18:19
  [NewObject] ContainerQueryList matchContainer(CSSOMString query);
  // partial interface Element, css-nav.idl:31:19
  Node getSpatialNavigationContainer();
  sequence<Node> focusableAreas(optional FocusableAreasOption option = {});
  Node? spatialNavigationSearch(SpatialNavigationDirection dir, optional SpatialNavigationSearchOptions options = {});
  // partial interface Element, css-pseudo.idl:15:19
  CSSPseudoElement? pseudo(CSSOMString type);
  // partial interface Element, css-shadow.idl:6:19
  [SameObject, PutForwards=value] readonly attribute DOMTokenList part;
  // partial interface Element, css-typed-om.idl:30:19
  [SameObject] StylePropertyMapReadOnly computedStyleMap();
  // partial interface Element, css-view-transitions.idl:20:19
  ViewTransition startViewTransition(optional (ViewTransitionUpdateCallback or StartViewTransitionOptions) callbackOptions = {});
  readonly attribute ViewTransition? activeViewTransition;
  // partial interface Element, cssom-view.idl:123:19
  DOMRectList getClientRects();
  [NewObject] DOMRect getBoundingClientRect();
  boolean checkVisibility(optional CheckVisibilityOptions options = {});
  Promise<ScrollResult> scrollIntoView(optional (boolean or ScrollIntoViewOptions) arg = {});
  Promise<ScrollResult> scroll(optional ScrollToOptions options = {});
  Promise<ScrollResult> scroll(unrestricted double x, unrestricted double y);
  Promise<ScrollResult> scrollTo(optional ScrollToOptions options = {});
  Promise<ScrollResult> scrollTo(unrestricted double x, unrestricted double y);
  Promise<ScrollResult> scrollBy(optional ScrollToOptions options = {});
  Promise<ScrollResult> scrollBy(unrestricted double x, unrestricted double y);
  attribute unrestricted double scrollTop;
  attribute unrestricted double scrollLeft;
  readonly attribute long scrollWidth;
  readonly attribute long scrollHeight;
  readonly attribute long clientTop;
  readonly attribute long clientLeft;
  readonly attribute long clientWidth;
  readonly attribute long clientHeight;
  readonly attribute double currentCSSZoom;
  // partial interface Element, element-timing.idl:22:19
  [CEReactions, Reflect] attribute DOMString elementTiming;
  // partial interface Element, fullscreen.idl:22:19
  Promise<undefined> requestFullscreen(optional FullscreenOptions options = {});
  attribute EventHandler onfullscreenchange;
  attribute EventHandler onfullscreenerror;
  // partial interface Element, html.idl:2379:19
  [CEReactions] undefined setHTML(DOMString html, optional SetHTMLOptions options = {});
  [CEReactions] undefined appendHTML(DOMString html, optional SetHTMLOptions options = {});
  [CEReactions] undefined prependHTML(DOMString html, optional SetHTMLOptions options = {});
  [CEReactions, NewObject] WritableStream streamHTML(optional SetHTMLOptions options = {});
  [NewObject] WritableStream streamAppendHTML(optional SetHTMLOptions options = {});
  [NewObject] WritableStream streamPrependHTML(optional SetHTMLOptions options = {});
  [CEReactions] undefined setHTMLUnsafe((TrustedHTML or DOMString) html, optional (SetHTMLUnsafeOptions or TrustedHTMLParserOptions) options = {});
  [CEReactions] undefined appendHTMLUnsafe((TrustedHTML or DOMString) html, optional (SetHTMLUnsafeOptions or TrustedHTMLParserOptions) options = {});
  [CEReactions] undefined prependHTMLUnsafe((TrustedHTML or DOMString) html, optional (SetHTMLUnsafeOptions or TrustedHTMLParserOptions) options = {});
  [CEReactions, NewObject] WritableStream streamHTMLUnsafe(optional (SetHTMLUnsafeOptions or TrustedHTMLParserOptions) options = {});
  [NewObject] WritableStream streamAppendHTMLUnsafe(optional (SetHTMLUnsafeOptions or TrustedHTMLParserOptions) options = {});
  [NewObject] WritableStream streamPrependHTMLUnsafe(optional (SetHTMLUnsafeOptions or TrustedHTMLParserOptions) options = {});
  DOMString getHTML(optional GetHTMLOptions options = {});
  [CEReactions] attribute (TrustedHTML or [LegacyNullToEmptyString] DOMString) innerHTML;
  [CEReactions] attribute (TrustedHTML or [LegacyNullToEmptyString] DOMString) outerHTML;
  [CEReactions] undefined insertAdjacentHTML(DOMString position, (TrustedHTML or DOMString) string);
  // partial interface Element, pointerevents.idl:44:19
  undefined setPointerCapture(long pointerId);
  undefined releasePointerCapture(long pointerId);
  boolean hasPointerCapture(long pointerId);
  // partial interface Element, pointerlock.idl:10:19
  Promise<undefined> requestPointerLock(optional PointerLockOptions options = {});
  // interface mixin Region, css-regions.idl:24:17
  readonly attribute CSSOMString regionOverset;
  sequence<Range>? getRegionFlowRanges();
  // interface mixin GeometryUtils, cssom-view.idl:186:17
  sequence<DOMQuad> getBoxQuads(optional BoxQuadOptions options = {});
  DOMQuad convertQuadFromNode(DOMQuadInit quad, GeometryNode from, optional ConvertCoordinateOptions options = {});
  DOMQuad convertRectFromNode(DOMRectReadOnly rect, GeometryNode from, optional ConvertCoordinateOptions options = {});
  DOMPoint convertPointFromNode(DOMPointInit point, GeometryNode from, optional ConvertCoordinateOptions options = {});
  // interface mixin ParentNode, dom.idl:118:17
  [SameObject] readonly attribute HTMLCollection children;
  readonly attribute Element? firstElementChild;
  readonly attribute Element? lastElementChild;
  readonly attribute unsigned long childElementCount;
  [CEReactions, Unscopable] undefined prepend((Node or DOMString)... nodes);
  [CEReactions, Unscopable] undefined append((Node or DOMString)... nodes);
  [CEReactions, Unscopable] undefined replaceChildren((Node or DOMString)... nodes);
  [CEReactions] undefined moveBefore(Node node, Node? child);
  Element? querySelector(DOMString selectors);
  [NewObject] NodeList querySelectorAll(DOMString selectors);
  // interface mixin NonDocumentTypeChildNode, dom.idl:137:17
  readonly attribute Element? previousElementSibling;
  readonly attribute Element? nextElementSibling;
  // partial interface mixin NonDocumentTypeChildNode, html.idl:2417:25
  [CEReactions] undefined beforeHTML(DOMString html, optional SetHTMLOptions options = {});
  [CEReactions] undefined afterHTML(DOMString html, optional SetHTMLOptions options = {});
  [CEReactions] undefined replaceWithHTML(DOMString html, optional SetHTMLOptions options = {});
  [NewObject] WritableStream streamBeforeHTML(optional SetHTMLOptions options = {});
  [NewObject] WritableStream streamAfterHTML(optional SetHTMLOptions options = {});
  [CEReactions, NewObject] WritableStream streamReplaceWithHTML(optional SetHTMLOptions options = {});
  [CEReactions] undefined beforeHTMLUnsafe((TrustedHTML or DOMString) html, optional (SetHTMLUnsafeOptions or TrustedHTMLParserOptions) options = {});
  [CEReactions] undefined afterHTMLUnsafe((TrustedHTML or DOMString) html, optional (SetHTMLUnsafeOptions or TrustedHTMLParserOptions) options = {});
  [CEReactions] undefined replaceWithHTMLUnsafe((TrustedHTML or DOMString) html, optional (SetHTMLUnsafeOptions or TrustedHTMLParserOptions) options = {});
  [NewObject] WritableStream streamBeforeHTMLUnsafe(optional (SetHTMLUnsafeOptions or TrustedHTMLParserOptions) options = {});
  [NewObject] WritableStream streamAfterHTMLUnsafe(optional (SetHTMLUnsafeOptions or TrustedHTMLParserOptions) options = {});
  [CEReactions, NewObject] WritableStream streamReplaceWithHTMLUnsafe(optional (SetHTMLUnsafeOptions or TrustedHTMLParserOptions) options = {});
  // interface mixin ChildNode, dom.idl:144:17
  [CEReactions, Unscopable] undefined before((Node or DOMString)... nodes);
  [CEReactions, Unscopable] undefined after((Node or DOMString)... nodes);
  [CEReactions, Unscopable] undefined replaceWith((Node or DOMString)... nodes);
  [CEReactions, Unscopable] undefined remove();
  // interface mixin Slottable, dom.idl:154:17
  readonly attribute HTMLSlotElement? assignedSlot;
  // interface mixin ARIAMixin, wai-aria.idl:6:17
  [CEReactions, Reflect] attribute DOMString? role;
  [CEReactions, Reflect="aria-activedescendant"] attribute Element? ariaActiveDescendantElement;
  [CEReactions, Reflect="aria-atomic"] attribute DOMString? ariaAtomic;
  ... 48 more [Reflect="aria-*"] attributes ...
  [CEReactions, Reflect="aria-valuetext"] attribute DOMString? ariaValueText;
  // interface mixin ARIANotifyMixin, wai-aria.idl:67:17
  undefined ariaNotify(DOMString announcement, optional AriaNotificationOptions options = {});
  // interface mixin Animatable, web-animations.idl:126:17
  Animation animate(object? keyframes, optional (unrestricted double or KeyframeAnimationOptions) options = {});
  sequence<Animation> getAnimations(optional GetAnimationsOptions options = {});
};
```

## Sketch: the binding generator

For whoever builds Bindings once the interpreter (#207) has an embedding API. Not built; nothing here depends on it.

Input: an `IDLModel` over the IDL the browser implements, with no errors but the listed ones. The generator should refuse to run on new errors, and map `WindowProxy` to `Window` and the SVG aliases to their geometry interfaces itself, since the IDL does not.

Per interface, following [JavaScript binding](https://webidl.spec.whatwg.org/#javascript-binding):

- The [interface object](https://webidl.spec.whatwg.org/#interface-object): a host function that throws unless the interface has constructor operations, in which case it runs [overload resolution](https://webidl.spec.whatwg.org/#js-overloads) over them; its `prototype`, `length`, `name`, its constants, and its static attributes and operations. Skipped for `[LegacyNoInterfaceObject]`; aliased for `[LegacyWindowAlias]`; extra factory functions for `[LegacyFactoryFunction]`.
- The [interface prototype object](https://webidl.spec.whatwg.org/#interface-prototype-object), whose prototype is the parent interface's (or `%Object.prototype%`), with constants, an accessor pair per attribute ([attributes](https://webidl.spec.whatwg.org/#js-attributes): the getter checks `this` is a platform object implementing the interface, calls the implementation, converts the result; the setter converts the argument, or forwards for `[PutForwards]`, or redefines for `[Replaceable]`), a method per operation identifier ([operations](https://webidl.spec.whatwg.org/#js-operations), with overload resolution when overloaded), `toString` for a stringifier, `toJSON` for `[Default]`, `@@iterator` and friends for iterable, async iterable, maplike and setlike declarations, and `@@unscopables` for `[Unscopable]` members. `[LegacyUnforgeable]` members go on the instance instead. A `[Global]` interface puts its members on the global object itself.
- Members are taken from `IDLMergedInterface.members`, whose origins say which partial or mixin each came from; exposure (`[Exposed]`, `[SecureContext]`, `[CrossOriginIsolated]`) is the member's, else its origin's, else the interface's.
- Conversions, per [JavaScript type mapping](https://webidl.spec.whatwg.org/#js-type-mapping): one Swift function per IDL type kind from a JavaScript value (ToNumber with `[Clamp]`/`[EnforceRange]` for integers, ToString for strings with `[LegacyNullToEmptyString]`, the brand check for interfaces, iterating for sequences, property enumeration for records, the callable check for callback functions, dictionary conversion in member order with defaults, union conversion in the specification's order) and one back. Generate these per type, not per member: the same type appears thousands of times. `IDLModel.resolvingTypedefs(_:)` gives the type to convert to; `IDLConstantValue.integerValue` gives default values.
- Dictionaries become Swift structs, enumerations Swift enums with their string values, callback functions and callback interfaces a wrapper that holds a persistent root to the JavaScript function.

What it needs from the interpreter's embedding API (see `Packages/JSHeap/AGENT.md`, "Contract" and "How the DOM is expected to hold wrappers"): `makeHostFunction` with a function number in the embedder's table and a data value, so one generated table of Swift functions serves every attribute and operation; `makeObject(prototype:)` and `defineOwnProperty` to build interface and prototype objects; `setHostData(_:of:)` and `hostData(of:)` to tie a wrapper to its implementation; the `HostTracer` hook in `collectGarbage(hostTracer:)`; persistent roots for callbacks; weak references for the wrapper cache; and from the interpreter: calling a JavaScript function from Swift, throwing a `TypeError` or `DOMException` into JavaScript, creating and resolving promises, and a realm to hang each interface object on.

DOM wrappers, as `Packages/DOM/AGENT.md` and `Packages/JSHeap/AGENT.md` describe: a wrapper is an ordinary object whose host data is its `NodeID`; the brand check reads the host data and asks `DOMTree` for the node's kind, which gives its most derived interface; Bindings keeps a per-tree table from `NodeID` to a weak reference, so the same node always yields the same object; during a collection the tracer marks every wrapper of a tree whose root was reached. Generated getters such as `Node.parentNode` call `DOMTree` with the `NodeID` and wrap the `NodeID` they get back.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **The conformance report gets the three ratchets that count files**: "wpt interfaces parse", "webidl2.js syntax", and "webidl2.js invalid", under "JavaScript", the area of the language Web IDL binds to. The validation ratchet lists errors, not files, and has no total to report: its 166 errors are departures in upstream's IDL, not failures here.
- Validation errors in WPT's `interfaces/` are ratcheted one error per line, not one file per line, because `html.idl` and others have a known error that would otherwise hide every new one.
- Rules are applied as the specification's text says, even where upstream IDL departs from it (`[SameObject]` on `FrozenArray`, `{}` defaulting a `record`, `WindowProxy` as a type). Rejected: loosening rules to match common practice, because the point of the validator is to say where IDL and the specification disagree; the listed errors say what the binding generator must work around.
- A setter's or deleter's matching getter may be inherited: `HTMLOptionsCollection` has an indexed setter and inherits its indexed getter from `HTMLCollection`, and an object implementing it has both.
- A default value for a union type is accepted when it suits any of the flattened member types; a string default is accepted for a union with a string or enumeration member. The specification only describes the non-union cases.
- Extended attributes Web IDL defines are checked for where they appear and which syntax they take, from a table with one entry per attribute; the old names Web IDL renamed (`[TreatNullAs]`, `[NamedConstructor]`, `[Constructor]` and the rest, from its sections' old identifiers) are errors naming the replacement; those other specifications define (HTML's `[CEReactions]`, `[HTMLConstructor]`, `[Reflect]` family, `[Serializable]`, `[Transferable]`, and WebGL's `[WebGLHandlesContextLoss]`) are recognized by name only; any other is a warning. Rejected: guessing where other specifications' attributes may appear.
- A mixin's members are type-checked once, with the mixin, and an interface's members with the interface; rules about an interface as a whole (duplicates, overloads, stringifiers, special operations) run over the merged interface, mixins included. Diagnostics are deduplicated and sorted by location.
- The merged model keeps where each member came from (`IDLMemberOrigin`) and each partial's extended attributes, since exposure and secure-context rules apply per partial and per mixin.
- When definitions conflict, the first fragment's wins and the later one is reported; fragments are taken in the order given (the tests sort WPT's files by name).
- Distinguishability treats an identifier that names nothing as distinguishable from everything, so an unknown type gives one error, not one per union it is in.
- `IDLConstantValue.integerValue` gives an `integer` token's value as an `Int128`, which holds every IDL integer type's range; range checks use it.
- An extended attribute that the grammar accepts but that matches none of the specification's syntaxes (such as `[X=(1.5)]` or `[X=("a", "b")]`) is kept with an `.unrecognized` value and reported as an error with the rule `extended-attribute-syntax`. Its definition still parses. Rejected: a warning, because a binding cannot interpret it; a syntax error that drops the definition, because the grammar accepts it.
- The extended attribute syntaxes are those the specification now lists: no arguments, argument list, identifier, string, integer, decimal, wildcard, identifier list, integer list, named argument list. The parser first collects an extended attribute's tokens by the generic `ExtendedAttribute` production, as the grammar says, then sorts them into a syntax with a parser over just those tokens.
- `stringifier DOMString ();` is a syntax error: the current grammar's [StringifierRest](https://webidl.spec.whatwg.org/#prod-StringifierRest) only allows `;` or an attribute. webidl2.js still accepts it; its two syntax cases that use it are expected failures.
- After a syntax error the parser skips to the `;` that ends the definition (the first one outside brackets) and goes on, so one parse reports an error in each broken definition. A definition with a syntax error is left out of the fragment. A syntax error at the end of the input is placed at the last token, where the missing text belongs.
- The model keeps numbers as the text they were written with (`.integer("0x1F")`), since an `unsigned long long` constant does not fit an `Int64` and a decimal does not round-trip through `Double`. Converting to the constant's type is the binding's job.
- Identifiers drop one leading underscore, as [Names](https://webidl.spec.whatwg.org/#idl-names) says; `IDLWriter` adds one back when a name would otherwise read as a keyword or starts with an underscore.
- Locations point at a definition's or member's identifier, or at its first keyword when it has none (constructors, iterable declarations, `stringifier;`). Columns count Unicode scalar values.
- The model's types are prefixed `IDL` (`IDLInterface`, `IDLDictionary`, `IDLType`) so they do not collide with Swift's `Dictionary` or with other packages' `Attribute` and `Namespace`.
- Fixtures are `Tests/Fixtures/<Kind>/name.webidl` with the expected listing next to them (`.tokens` for the lexer, `.parsed` for the parser: the definitions written back with locations, then the diagnostics; `.merged` and `.diagnostics` for the model). `WEBIDL_RECORD_FIXTURES=1` writes a missing listing; `CONFORMANCE_RATCHET=record` writes the expected-failure lists.
