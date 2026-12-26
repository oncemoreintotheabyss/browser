# background-position is two longhands, background-position-x and background-position-y

CSS Backgrounds 4 makes `background-position` a shorthand of `background-position-x` and `background-position-y`, and `ComputedStyle` holds only longhands, so it has the two lists and not `backgroundPosition`.
Each list is repeated to the number of layers on its own, as every layer list is, so a declaration of one axis leaves the other as it was.
Rejected: keeping the list of pairs and having Style merge an axis declaration into it, which makes the cascade of one longhand depend on another.
`BackgroundPosition` stays as the pair type of one position, for `object-position` and gradients.
`x-start` and `x-end` compute to the physical edge they name, so the lists hold only length-percentages; web-platform-tests keeps the keyword for a single value, which is left as an expected failure, since browsers disagree and Paint would have to resolve it.
