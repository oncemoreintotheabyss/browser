# Scripts are read only from the folders the package fetched, when it names them

The web-platform-tests checkout a package counts in is a cache that every package fetches its folders into, so a helper script one package fetches is there for every other package's counts too.
A count read through it changed when another package started fetching a folder, with no change to the package counted (issues 1831 and 1835).
`WPTTestFile` and `WPTTestDirectory` take the folders the package fetched (`fetchedFolders`), and a file outside them is read as missing: its script is "did not find", the count a lower bound, as on a machine whose cache has only that package's folders.
The owner chose this over having each package fetch every folder its files load and re-measure all of them together: that change crosses packages in one pull request, and the next helper folder anyone fetches would start it again.
The list is optional, so packages move onto it one pull request at a time, each re-measuring its own counts.
Reading the list from the package's `script/bootstrap` was rejected: it is a shell script, and parsing it would tie this package to how bootstraps are written.
