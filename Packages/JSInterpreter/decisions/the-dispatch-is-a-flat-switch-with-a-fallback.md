# The dispatch is a flat switch with a fallback

The run loop's switch has the most frequent instructions, one line each; its `default` calls a second function with the rest, split again by group to stay within 50 lines per function.
A rare instruction pays a second switch; a frequent one pays nothing (see JSBytecode's decisions for the measurements).
