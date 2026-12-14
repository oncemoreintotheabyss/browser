# Flow-relative properties cascade after a first pass for `writing-mode` and `direction`

Only when an element has a flow-relative declaration: the cascade runs once for `writing-mode`, `direction`, and custom properties, computes them, then maps each flow-relative declaration to its physical property and runs again, so `margin-inline-start` and `margin-left` cascade together by priority.
