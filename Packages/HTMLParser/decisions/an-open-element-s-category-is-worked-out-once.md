# An open element's category is worked out once

Whether it is in the special category and whether it bounds a scope are stored when the element is created, and "parsing template contents" is read off the stack of template insertion modes, which is not empty exactly when a template is open or is the context element.
Scope searches then cost one comparison per element.
For reference, a release build parsed 8.7 MB of ordinary markup into 1.6 million events in 1.1 s (about 8 MB/s) on an Apple Silicon Mac, measured once with a throwaway test; it was 2.0 s before this change.
Rejected for now: interning element names as integers, the likely next step for speed.
