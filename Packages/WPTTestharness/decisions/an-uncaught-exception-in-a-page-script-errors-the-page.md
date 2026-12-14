# An uncaught exception in a page script errors the page

A browser reports it to the harness, which errors; the realm hands it to the caller instead, so the adapter adds the harness case.
A `TypeError` from an API the bindings lack is a failure of ours, not a skip.
