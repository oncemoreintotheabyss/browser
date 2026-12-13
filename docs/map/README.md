# The map

Three drawings, from far away to one step closer, and one about what the progress numbers mean. Back to [the system](../SYSTEM.md).

## From far away

One app, two rendering engines a tab can use (Apple's WebKit, and ours), and a JavaScript engine of our own that is not plugged in yet. The two blue plugs are what make swapping possible: the app only knows the engine plug, and our engine only knows the script plug.

![The app, the engine plug, WebKit and our engine, the script plug, JavaScriptCore and our JavaScript engine](1-world.svg)

## One step closer

Every package, placed by the job it does. Our engine is a pipeline: each stage turns one kind of data into the next, and the blue pills are those hand-offs. Two of them, the styled tree and the display list, are packages of their own, so the stages on each side could be built at the same time.

![Every package by stage, colored by status](2-engine.svg)

## What the progress numbers mean

[`project/CONFORMANCE.md`](../../project/CONFORMANCE.md) counts how many of the standards' own tests pass. Each area's percentage covers only the suites pointed at it, so a high number can mean "this one part is done", not "this area is done". HTML's number is the parser alone. The live numbers are on [the conformance site](https://oncemoreintotheabyss.github.io/browser/spec/).

![What each area's percentage counts and what it does not](3-conformance.svg)
