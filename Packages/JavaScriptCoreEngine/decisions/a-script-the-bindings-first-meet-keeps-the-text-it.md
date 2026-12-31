# A script the bindings first meet keeps the text it has as trusted

(#3927) Trusted Types' script text belongs to the element from its creation, set by the parser at its end tag.
The bindings note it when a `script` element's wrapper is made instead: a script `createElement()` made is empty then, and one the parser made still has its parser's text.
One that is inserted without ever being met, such as a sibling in a fragment, counts as unchanged.
What this misses is parser text changed before the element itself is met, by reaching its `Text` node with a `TreeWalker`, say.
Rejected: a hook in the parser, or a copy of every script's text after each parse, which every page would pay for to close a gap that needs a script to go out of its way.
Only pages whose host checks Trusted Types keep any text.
A blocked script counts as started, though the specification leaves it to be prepared again: mutations look for unstarted scripts, so it would report a violation at every one.
