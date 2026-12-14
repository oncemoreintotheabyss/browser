const encoder = new TextEncoder();
const destination = new Uint8Array(4);
const result = encoder.encodeInto("aé😀", destination);
console.log(encoder.encode("h\ud800").join(","), result.read, result.written,
  destination.join(","));

const blob = new Blob(["﻿b", new Uint8Array([0xC3, 0xA9])]);
blob.text().then((text) => console.log(text.length, text));
