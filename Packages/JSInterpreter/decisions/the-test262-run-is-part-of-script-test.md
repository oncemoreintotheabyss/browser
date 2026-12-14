# The test262 run is part of `script/test`

It takes about 40 seconds in a debug build on threads with 256 MB stacks (the parser, the compiler, and nested run loops recurse), well under the minute the task allows.
Each run gets a fresh runtime, and the harness files are compiled once and shared.
