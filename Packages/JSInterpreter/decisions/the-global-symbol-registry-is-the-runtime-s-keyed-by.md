# The global symbol registry is the runtime's, keyed by code units

Its symbols are persistent roots: a registered symbol never dies, as the specification's CanBeHeldWeakly assumes.
