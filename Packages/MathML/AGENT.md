# MathML

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

Where the parts of math go, as [MathML Core](https://w3c.github.io/mathml-core/) says: plan component E20, milestone E-15.
So far, the geometry of a fraction and of subscripts and superscripts, and the constants a math font's OpenType `MATH` table gives them.

It works on the sizes of boxes, not on elements or text.
Not here yet: anything that makes those boxes from a page (#433).
Not here ever: parsing (HTMLParser), `math-depth` and the font size it gives (Style), and shaping text (Typesetting).

## Contract

Exposed:

- `MathConstants(font:)`: a `CTFont`'s layout constants in CSS pixels, from its `MATH` table or MathML Core's fallbacks.
- `MathBox`: the size of a laid-out child around its baseline, and of its ink.
- `FractionLayout`: a numerator and a denominator placed by `math-style`, with or without a bar.
- `ScriptLayout`: a base with a subscript, a superscript, or both, placed by `math-shift`.
- `MathPlacement`: where a child goes, from the start of the math content and its baseline.

Consumed: `MathStyle` and `MathShift` from StyleOutput; CoreText, to read font tables.

## Conformance

web-platform-tests' `mathml`, most of it reftests and layout checks of whole pages, which need math in a page first (#433).
Counting it as not run yet is #917.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
