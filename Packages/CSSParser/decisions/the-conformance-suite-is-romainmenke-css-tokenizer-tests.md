# The conformance suite is romainmenke/css-tokenizer-tests

It is a maintained corpus of CSS sources with the expected tokens as JSON, so it can be read from Swift directly.
Rejected: the `css/css-syntax` folder of web-platform-tests, because those tests are HTML pages driven by `testharness.js` that observe the tokenizer through the CSSOM, so they need a JavaScript engine and a DOM.
They become usable once the engine can run WPT.
Rejected: writing our own corpus only, because an independent one finds the mistakes we would repeat in our own.
