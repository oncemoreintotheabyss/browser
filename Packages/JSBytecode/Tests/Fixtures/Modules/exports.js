export var counter = 1;
export let [first, second] = [2, 3];
export function increment() {
  counter += 1;
}
export class Point {}
export { counter as count, first as "first name" };
export default function () {
  return counter;
}
