# One virtual machine per engine, one context per realm

Every realm an engine makes shares its `JSVirtualMachine`: one heap and collector, as one browsing context group has.
Values must not cross between realms of different engines, which JavaScriptCore forbids anyway.
