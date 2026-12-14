# An+B clamps A and B to the range of a 32-bit signed integer

CSS Values Level 4, section 4, says a value the implementation cannot represent is clamped to the closest one it can, not rejected; wpt's `css/selectors/nth-child-large-anplusb-clamp.html` expects `:nth-child(99999999999999999999)` to serialize as `:nth-child(2147483647)`, which is the range browsers keep.
Rejected: clamping to Swift's `Int`, which is spec-conforming but serializes differently from every browser and from wpt; and rejecting the value, as before, which drops the whole selector.
