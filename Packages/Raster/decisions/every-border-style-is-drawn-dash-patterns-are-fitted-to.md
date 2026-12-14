# Every border style is drawn; dash patterns are fitted to their side

Each side is painted in its own style inside the group described below, so styles can differ per side and all of them follow rounded corners.

- `double`: the side's color, with the middle third of the width cleared.
  A side thinner than 3 CSS pixels is solid, since it has no room for a gap.
- `inset`, `outset`: the top and left sides in one shade and the bottom and right in the other.
  The dark shade is two thirds of each color component; the light shade is the color itself.
- `groove`, `ridge`: the outer half of the width as `inset` and the inner half as `outset`, or the reverse.
- `dashed`: a stroke along the middle of the band, dashes three times the side's width, a whole dash at each end and the gaps (about as long as a dash) stretched to fit; a side too short for two dashes is one (`BorderPattern`).
- `dotted`: the same stroke with round dots as wide as the side, a whole dot at each end, spread evenly about a dot apart.

A side's length for fitting is along the middle of its band, its straight part and half of each corner's curve (Ramanujan's approximation of a quarter ellipse), since the joins cut the corners about in half; the pattern still starts from the middle of the side, so `phase` puts a dash, a dot, or the middle of a gap there.

A side's stroke is two paths that start at the middle of the side and run outward through the whole corner at each end (`BorderSideLine`); the side's region trims them at the joins.
Starting in the middle makes the pattern symmetric without measuring the length of a curve.

Limits: CSS leaves all of these proportions to the browser.
On a rounded corner the half-arc length is an approximation, so a dash there can end a little short of or past the join.
Where a rounded corner joins sides of different widths, dots (which are as wide as their own side) do not fill the band.
Browsers lighten very dark colors so that a black groove is still visible; here black stays black and the two halves look the same.
