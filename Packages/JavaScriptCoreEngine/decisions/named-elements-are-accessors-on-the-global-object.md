# Named elements are accessors on the global object

A browser puts the window's named properties on an object in the global's prototype chain.
JavaScriptCore refuses to change a global object's prototype ("immutable prototype object"), even through `JSObjectSetPrototype`.
So before each script runs, every ID in the document gets a configurable accessor on the global unless the global already has that name; a script's own `var`, `let`, `function`, or assignment of the name replaces it.
An element given an ID during a script is not reachable by name until the next script.
