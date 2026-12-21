// META: script=/resources/WebIDLParser.js

test(() => {
  assert_equals(typeof WebIDL2.parse, "function");
}, "the server's WebIDL parser is loaded");
