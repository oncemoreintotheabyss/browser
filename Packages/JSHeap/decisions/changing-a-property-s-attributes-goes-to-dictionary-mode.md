# Changing a property's attributes goes to dictionary mode

Rejected for now: "reconfigure" transitions in the shape tree, which would keep frozen and sealed objects shared.
`Object.freeze` on a shaped object therefore makes it a dictionary.
Add the transition when profiles show frozen objects on hot paths.
