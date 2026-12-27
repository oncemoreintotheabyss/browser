// delete through an optional chain deletes the property, and is true when
// the chain short-circuits.
var o = { x: 0, y: { z: 1 } };
delete o?.x;
delete o?.["y"];
delete o.y?.z;
delete o?.y.z;
