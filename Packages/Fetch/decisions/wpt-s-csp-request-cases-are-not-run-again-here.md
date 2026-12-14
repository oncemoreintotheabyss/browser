# WPT's CSP request cases are not run again here

`WebSecurity` ports `content-security-policy/` request checks into its own fixture; Fetch's tests check that main fetch calls the list (blocking, reporting, nonces, redirects), not the list's answers.
