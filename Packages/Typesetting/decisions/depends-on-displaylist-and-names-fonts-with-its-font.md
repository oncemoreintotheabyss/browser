# Depends on `DisplayList` and names fonts with its `Font`

`ResolvedFont` and everything shaped from it carry `DisplayList.Font`.
Rejected: this package's own font reference with a documented one-to-one mapping.
The mapping would have to change every time `DisplayList.Font` does, and until someone noticed, text would be measured with one font and drawn with another.
`DisplayList` is plain data with no dependencies of its own, so the cost is one more package in Layout's graph.
A file that imports this package and SwiftUI does not see two `Font`s unless it also imports `DisplayList`.
