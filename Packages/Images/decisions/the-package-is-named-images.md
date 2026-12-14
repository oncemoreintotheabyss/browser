# The package is named `Images`

Plural, so it does not collide with SwiftUI's `Image`, and no type inside it is called `Image` or `Images`: a type with the module's name makes `Images.X` ambiguous, the trouble `DisplayList` has.
Foundation, ImageIO, and CoreGraphics declare no `Images`.
