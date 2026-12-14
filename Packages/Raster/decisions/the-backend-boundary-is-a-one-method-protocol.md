# The backend boundary is a one-method protocol

`Rasterizer` has one requirement, and `CoreGraphicsRasterizer` is one conformance.
A Metal backend is a second conformance, and callers that hold `any Rasterizer` do not change.
Resources are `CGImage` and font `Data`, which a Metal backend can also consume (it uploads one and builds glyph atlases from the other).
Rejected: a single free function, which leaves nowhere for a backend to keep a device, pipelines, or a glyph cache between renders.
Rejected: a drawing-primitive protocol (`fill`, `clip`, `drawGlyphs`) that backends implement beneath shared command handling; a GPU backend wants to batch and reorder whole lists, not be called once per primitive.
Known limit: the protocol returns pixels in memory.
A Metal backend that presents straight to a layer will want a second entry point that takes a drawable; that is an addition, not a change.
