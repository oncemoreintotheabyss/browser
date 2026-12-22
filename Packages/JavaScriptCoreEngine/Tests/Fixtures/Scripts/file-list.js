const thrown = (call) => {
  try {
    return String(call());
  } catch (error) {
    return error.name;
  }
};
const getter = (name) => typeof Object.getOwnPropertyDescriptor(FileList.prototype, name).get;
console.log(
  typeof FileList,
  thrown(() => new FileList()),
  FileList.prototype.item.length,
  getter("length"),
  FileList.prototype[Symbol.iterator] === Array.prototype[Symbol.iterator],
  thrown(() => FileList.prototype.item.call({}, 0)),
  Object.prototype.toString.call(FileList.prototype)
);
