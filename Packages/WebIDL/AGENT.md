# WebIDL

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

A parser for [Web IDL](https://webidl.spec.whatwg.org/), the interface definition language of every web standard, producing a plain-data model of IDL definitions. It is the base for the JavaScript bindings (the plan's J11 and J12), and for DevTools and documentation. It does not generate bindings and does not depend on the JavaScript engine.

The parser follows the LL(1) grammar of the specification's [IDL grammar](https://webidl.spec.whatwg.org/#idl-grammar) appendix production by production. Each `parse<Production>` method in `Sources/WebIDL/Parser/` cites the production it implements; each file holds one family of productions.

## Contract

- `IDLParser(source:sourceName:).parse() -> IDLFragment`: the definitions of one IDL source, in source order, and its syntax errors as `IDLDiagnostic`s.
- The model, all `Sendable`, `Codable`, `Hashable` plain data: `IDLDefinition` (interface, interface mixin, callback interface, callback function, namespace, dictionary, enumeration, typedef, includes statement), `IDLMember` (constant, attribute, operation, constructor, `stringifier;`, iterable, async iterable, maplike, setlike), `IDLDictionaryMember`, `IDLArgument`, `IDLType` (with nullability and annotations), `IDLExtendedAttribute` (each syntax a case of its `Value`), `IDLConstantValue`, `IDLDefaultValue`. Definitions, members, arguments and extended attributes carry a `SourceLocation`.
- `IDLWriter` writes definitions back as IDL text, one member per line, optionally with each line's source location; the model's types are `CustomStringConvertible` as IDL.
- `Lexer` and `Token` are public for tools that want the tokens.

It consumes nothing from other packages.

## Conformance

`script/bootstrap` fetches two suites:

- web-platform-tests' `interfaces/`, at the commit the other packages pin (`81d7e265`). It holds the IDL of every standard, copied from `@webref/idl`. `WPTInterfacesParseTests` parses every `.idl` file; files that do not parse are listed in `Tests/ExpectedFailures/wpt-interfaces-parse.txt`.
- [webidl2.js](https://github.com/w3c/webidl2.js) (MIT licensed) at `f4ceaded`, its `test/syntax` and `test/invalid` folders. `WebIDL2CorpusTests` checks that each file in `test/syntax/idl` parses (`webidl2-syntax.txt` lists the ones that do not), and that each file in `test/invalid/idl` gives an error on the line webidl2.js's baseline names (`webidl2-invalid.txt` lists the ones that do not).

After making cases pass, run `WEBIDL_TIGHTEN_RATCHET=1 script/test` to drop them from the lists. A new failure must be fixed, not listed.

### Totals

WPT `interfaces/`: 362 files, 3765 definitions. 360 files parse.

The two that do not, `mediacapture-surface-control.idl` and `webrtc-ice.idl`, declare a `constructor()` in a partial interface, which the grammar does not allow ([PartialInterfaceMember](https://webidl.spec.whatwg.org/#prod-PartialInterfaceMember) has no `Constructor`).

webidl2.js: 64 of 68 valid files parse; 82 of 102 invalid files are rejected on the right line. The valid files that do not parse use syntax the specification has since dropped or never had: `stringifier DOMString ();` (stringifier operations), and extended attributes whose right-hand side is a list of strings or decimals. The invalid files not yet rejected are those whose errors are validation rules, which come with the validator.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- An extended attribute that the grammar accepts but that matches none of the specification's syntaxes (such as `[X=(1.5)]` or `[X=("a", "b")]`) is kept with an `.unrecognized` value and reported as an error with the rule `extended-attribute-syntax`. Its definition still parses. Rejected: a warning, because a binding cannot interpret it; a syntax error that drops the definition, because the grammar accepts it.
- The extended attribute syntaxes are those the specification now lists: no arguments, argument list, identifier, string, integer, decimal, wildcard, identifier list, integer list, named argument list. The parser first collects an extended attribute's tokens by the generic `ExtendedAttribute` production, as the grammar says, then sorts them into a syntax with a parser over just those tokens.
- `stringifier DOMString ();` is a syntax error: the current grammar's [StringifierRest](https://webidl.spec.whatwg.org/#prod-StringifierRest) only allows `;` or an attribute. webidl2.js still accepts it; its two syntax cases that use it are expected failures.
- After a syntax error the parser skips to the `;` that ends the definition (the first one outside brackets) and goes on, so one parse reports an error in each broken definition. A definition with a syntax error is left out of the fragment. A syntax error at the end of the input is placed at the last token, where the missing text belongs.
- The model keeps numbers as the text they were written with (`.integer("0x1F")`), since an `unsigned long long` constant does not fit an `Int64` and a decimal does not round-trip through `Double`. Converting to the constant's type is the binding's job.
- Identifiers drop one leading underscore, as [Names](https://webidl.spec.whatwg.org/#idl-names) says; `IDLWriter` adds one back when a name would otherwise read as a keyword or starts with an underscore.
- Locations point at a definition's or member's identifier, or at its first keyword when it has none (constructors, iterable declarations, `stringifier;`). Columns count Unicode scalar values.
- The model's types are prefixed `IDL` (`IDLInterface`, `IDLDictionary`, `IDLType`) so they do not collide with Swift's `Dictionary` or with other packages' `Attribute` and `Namespace`.
- Fixtures are `Tests/Fixtures/<Kind>/name.webidl` with the expected listing next to them (`.tokens` for the lexer, `.parsed` for the parser: the definitions written back with locations, then the diagnostics). `WEBIDL_RECORD_FIXTURES=1` writes a missing listing.
