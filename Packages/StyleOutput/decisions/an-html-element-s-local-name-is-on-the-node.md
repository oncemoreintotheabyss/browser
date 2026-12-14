# An HTML element's local name is on the node, as a string

HTML's rendering section gives some elements boxes CSS cannot describe (a `fieldset`'s anonymous content box and rendered `legend`, later `button` and `details`), so Layout needs to know which element a box is.
The node carries the HTML local name, nil outside the HTML namespace, given when the element is added.
Rejected: a fieldset flag (one contract change per element); a closed enum of element kinds (the same, one case at a time); the namespace too (no rendering rule needs a foreign element's name yet).
Optional in JSON so existing fixtures stay valid; a fixture that leaves it out describes elements with no element-specific rendering.
