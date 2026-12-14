# `contentView` is `AnyView`, not an associated type

The app holds pages from different engines in one collection, so it works with `any Page`; an associated view type would have to be erased at every use site anyway.
Rejected: `associatedtype Content: View`.
