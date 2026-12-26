# Collections are snapshots

`childNodes`, `children`, and `getElementsBy*()` are made when read and do not follow the tree (#1384).
So `childNodes` is a new object on each read rather than [SameObject], and a property a script sets on one is gone on the next read.
