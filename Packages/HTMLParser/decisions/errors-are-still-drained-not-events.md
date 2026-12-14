# Errors are still drained, not events

`HTMLTreeBuilder.takeParseErrors()` returns the tokenizer's errors and tree construction's own in the order they were found.
Rejected: a `parseError` event as the proposal had, because most consumers ignore errors and would pay for them in the event stream.
