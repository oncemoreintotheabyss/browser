# Intl

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The algorithms of ECMA-402, the ECMAScript Internationalization API, as plain Swift values with no dependency on the JavaScript engine.
JSInterpreter depends on this package and makes the `Intl` objects; this package never sees a JavaScript value.

What exists:

- `LanguageTag`: a Unicode BCP 47 locale identifier, parsed by UTS 35's `unicode_locale_id` grammar with ECMA-402's IsStructurallyValidLanguageTag, and its canonical syntax.

Not yet: replacing aliases from CLDR's data (the rest of CanonicalizeUnicodeLocaleId), locale negotiation, and the formatters.

## Contract

- `LanguageTag(parsing:)` returns nil for a string that is not a structurally valid language tag, where ECMA-402 throws a RangeError.
  Its parts are `identifier` (`LanguageIdentifier`: language, script, region, variants), `unicodeExtension` (`UnicodeExtension`: attributes and `UnicodeKeyword`s), `transformedExtension` (`TransformedExtension`: an optional `LanguageIdentifier` and `TransformedField`s), `otherExtensions` (`OtherExtension`), and `privateUse`.
- Every subtag is stored in lowercase; `description` writes canonical case (a titlecase script, an uppercase region).
- `canonicalSyntax` puts variants, attributes, keywords, and fields in order, drops repeated attributes and keys, and leaves out a keyword's value of `true`.

## Conformance

test262's `intl402` defines done.
It needs a JavaScript engine, so it runs in JSInterpreter, under that package's ratchet; this package has unit tests only.
How many pass is on [the conformance site](https://oncemoreintotheabyss.github.io/spec/).

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
