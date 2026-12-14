# `closeElement` is sent for every element popped off the stack of open elements

It is where the specification "finishes parsing the children" of an element, which is when a consumer processes a `style` or `title`, and it lets a consumer know an element is complete.
Rejected: sending it only for elements with children-parsed steps, which would put a list of such elements in this package.
