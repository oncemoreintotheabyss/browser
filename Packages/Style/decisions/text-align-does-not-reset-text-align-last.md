# text-align does not reset text-align-last

CSS Text 3 makes `text-align` a shorthand of `text-align-all` and `text-align-last`, so a later or nested `text-align: center` would reset `text-align-last` to `auto`.
Ours are two separate longhands, as in the system's WebKit, which keeps an earlier or inherited `text-align-last`.
Following the spec was rejected for now: no upstream test covers it, and pages are written for what ships.
Only WebKit was asked; #4268 is to check the other engines first.

Layout follows WebKit in the same way for a line that cannot be stretched: under `text-align-last: justify` a lone word stays at the start edge, where the spec centers it.
