# Resizing (#292), measured first with `ResizeBenchmark` (`long.html`, 137 KB, 900 by 700 at 2x, release, best of five): style 4.7 ms, layout 158 ms, of which breaking lines in Typesetting was 100 to 148 ms, paint 27 ms, the text index 0.7 ms, a whole render 194 ms

So restyling only when a media query's result or a viewport unit's value changes would save about 2% and was not done here; Typesetting now keeps each paragraph's width-independent analysis for the life of the page's measurer, which took line breaking to 37 ms, layout to 91 ms, and a render at a new width to 125 ms.
What is left is Layout's own work and building lines; reusing layout whose constraints did not change is Layout's.
Resizes are coalesced by rendering at most once at a time with the latest size winning, not by waiting for the size to settle, so a slow drag still shows a new layout every render.
The old rendering is kept, not scaled: browsers show the old layout clipped at the top left during a live resize, and scaling text makes it blurry.
A page renders only once its view has a size, so a restored tab no longer renders at 800 by 600 and then again; a page in a tab never shown renders nothing.
Rejected: debouncing resizes (a delay on every resize, for a cost the latest-wins render already bounds), and keeping an 800 by 600 guess.
