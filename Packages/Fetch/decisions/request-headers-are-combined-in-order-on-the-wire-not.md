# Request headers are combined in order on the wire, not sorted

A request's header list goes out with each header "combined" into a new list (`HeaderList.combinedInOrder`): one line or field per name, in the place and with the case of its first header.
"Sort and combine" was rejected for the wire: it lowercases names and sorts them, while browsers send the page's case and order over HTTP/1.1, and `fetch/api/basic/request-headers-case.any.js` reads the first name's case back from the server.
Its `Set-Cookie` exception is for responses; a request's `Set-Cookie` headers are combined like any other.
