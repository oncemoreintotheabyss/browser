# Intrinsics made by installers live in `Realm.intrinsics`

`realm[.mapPrototype]` and the rest are a keyed table, so a new family adds an `Intrinsic` case rather than a field and an argument to CreateRealm's initializer.
