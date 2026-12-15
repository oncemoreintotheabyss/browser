# contrast-color() picks by WCAG 2.1's contrast ratio

CSS Color 5 leaves the contrast algorithm of `contrast-color()` to the user agent, and web-platform-tests accept white or black.
`ContrastColor` takes the color's gamut-mapped sRGB as opaque, computes its WCAG 2.1 relative luminance, and returns whichever of white and black has the higher contrast ratio with it, white on a tie.
Rejected: APCA, which is not a published standard and gives the same answer for most colors.
Rejected: compositing a translucent color over a backdrop first, since the function has no backdrop to composite over.
