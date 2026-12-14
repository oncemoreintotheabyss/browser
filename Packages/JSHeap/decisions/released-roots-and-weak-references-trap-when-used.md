# Released roots and weak references trap when used

Using a persistent root or weak reference after releasing it, or releasing it twice, is a precondition failure in every build.
These are embedder bugs that would otherwise silently name another slot.
