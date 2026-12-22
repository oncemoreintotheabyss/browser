import implicit from "./defaults.js";
import { value, other as renamed } from "./values.js";
import * as namespace from "./values.js";
import "./effects.js" with { type: "json" };
export { value as reexported, namespace };
export { name } from "./names.js";
export * from "./all.js";
export * as all from "./all.js";
function read() {
  return value + renamed + implicit;
}
value = read(namespace);
