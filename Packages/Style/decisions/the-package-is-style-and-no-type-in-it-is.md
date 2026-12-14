# The package is `Style`, and no type in it is named `Style`

Neither Foundation nor SwiftUI declares a type named `Style` (checked by compiling a reference to one against both), so `import Style` next to them is unambiguous.
No type here takes the module's name either, for the reason `StyleOutput` gives: a type named like its module makes `Style.X` mean a member of the type.
