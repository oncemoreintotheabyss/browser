# One enum with labelled values, and the compiler's `Codable`

`Command` is an enum whose cases carry labelled values, and nothing in the package writes `init(from:)` or `encode(to:)`.
The JSON then follows from the declarations and cannot drift from them.
Rejected: a `"type"` key with flattened fields, and arrays for points and rectangles.
Both are shorter to write by hand, but need hand-written coding for every type, which is the code most likely to be subtly wrong in a contract.
Rejected: optional keys with defaults (alpha, color space, radii); a fixture that leaves things out teaches a reader less than one that spells them out.
