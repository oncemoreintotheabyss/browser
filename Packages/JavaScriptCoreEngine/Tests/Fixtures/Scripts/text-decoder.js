const decoder = new TextDecoder();
console.log(decoder.encoding, decoder.fatal, decoder.ignoreBOM, String(decoder));

const bytes = new Uint8Array([0xEF, 0xBB, 0xBF, 0x68, 0xC3, 0xA9, 0xFF]);
console.log(decoder.decode(bytes), decoder.decode(bytes.buffer), decoder.decode().length,
  decoder.decode(new DataView(bytes.buffer, 3, 3)));

const streaming = new TextDecoder("utf8");
console.log(streaming.decode(new Uint8Array([0xE2, 0x82]), { stream: true }) +
  streaming.decode(new Uint8Array([0xAC])));

const japanese = new TextDecoder("csISO2022JP");
const first = japanese.decode(new Uint8Array([0x1B, 0x24]), { stream: true });
const second = japanese.decode(new Uint8Array([0x42, 0x30, 0x21, 0x1B, 0x28, 0x42]));
console.log(japanese.encoding, first.length, second,
  new TextDecoder("latin1").decode(new Uint8Array([0x80])));

const fatal = new TextDecoder("utf-16le", { fatal: true, ignoreBOM: true });
console.log(fatal.encoding, fatal.fatal, fatal.ignoreBOM,
  fatal.decode(new Uint8Array([0xFF, 0xFE, 0x61, 0x00])));

const errors = [];
for (const attempt of [
  () => new TextDecoder("nonsense"),
  () => new TextDecoder("replacement"),
  () => new TextDecoder("utf-8", { fatal: true }).decode(new Uint8Array([0xFF])),
  () => decoder.decode("text"),
  () => TextDecoder.prototype.decode.call({}),
]) {
  try {
    attempt();
    errors.push("none");
  } catch (thrown) {
    errors.push(thrown.constructor.name);
  }
}
console.log(errors.join(" "));
