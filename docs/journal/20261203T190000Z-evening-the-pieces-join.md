# Evening: the pieces join

- **Milestone E-1:** HTML parsed into the real DOM, with a tool that prints the tree. 3,898 of 3,904 tree-construction tests pass through the real DOM.
- **Milestone E-3:** the cascade, with a tool that prints computed styles.
- **Milestone J-2:** the JavaScript interpreter, with a REPL running arithmetic, functions, and closures.
- **Milestones E-5 and E-6:** the project's own engine in a browser tab, next to WebKit. It loaded example.com, danluu.com, and `http://info.cern.ch`, followed links, and went back and forward.

Fetch's own HTTP/1.1 client was written without ever running against a real server (a live test was refused by the agent's permission settings) and worked on its first real use, in the app.

A conformance report, [`project/CONFORMANCE.md`](../../project/CONFORMANCE.md), now collects every package's pass counts: about 566,000 cases across HTML, CSS, JavaScript, text, URL and encoding, and networking.
