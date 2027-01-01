# Each window keeps its own blob URL entries

File API has one blob URL store for the browser, and a page's `blob:` URL works in every window of its origin.
Each window's bindings keep the entries its document made, and the engine's windows share weak references to them, so one window finds another's.
Detaching a window clears its entries, as unloading its document does in the standard.
Rejected: one shared map of every URL.
An engine outlives its pages, and a top-level window is not detached when its page is replaced, so the map would keep every blob of every earlier page.
A top-level window's entries therefore go when it is collected, not at a moment a script could see.
An opaque origin's URLs work only in the window that made them, since every opaque origin is serialized the same.
An iframe or a popup that navigates itself to a `blob:` URL has the URL resolved by its parent or opener, which carries the navigation out, so an opaque one cannot navigate itself to its own URL.
