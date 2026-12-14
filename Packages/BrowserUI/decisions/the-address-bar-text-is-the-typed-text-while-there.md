# The address bar text is the typed text while there is any, otherwise the page's URL, computed in the view model

Typed text is dropped on submit, on back, forward and reload, and when the field loses focus.
Rejected: copying the page URL into a stored string with `onChange`, which needs a view to keep the two in sync and cannot be tested without one.
