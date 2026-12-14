# Mixed Content aborts insecure downloads from secure pages

(issue 670): a navigation that turns into a download, or a download link, is dropped without a download when the document shown when it started has a potentially trustworthy URL and any URL in the response's URL list does not (`WebSecurity`'s `shouldAbortNavigationOrDownload`, section 5.2), so a redirect through `http` that ends on `https` is caught too (issue 703).
A download link to an insecure URL is not fetched at all.
A blocked download is listed in the state `.blocked`, and Keep (`retry()`) fetches it without the check (issue 704, the owner's choice, as Chrome and Firefox offer).
Rejected: aborting top-level navigations to `http` pages; section 5.2 aborts only downloads, as browsers do.
