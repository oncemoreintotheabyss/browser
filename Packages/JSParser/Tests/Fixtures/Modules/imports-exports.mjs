import "a";
import b, * as c from "b";
import d, { e, f as g, "h i" as j } from "c" with { type: "json" };
export * from "d";
export * as k from "e";
export { b, c as l, d as "m n" };
export { o as p, if as else } from "f";
export var q = 1, [r] = [];
export function s() {}
export default class {}
await import("g", {});
import.meta.url;
