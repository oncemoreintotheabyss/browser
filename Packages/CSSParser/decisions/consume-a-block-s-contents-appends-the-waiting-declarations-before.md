# "Consume a block's contents" appends the waiting declarations before it returns

The current draft says "return rules" at the `}` or the end of the input without appending the declarations collected since the last rule, which read literally loses the declarations of every style rule.
This is taken to be an omission in the draft.
