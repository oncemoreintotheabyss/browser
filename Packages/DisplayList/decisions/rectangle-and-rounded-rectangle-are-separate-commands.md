# Rectangle and rounded rectangle are separate commands

`fillRectangle` and `pushClip` take a `Rectangle`; the rounded forms take a `RoundedRectangle`.
Rejected: only the rounded form, with zero radii meaning square.
Most boxes on most pages are square, and the square form is what keeps a command small and lets a rasterizer take its fast, pixel-exact path without inspecting radii.
