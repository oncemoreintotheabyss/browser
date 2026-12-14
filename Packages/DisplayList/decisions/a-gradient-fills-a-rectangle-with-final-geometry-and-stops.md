# A gradient fills a rectangle with final geometry and stops

`fillGradient` takes a rectangle and a `Gradient` whose geometry is in the list's coordinates and whose stops are final: offsets from 0 to 1, in order.
Everything CSS adds (gradient lines from angles and corners, `closest-side` and the other sizes, stop positions in lengths, missing positions, repeating gradients) is the producer's, so a rasterizer only draws.
Interpolation is premultiplied sRGB, CSS's for gradients without an interpolation color space.
Rejected: CSS's own gradient syntax in the list (every consumer would reimplement CSS Images); a repeat flag (a repeating gradient is its stops spread over the painted area, which Paint knows and a rasterizer would have to work out again); separate commands per kind (the clip, the stops, and the extend rules are shared).
Not covered: interpolation in other color spaces and hue methods, and dithering.
