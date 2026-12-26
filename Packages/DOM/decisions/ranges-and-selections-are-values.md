# Ranges and selections are values

Text selection in the Swift engine needs places in the DOM and the text between them, so this package has boundary points, their order (the standard's "position of a boundary point", step for step), `StaticRange` with its validity check, "contained", and the `Range` stringifier as `string(of:)` and `textParts(in:)` (which text nodes, which code units).
A `Selection` is the Selection API's anchor and focus, with its range and direction worked out against a tree.
All are plain values, like `NodeID`: they do not follow changes to the tree.
Rejected for now: live `Range` objects, which the insert, remove, split, and normalize algorithms must update (the standard's "live range" steps in each); nothing changes a page's tree yet while a selection is shown, and the selection's owner can drop it on any recorded change.
The range algorithms that change the tree (extract, delete, insert, surround) take the range they work on `inout` and set it as the standard's last steps set that live range, and collapse it where replacing the data of its one text node would; the other moves a live range makes are not made (an end in a text node that inserting splits stays in the first half), and no other range is updated (#2698).
When scripts run, live ranges go in the tree as a side table the mutation algorithms walk, and `Selection` holds one.
Range tests are written from the standard's algorithms: web-platform-tests' `dom/ranges` need a script engine.
