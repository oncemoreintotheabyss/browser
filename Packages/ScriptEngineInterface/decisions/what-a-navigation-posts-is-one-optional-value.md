# What a navigation posts is one optional value

A `FrameNavigation` carries a `POSTResource`, a body with its content type, or nil for a GET, as HTML's navigate algorithm takes a "POST resource".
Forms submit with GET or POST only, so the method follows from whether there is one.
Rejected: a method, a body, and a content type side by side, which could disagree (a GET with a body, a POST without a content type), and which the page would have to check.
