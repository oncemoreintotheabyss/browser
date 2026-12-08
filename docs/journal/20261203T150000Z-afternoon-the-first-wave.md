# Afternoon: the first wave

Eight agents started at once, one package each: the HTML tokenizer, the CSS tokenizer, the JavaScript lexer, URL parsing, text encoding, numeric conversions, the DOM, and the app on WebKit. Within about an hour and a half all eight had landed their scope. Two early lessons:

- **CI was the bottleneck.** Every change ran its macOS builds three times (on the pull request, in the queue, and on `main`), and merges took 15 to 25 minutes with eight agents queueing. CI moved to building once, in the merge queue.
- **Agents ran into the same lint conflicts independently.** SwiftLint rules that contradict `swift format` were turned off, and the shared guidance in `AGENT.md` grew from each agent's report.

The DOM agent chose the node storage by benchmarking four designs; the URL agent measured Foundation's `URL` against the standard's tests (399 of 915) before deciding to write a parser; the text encoding agent covered every encoding in the standard. As each agent finished, the next task in that area started: the HTML tree builder, the JavaScript parser, the display list and rasterizer, text on CoreText, selectors, the computed style contract and layout, and the JavaScript heap and garbage collector.
