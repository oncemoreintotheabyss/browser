# Corner radii keep their percentages

`border-radius` and its four corners compute to `StyleOutput.CornerRadius`, a pair of length-percentages: percentages of the border box's width and height are Paint's to resolve, and so is scaling overlapping radii down (CSS Backgrounds 3, section 5.5).
An elliptical corner is a new `SpecifiedValue` case, `lengthPair`.
Not yet: the flow-relative corners (`border-start-start-radius` and the rest), which need new `LogicalProperty` cases mapped by writing mode.
