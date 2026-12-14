# Timers are scheduled by the page through a small protocol

A realm's `setTimeout()` needs the page's event loop, and `EventLoop` gives an engine its context only while the loop itself runs the engine, which a script run from the parser is not.
`TimerScheduling` asks the page only to say when a timer is due; the engine keeps the handler.
The app backs it with `EventLoop` (#422); a test runner can back it with a clock of its own.
Rejected: making realms `EventLoop` engines now, which needs the page glue to run every script inside the loop first.
