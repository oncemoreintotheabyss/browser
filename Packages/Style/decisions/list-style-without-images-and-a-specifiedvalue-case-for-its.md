# `list-style` without images, and a `SpecifiedValue` case for its type

`list-style-type` and `list-style-position` are `StyleOutput` properties now (added for markers, as that package's Decisions and contract say).
`list-style-image` is not: `StyleOutput` has no images, so the shorthand matches `none` for it and makes a declaration with any other image invalid, as a browser without image markers would.
A `<string>` type needs a specified value of its own, so `SpecifiedValue` has a `listStyleType` case.
Adding a case to a public enum would break a switch over it in another package; none switches over `SpecifiedValue` (checked on main: `RenderPage` and `SwiftEngine` call only `StyleResolver.styleDocument`).
Counter style names are matched in ASCII lowercase when predefined and kept as written otherwise (CSS Counter Styles 3, section 3).
