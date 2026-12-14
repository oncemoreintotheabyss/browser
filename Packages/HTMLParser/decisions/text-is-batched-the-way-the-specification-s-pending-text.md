# Text is batched the way the specification's "pending text" is

Character tokens that go to the same insertion location are collected and sent as one `insertText`.
The builder flushes before every other event, so events are always in tree order.
The consumer does the final step, appending to a preceding text node.
