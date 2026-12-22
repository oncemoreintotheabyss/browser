# navigator answers as Safari does on a Mac

NavigatorID's fixed members take the values HTML gives for its compatibility mode as Safari answers them: `appCodeName` "Mozilla", `appName` "Netscape", `product` "Gecko", `productSub` "20030107", `vendor` "Apple Computer, Inc.", and `vendorSub` "".
`platform` is "MacIntel" on every device, as Safari reports on a Mac (Apple silicon included) and on an iPad asking for desktop sites, so pages do not branch on a value no other browser on the platform sends.
`onLine` is always true: the realm cannot see the network's state.
Rejected: reading the platform from the system, which would need UIKit on iOS and would differ between the app's two targets.
`userAgent`, `appVersion`, and the languages wait for the host to give them, since Fetch owns the user agent string.
