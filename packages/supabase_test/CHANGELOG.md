## 0.10.1

 - **FEAT**(storage): support the abortIncompleteMultipartUpload lifecycle action ([#2402](https://github.com/supabase/supabase-flutter/issues/2402)). ([f773a869](https://github.com/supabase/supabase-flutter/commit/f773a869908fe2af1dc8d495240488cee29ce938))

## 0.10.0

> Note: This release has breaking changes.

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))
 - **FIX**(realtime): end a subscription only on a join error marked not retryable ([#2378](https://github.com/supabase/supabase-flutter/issues/2378)). ([52d09867](https://github.com/supabase/supabase-flutter/commit/52d0986706c1a3663274312e25c7b084237dd856))
 - **DOCS**: bring the package skills up to date with main ([#2381](https://github.com/supabase/supabase-flutter/issues/2381)). ([f07bab53](https://github.com/supabase/supabase-flutter/commit/f07bab53eff5af2297c1880e3c825b4084089eb7))
 - **BREAKING** **FEAT**: align PostgREST and Storage automatic retry with the auto_retry specs ([#2379](https://github.com/supabase/supabase-flutter/issues/2379)). ([0d4ea14e](https://github.com/supabase/supabase-flutter/commit/0d4ea14eed98e256bee3e0b4ffff0b49c1d0038f))

## 0.9.3

 - Update a dependency to the latest release.

## 0.9.2

 - **FIX**(realtime): reconnect when creating the transport throws ([#2324](https://github.com/supabase/supabase-flutter/issues/2324)). ([0c1f4cce](https://github.com/supabase/supabase-flutter/commit/0c1f4ccec8e0f817964a93b9ae8ef7c23e0e82f1))

## 0.9.1

 - Update a dependency to the latest release.

## 0.9.0

> Note: This release has breaking changes.

 - **BREAKING** **REFACTOR**: name the remaining auth and storage serializers fromJson and toJson ([#2165](https://github.com/supabase/supabase-flutter/issues/2165)). ([6efdfb92](https://github.com/supabase/supabase-flutter/commit/6efdfb92e0e22ef4716c61ee178b468493bfe9f7))
 - **BREAKING** **FIX**(realtime): make RealtimeChannel type safe, including its broadcast and Postgres change API ([#2161](https://github.com/supabase/supabase-flutter/issues/2161)). ([9881a389](https://github.com/supabase/supabase-flutter/commit/9881a38922040b8764da55681bb05f996f078439))
 - **BREAKING** **FIX**: keep caller values inside their URL path segment ([#2164](https://github.com/supabase/supabase-flutter/issues/2164)). ([cfe0939f](https://github.com/supabase/supabase-flutter/commit/cfe0939f3f847852e71276bd0ebd7a28439c5096))
 - **BREAKING** **FEAT**(realtime): persist broadcast messages for replay ([#2180](https://github.com/supabase/supabase-flutter/issues/2180)). ([97d8b4b7](https://github.com/supabase/supabase-flutter/commit/97d8b4b74b37b8ba723c377c56144b8598232b06))

## 0.8.0

> Note: This release has breaking changes.

 - **FEAT**(typegen): generate typed getters for partial rows ([#2138](https://github.com/supabase/supabase-flutter/issues/2138)). ([48e0e47c](https://github.com/supabase/supabase-flutter/commit/48e0e47c01500a7800f350c2b9e456dbef6d0941))
 - **FEAT**(postgrest): construct a PostgrestPartialRow outside a query ([#2132](https://github.com/supabase/supabase-flutter/issues/2132)). ([1fc7500c](https://github.com/supabase/supabase-flutter/commit/1fc7500c0d0200eb7753a6e75eb35d6f08fe371d))
 - **BREAKING** **FEAT**(storage): make list the cursor-based listing and drop the legacy list endpoint ([#2150](https://github.com/supabase/supabase-flutter/issues/2150)). ([11e1d189](https://github.com/supabase/supabase-flutter/commit/11e1d1890146c4efe2fd6702a93744c5055388ce))
 - **BREAKING** **FEAT**(typegen): null writes SQL NULL in generated Insert/Update types and RPC arguments ([#2147](https://github.com/supabase/supabase-flutter/issues/2147)). ([53e34797](https://github.com/supabase/supabase-flutter/commit/53e347976ff7768f3926b139a41e6b713b1a12f4))

## 0.7.0

> Note: This release has breaking changes.

 - **BREAKING** **FIX**(auth): judge session expiry from the time the device received it ([#2123](https://github.com/supabase/supabase-flutter/issues/2123)). ([f075820d](https://github.com/supabase/supabase-flutter/commit/f075820d3ea97a958f627e18cb322cbd91253b24))
 - **BREAKING** **FIX**(realtime): classify channel join errors and stop retrying fatal ones ([#2125](https://github.com/supabase/supabase-flutter/issues/2125)). ([72c3db96](https://github.com/supabase/supabase-flutter/commit/72c3db96b0471a99095c35d006abde2220fe3987))

## 0.6.2

 - Update a dependency to the latest release.

## 0.6.1

 - Update a dependency to the latest release.

## 0.6.0

> Note: This release has breaking changes.

 - **FEAT**: ship agent skills with supabase_flutter, supabase, supabase_typegen and supabase_test ([#2011](https://github.com/supabase/supabase-flutter/issues/2011)). ([3f415f4e](https://github.com/supabase/supabase-flutter/commit/3f415f4e88a7d7c328583fb310480bd64d4bea9a))
 - **DOCS**: fix README, MIGRATION.md and skill content that disagrees with the v3 code ([#2039](https://github.com/supabase/supabase-flutter/issues/2039)). ([26073d57](https://github.com/supabase/supabase-flutter/commit/26073d57936bfc812cd96e7950c2127f2f6c9bbb))
 - **DOCS**: update every README to the v3 API ([#2008](https://github.com/supabase/supabase-flutter/issues/2008)). ([9357d479](https://github.com/supabase/supabase-flutter/commit/9357d479e5a12a1b72176e2846d714831da6b0f7))
 - **BREAKING** **REFACTOR**(supabase): client setup and options consistency before 3.0.0 ([#2021](https://github.com/supabase/supabase-flutter/issues/2021)). ([1fc6cf16](https://github.com/supabase/supabase-flutter/commit/1fc6cf16e2aeec5d3ecd8ed4160b059d24013949))
 - **BREAKING** **REFACTOR**(storage): consistent bucket option types, return shapes and hidden wire helpers ([#2019](https://github.com/supabase/supabase-flutter/issues/2019)). ([362f8f85](https://github.com/supabase/supabase-flutter/commit/362f8f85dc2e4b6607afa76d6e1617ee3c3e3985))
 - **BREAKING** **REFACTOR**(supabase_test): take HttpMethod for method matching and align names with supabase_flutter's testing helpers ([#2025](https://github.com/supabase/supabase-flutter/issues/2025)). ([941320dd](https://github.com/supabase/supabase-flutter/commit/941320dd1180e82feec5bd9ff0021c3774d88f57))
 - **BREAKING** **FIX**(supabase): make stream() survive reconnects without losing or corrupting rows ([#2028](https://github.com/supabase/supabase-flutter/issues/2028)). ([bf951b88](https://github.com/supabase/supabase-flutter/commit/bf951b88925b08062bac14666a50553713440f6a))
 - **BREAKING** **FIX**(supabase_test): fast failures, clock-aware sessions, a real signedIn event and stubs that match what the SDK sends ([#2035](https://github.com/supabase/supabase-flutter/issues/2035)). ([9e74106e](https://github.com/supabase/supabase-flutter/commit/9e74106e95f8e35744a9a453af3ebb032bb95f78))
 - **BREAKING** **FIX**(auth): refresh user-scoped tokens, keep restored sessions and announce user switches as signedIn ([#2037](https://github.com/supabase/supabase-flutter/issues/2037)). ([3ff29e0d](https://github.com/supabase/supabase-flutter/commit/3ff29e0dbe3cb8caf763cd309c17d4393696943a))
 - **BREAKING** **FIX**(realtime): send broadcast data under payload without mutating the caller's map ([#2036](https://github.com/supabase/supabase-flutter/issues/2036)). ([31695439](https://github.com/supabase/supabase-flutter/commit/31695439c3a7e4aae82f1641de0cb5579fff98e0))
 - **BREAKING** **FEAT**(supabase): run the typed table requests through client interceptors ([#1940](https://github.com/supabase/supabase-flutter/issues/1940)). ([4efd670b](https://github.com/supabase/supabase-flutter/commit/4efd670bfe3e6a521246a5372877b9aaae31222d))

## 0.5.2

 - **FEAT**(supabase): add typed onTableChanges for postgres changes ([#2003](https://github.com/supabase/supabase-flutter/issues/2003)). ([74e9870b](https://github.com/supabase/supabase-flutter/commit/74e9870b8768bc42d6a93d88dbc5fecbef1417c1))

## 0.5.1

 - Update a dependency to the latest release.

## 0.5.0

> Note: This release has breaking changes.

 - **BREAKING** **REFACTOR**: remove SupabaseClientPlugin and the public PostgrestTableExecutor ([#1939](https://github.com/supabase/supabase-flutter/issues/1939)). ([d5da36c0](https://github.com/supabase/supabase-flutter/commit/d5da36c01a9d03b111d9e46c1063017c2ad38dcd))

## 0.4.3

 - Update a dependency to the latest release.

## 0.4.2

 - Update a dependency to the latest release.

## 0.4.1

 - Update a dependency to the latest release.

## 0.4.0

> Note: This release has breaking changes.

 - **BREAKING** **FEAT**(postgrest): execute typed table builders through a PostgrestTableExecutor and add SupabaseClientPlugin ([#1857](https://github.com/supabase/supabase-flutter/issues/1857)). ([3ecb09b1](https://github.com/supabase/supabase-flutter/commit/3ecb09b1ad2013277282b5f0c694f2272132a355))
 - **BREAKING** **FEAT**(postgrest): carry primary keys and relation columns on PostgrestTable and emit them from typegen ([#1859](https://github.com/supabase/supabase-flutter/issues/1859)). ([04ce54cf](https://github.com/supabase/supabase-flutter/commit/04ce54cfb96f64d69e1670522f2ef68183a7feb9))

## 0.3.0

> Note: This release has breaking changes.

 - **BREAKING** **REFACTOR**(auth): return Session from the auth methods that always issue one ([#1845](https://github.com/supabase/supabase-flutter/issues/1845)). ([b63898ea](https://github.com/supabase/supabase-flutter/commit/b63898ead6223941da0f7bb4b7437092c59377d7))
 - **BREAKING** **FEAT**(postgrest): only accept the table's Insert and Update types on the typed builder ([#1849](https://github.com/supabase/supabase-flutter/issues/1849)). ([333cc5c3](https://github.com/supabase/supabase-flutter/commit/333cc5c3df57c76a40530437f8415b7621b761bd))

## 0.2.1

 - **FEAT**(storage): add file versioning and bucket lifecycle policies ([#1834](https://github.com/supabase/supabase-flutter/issues/1834)). ([564576ad](https://github.com/supabase/supabase-flutter/commit/564576adb75ada73b2f68573a0dfa82b5a91c3f1))

## 0.2.0

> Note: This release has breaking changes.

 - **REFACTOR**: rename supabase_testing to supabase_test ([#1812](https://github.com/supabase/supabase-flutter/issues/1812)). ([1e15663d](https://github.com/supabase/supabase-flutter/commit/1e15663dbe8c673866f2e23191e185297dd4ae01))
 - **FIX**(supabase_test): match stub paths behind URL prefixes and widen the auth shorthands ([#1814](https://github.com/supabase/supabase-flutter/issues/1814)). ([83517082](https://github.com/supabase/supabase-flutter/commit/83517082a42bc4d3f3068fa63a1f1909bb165856))
 - **FEAT**(supabase_test): stub failures, stalls, status sequences and text bodies ([#1825](https://github.com/supabase/supabase-flutter/issues/1825)). ([e16317a6](https://github.com/supabase/supabase-flutter/commit/e16317a679dc0462e3e2a7ea9f540d46116b8952))
 - **FEAT**(supabase_flutter): test initialization helper for widget tests ([#1819](https://github.com/supabase/supabase-flutter/issues/1819)). ([4136f0e4](https://github.com/supabase/supabase-flutter/commit/4136f0e4f765e2ec98fe13e7c8ebe5603407814d))
 - **FEAT**(supabase_test): match table and rpc stubs on the schema ([#1820](https://github.com/supabase/supabase-flutter/issues/1820)). ([07583bb4](https://github.com/supabase/supabase-flutter/commit/07583bb4158986cc413867bf4cea7b5876c3fbeb))
 - **FEAT**(supabase_test): mock realtime transport for testing streams and channels ([#1818](https://github.com/supabase/supabase-flutter/issues/1818)). ([b2e26633](https://github.com/supabase/supabase-flutter/commit/b2e26633d16512a9b7cc594b5b6c257efb4668fc))
 - **FEAT**(supabase_test): storage endpoint shorthands ([#1817](https://github.com/supabase/supabase-flutter/issues/1817)). ([64cc72a7](https://github.com/supabase/supabase-flutter/commit/64cc72a79f9d8e2eb883a9db0605301c9172bea7))
 - **FEAT**(supabase_test): match stubs on query parameters ([#1816](https://github.com/supabase/supabase-flutter/issues/1816)). ([7d2a589c](https://github.com/supabase/supabase-flutter/commit/7d2a589ccdf415bdba11e66d34a48f6774085e7c))
 - **FEAT**(supabase_test): shape PostgREST responses and answer requests from handlers ([#1813](https://github.com/supabase/supabase-flutter/issues/1813)). ([fda7bb56](https://github.com/supabase/supabase-flutter/commit/fda7bb56a72c6c9c4a12c1f260c6fef15c76930a))
 - **BREAKING** **FEAT**(auth): let AuthClient own session persistence through one storage ([#1805](https://github.com/supabase/supabase-flutter/issues/1805)). ([a587f5af](https://github.com/supabase/supabase-flutter/commit/a587f5afbeee19ae069722b6b6a39b6c22dfb2c5))

## 0.1.1

 - Update a dependency to the latest release.

## 0.1.0

 - Initial release. Test helpers for apps built on the Supabase clients, extracted from the internal test suites.
