# The register file is the heap's root stack

A frame's registers are a window of it, grown on call and shrunk on return, so every value a frame holds is a root and a safepoint needs no stack map.
Safepoints are at back edges, calls, and returns; nothing allocates in between that needs a root, because allocation never collects.
