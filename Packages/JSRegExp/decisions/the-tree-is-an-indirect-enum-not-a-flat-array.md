# The tree is an indirect enum, not a flat array

A pattern is small and built once; the matcher walks it once to compile.
Rejected: JSParser's flat node array, which pays off for millions of nodes, not dozens.
