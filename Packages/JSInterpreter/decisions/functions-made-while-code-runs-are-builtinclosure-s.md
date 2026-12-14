# Functions made while code runs are `BuiltinClosure`s

A resolving function, a capability executor, and the like register their Swift function once per runtime (`closureNumbers`) and carry what they captured in their host function data, as an object with internal slots (a resolve and a reject function share one record, so [[AlreadyResolved]] is one value).
Rejected: registering a closure per function made, which grows the host function table with every promise.
