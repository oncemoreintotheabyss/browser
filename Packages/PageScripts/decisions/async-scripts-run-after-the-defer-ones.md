# `async` scripts run after the `defer` ones

An `async` script runs when it has been fetched, in a task; here every script has been fetched before parsing, and there is no event loop yet (#422), so they run once parsing is done, in document order, after "the end" runs the `defer` scripts.
A browser could run one earlier, between the parser's tasks; no page may depend on either order.
