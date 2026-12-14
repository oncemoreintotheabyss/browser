# `createElement` carries the form element pointer, not a form association

Whether an element is associated with the open form depends on DOM facts (is it form-associated, is it listed with a `form` attribute, is it in the same tree).
The builder reports `formOwner` when its own side of the conditions holds and the consumer checks the rest.
Rejected: an `associateForm` event, which would need the builder to know which elements are form-associated.
