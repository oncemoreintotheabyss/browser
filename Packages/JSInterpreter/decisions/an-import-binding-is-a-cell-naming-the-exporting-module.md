# An import binding is a cell naming the exporting module's environment and slot

An import binding's slot in the importing module's environment holds a cell: a one-slot environment whose parent is the exporting module's environment and whose slot holds the number of the exported binding's slot there.
The compiler reads an import with `getSlot` and then `getImport`, which follows the cell and throws a ReferenceError while the binding there is uninitialized, so the binding stays live and its temporal dead zone is the exporter's.
A namespace import, or a named import that resolves to a namespace, gets a cell too, pointing at a one-slot environment holding the namespace object, so every import is read the same way.
Rejected: making `getSlot` recognize a cell, which costs every slot read a check.
Rejected: a new kind of heap cell in JSHeap, which needs a JSHeap change for something an environment already does.
