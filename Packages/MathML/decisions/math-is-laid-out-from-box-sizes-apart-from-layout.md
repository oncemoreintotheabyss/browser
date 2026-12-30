# Math is laid out from box sizes, apart from Layout

A fraction or a script layout takes the sizes of its children's boxes and gives back where each goes and the size of the whole.
Everything MathML Core says about `mfrac`, `msub`, `msup`, and `msubsup` is about those sizes, so it can be built and tested before any page has math, against a real math font.
Layout will lay the children out, ask this package where they go, and make the fragments (#433).

Rejected:

- Math formatting inside Layout: it would add a font table reader and a second specification to the package most others wait for.
- Taking the constants from Style: `math-style` and `math-shift` choose between constants, but which font gives them is known only once Typesetting has matched one.

A constant is read as its value alone.
Its device table, a correction for small sizes on low-resolution screens, is not used.
