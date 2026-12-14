# The samples' styled trees were checked against Style and replaced by its output

When Style landed, each sample's HTML was styled with `print-styles --json --width 400 --height 300` and compared with the hand-written tree.
Every difference but one was Style being right, so the trees are now Style's output:

- The `head` holds its `style` element and the white space text around it, and the white space between `head` and `body` is a text node of `html` (the parser's "after head" rules).
  The hand-written trees had left them out.
- The white space after `</body>` and `</html>` is all in the body's last text node, three line feeds, not two ("after body" processes white space with "in body" rules).
- `border: 2px dashed black` sets the border colors to black; the hand-written trees had left them at `currentcolor`, which drew the same.
- Named colors have their exact components (`tomato`'s green is 99/255, not 0.388), and `h2`'s margins are 0.83 × 24 as a double.

The one difference that is Style being wrong: `code` is `font-family: monospace` at the initial `medium`, which Style computes to 16 pixels.
Every browser gives `medium` monospace text 13 pixels (the default fixed-width font size).
`mixed-inline-text.json` keeps 13 by hand, the reference image shows 13, and the test that compares Style's output with the tree is a known issue until Style does the same.
Drawn from HTML, the sample is still within the text tolerance: only the six characters of `code()` and the period after them move.

The trees are kept rather than deleted, as the earlier decision planned: they test layout, paint, and raster apart from Style, and they are what the reference images are recorded from.
