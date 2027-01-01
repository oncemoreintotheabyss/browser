# Event handler content attributes the parser set are read when an element's wrapper is made

The parser sets an element's attributes in the tree with no word to the bindings, so `EventHandlerAttributes.js` reads an HTML element's `on<type>` attributes when its wrapper is made, and the attribute change steps handle those a script sets or removes.
Every listener and every dispatch goes through a wrapper, so the handler's listener is added before any listener a script adds to the element, as HTML orders them.
Rejected: having the parser tell the bindings about each attribute, because the page parses outside the engine and the host does not hold the tree while it does.
Rejected: looking for the attributes at each dispatch, because the listener would then come after the script's own listeners.
Two kinds of attribute matter on an element no script reaches, so those elements get their wrappers before the next script or loading event: a body's or frameset's, which sets the window's handlers (#4144), and any at all when the page has a Content Security Policy check of them (#3687), whose violation HTML fires as the parser sets the attribute.
Rejected: making every such element's wrapper on every page, because without the check only the body's and frameset's can be told apart from one read later, and the walk over the whole tree comes before each script.
The compiled function is made with JavaScriptCore's `Function` constructor, kept before a page can replace it, after the text is checked to be a function body on its own, so the text cannot close the wrapper's function early.
