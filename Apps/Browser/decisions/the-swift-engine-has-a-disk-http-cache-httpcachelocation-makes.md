# The Swift engine has a disk HTTP cache: `HTTPCacheLocation` makes one `PrivateCache` over a `DiskCacheStore` in `Browser/<name>.http-cache` under the app's Caches folder (which the system may empty), made once at launch and handed to `SwiftEngine(cookieStore:hstsStore:httpCache:)`, so it lasts as long as the engine

Every top-level site shares it (#498).
The project lists `Fetch` and `HTTPCache` as direct package dependencies, because the app names `HTTPCachePartition`, `PrivateCache`, and `DiskCacheStore`.
