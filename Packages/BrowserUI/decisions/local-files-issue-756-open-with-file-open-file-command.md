# Local files (issue 756) open with File › Open File… (Command-O), by a drop on the window or its address bar, or by typing an absolute path

The app stays sandboxed: it reads a picked or dropped file (holding its security-scoped access until it quits) and anything in Downloads, but a typed path elsewhere fails, and so do a picked page's relative images and stylesheets.
Rejected: leaving the sandbox, which would let a hostile page reach every file the user can read.
The chooser needs the app's `com.apple.security.files.user-selected.read-only` entitlement; without it the panel silently never appears.
