// FormData: an ordered list of entries whose values are strings or Files. Made from a form
// element is not here yet; the constructor takes no form.
// https://xhr.spec.whatwg.org/#interface-formdata
(function (native, bindings) {
  "use strict";

  const lists = bindings.sharedWeakMap("formDataLists");

  function list(formData) {
    const found = lists.get(formData);
    if (found === undefined) throw new TypeError("Illegal invocation");
    return found;
  }

  // https://xhr.spec.whatwg.org/#create-an-entry
  function entry(name, value, filename, argumentCount) {
    const key = bindings.usvString(name);
    const blob = bindings.blobState(value);
    if (blob === undefined) {
      if (argumentCount > 2) throw new TypeError("A filename needs a Blob value");
      return [key, bindings.usvString(value)];
    }
    const file = bindings.fileState(value);
    if (file !== undefined && filename === undefined) return [key, value];
    let fileName = "blob";
    if (filename !== undefined) fileName = bindings.usvString(filename);
    else if (file !== undefined) fileName = file.name;
    const lastModified = file !== undefined ? file.lastModified : Date.now();
    return [key, bindings.makeFile(blob.bytes, fileName, blob.type, lastModified)];
  }

  function needs(count, given, method) {
    if (given < count) throw new TypeError(`FormData.${method} needs ${count} arguments`);
  }

  class FormData {
    constructor(form = undefined, submitter = undefined) {
      if (form !== undefined) throw new TypeError("FormData from a form is not supported");
      lists.set(this, []);
    }

    append(name, value, filename = undefined) {
      needs(2, arguments.length, "append");
      list(this).push(entry(name, value, filename, arguments.length));
    }

    delete(name) {
      needs(1, arguments.length, "delete");
      const entries = list(this);
      const key = bindings.usvString(name);
      for (let index = entries.length - 1; index >= 0; index--) {
        if (entries[index][0] === key) entries.splice(index, 1);
      }
    }

    get(name) {
      needs(1, arguments.length, "get");
      const key = bindings.usvString(name);
      const found = list(this).find(([entryName]) => entryName === key);
      return found === undefined ? null : found[1];
    }

    getAll(name) {
      needs(1, arguments.length, "getAll");
      const key = bindings.usvString(name);
      return list(this).filter(([entryName]) => entryName === key).map(([, value]) => value);
    }

    has(name) {
      needs(1, arguments.length, "has");
      const key = bindings.usvString(name);
      return list(this).some(([entryName]) => entryName === key);
    }

    set(name, value, filename = undefined) {
      needs(2, arguments.length, "set");
      const entries = list(this);
      const replacement = entry(name, value, filename, arguments.length);
      const first = entries.findIndex(([entryName]) => entryName === replacement[0]);
      if (first === -1) {
        entries.push(replacement);
        return;
      }
      entries[first] = replacement;
      for (let index = entries.length - 1; index > first; index--) {
        if (entries[index][0] === replacement[0]) entries.splice(index, 1);
      }
    }
  }
  bindings.definePairIterable(FormData, "FormData", list);
  Object.defineProperty(FormData.prototype, Symbol.toStringTag, { value: "FormData", configurable: true });

  // For the Body mixin, which reads and makes the entry lists.
  bindings.formDataEntries = (object) => lists.get(object);
  bindings.makeFormData = function (entries) {
    const formData = new FormData();
    lists.set(formData, entries);
    return formData;
  };

  bindings.expose("FormData", FormData);
})
