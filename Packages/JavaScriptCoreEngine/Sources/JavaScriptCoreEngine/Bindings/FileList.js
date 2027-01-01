// FileList: a fixed list of files, each also an indexed property. No script can make one;
// `bindings.makeFileList(files)` does, for what fills one (file inputs, drag and drop).
// https://w3c.github.io/FileAPI/#filelist-section
(function (native, bindings) {
  "use strict";

  const making = Symbol("making a FileList");
  const lists = bindings.sharedWeakMap("fileLists");

  function filesOf(list) {
    const files = lists.get(list);
    if (files === undefined) throw new TypeError("Illegal invocation");
    return files;
  }

  class FileList {
    constructor(token = undefined, files = []) {
      if (token !== making) bindings.illegalConstructor();
      lists.set(this, files);
      files.forEach((file, index) => {
        Object.defineProperty(this, index, { value: file, enumerable: true });
      });
    }

    item(index) {
      const files = filesOf(this);
      if (arguments.length < 1) throw new TypeError("item() needs an index");
      return files[Number(index) >>> 0] ?? null;
    }

    get length() { return filesOf(this).length; }
  }
  Object.defineProperty(FileList.prototype, Symbol.toStringTag, { value: "FileList", configurable: true });
  // An indexed getter and a length make a value iterator: Array's own.
  // https://webidl.spec.whatwg.org/#define-the-iteration-methods
  Object.defineProperty(FileList.prototype, Symbol.iterator, {
    value: Array.prototype[Symbol.iterator], writable: true, configurable: true
  });
  bindings.expose("FileList", FileList);

  // A list's files, of whatever realm it is, or undefined for any other object.
  bindings.filesOfList = (object) => lists.get(object);
  bindings.makeFileList =(files) => new FileList(making, Array.from(files));
})
