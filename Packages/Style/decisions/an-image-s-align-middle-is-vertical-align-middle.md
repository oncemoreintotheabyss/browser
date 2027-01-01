# An image's align=middle is vertical-align: middle

HTML asks for an image with `align=middle` or `align=center` to have its vertical middle on its parent's baseline.
No CSS value does that: `vertical-align: middle` puts the middle half an x-height above the baseline.
We use `vertical-align: middle`, the nearest value, for `middle` and `center` as for `absmiddle` and `abscenter`, where HTML asks for exactly it.
Rejected: a value of our own in the contract, which Layout would have to support and scripts could read back from `getComputedStyle`.
