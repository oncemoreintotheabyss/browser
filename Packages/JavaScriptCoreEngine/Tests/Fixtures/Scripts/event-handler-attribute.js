const descriptor = Object.getOwnPropertyDescriptor(XMLHttpRequestEventTarget.prototype, "onload");
const thrown = [() => descriptor.get.call({}), () => XMLHttpRequestEventTarget.prototype.onload].map((call) => {
  try {
    call();
    return "none";
  } catch (error) {
    return error.constructor.name;
  }
});
console.log(descriptor.get.name, descriptor.set.name, descriptor.set.length, thrown.join(" "));
