# Properties are physical longhands

`marginTop`, not `marginBlockStart`; `overflowX` and `overflowY`, not `overflow`.
The computed style has one slot per longhand and Style maps logical properties onto physical ones using `direction` and `writing-mode`, as the cascade specifies.
Rejected: storing flow-relative values, which is what a layout engine for vertical text would prefer; only `horizontal-tb` is laid out so far and the mapping can move later without changing the JSON.
