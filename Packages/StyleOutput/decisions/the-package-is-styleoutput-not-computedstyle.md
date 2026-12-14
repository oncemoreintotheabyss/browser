# The package is `StyleOutput`, not `ComputedStyle`

The working name was `ComputedStyle`, which is also the name of the main type.
`DisplayList` shows what that costs: inside any file that imports the module, `ComputedStyle.Display` would mean a member of the type, not of the module, so a name clash with another module can only be resolved with the module selector `ComputedStyle::Display`.
No type here is named `StyleOutput`, so `StyleOutput.Position` always works.
The name also says what the package is (what Style puts out) and leaves `Style` free for the package that does the cascade.
Rejected: `StyledTree` (the same clash with the other main type), `ComputedStyles` (one letter from the type).
