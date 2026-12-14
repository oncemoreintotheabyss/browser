# Ideas taken from other engines

No code was copied.
Ideas, from public design documents and blog posts:

- NaN-boxing: JavaScriptCore's and SpiderMonkey's descriptions of their value encodings.
- Shapes with transition trees and inline caches validated against a shape: V8's "hidden classes" and SpiderMonkey's shapes.
- A separate indexed-element store that is dense, holey, or a dictionary: V8's "elements kinds".
- Handle scopes: V8's embedder guide.
  Weak callbacks for wrappers: Blink's Oilpan and V8's embedder tracing, in outline only.
- Latin-1 and two-byte strings, ropes, and an atom table for property keys: V8, JavaScriptCore, and SpiderMonkey ("atoms").
