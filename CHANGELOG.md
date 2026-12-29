# Change Log

All notable changes to this project will be documented in this file.
See [Conventional Commits](https://conventionalcommits.org) for commit guidelines.

## 2026-12-22

### Changes

---

Packages with breaking changes:

 - [`postgrest` - `v3.0.0-dev.23`](#postgrest---v300-dev23)
 - [`supabase` - `v3.0.0-dev.23`](#supabase---v300-dev23)
 - [`supabase_flutter` - `v3.0.0-dev.23`](#supabase_flutter---v300-dev23)
 - [`supabase_realtime` - `v3.0.0-dev.21`](#supabase_realtime---v300-dev21)
 - [`supabase_typegen` - `v0.12.0`](#supabase_typegen---v0120)

Packages with other changes:

 - [`supabase_auth` - `v3.0.0-dev.20`](#supabase_auth---v300-dev20)
 - [`supabase_storage` - `v3.0.0-dev.20`](#supabase_storage---v300-dev20)
 - [`supabase_test` - `v0.10.1`](#supabase_test---v0101)
 - [`supabase_flutter_web_auth` - `v0.4.3`](#supabase_flutter_web_auth---v043)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_flutter_web_auth` - `v0.4.3`

---

#### `postgrest` - `v3.0.0-dev.23`

 - **FIX**(postgrest): quote an embed null check on a relation keyed as a request option ([#2409](https://github.com/supabase/supabase-flutter/issues/2409)). ([6947e0aa](https://github.com/supabase/supabase-flutter/commit/6947e0aa26361fb6249e9da8ccba2bc823437988))
 - **FIX**(postgrest): quote a filter column that PostgREST reads as a request option ([#2405](https://github.com/supabase/supabase-flutter/issues/2405)). ([eee0d33a](https://github.com/supabase/supabase-flutter/commit/eee0d33a2a7b608b81dfdce95c33f61c0265ec50))
 - **BREAKING** **FIX**(supabase_typegen): read a JSON column as PostgrestJson on the full row ([#2390](https://github.com/supabase/supabase-flutter/issues/2390)). ([568048fe](https://github.com/supabase/supabase-flutter/commit/568048fe278d9295abc81d97b3a79077688e7555))

#### `supabase` - `v3.0.0-dev.23`

 - **DOCS**: drop the typegen null note from the migration guide ([#2391](https://github.com/supabase/supabase-flutter/issues/2391)). ([48a12ae7](https://github.com/supabase/supabase-flutter/commit/48a12ae7942ad3fa8c62f83ceed5f98c8eb7c997))
 - **DOCS**: state the minimum Dart and Flutter versions for the v3 migration ([#2389](https://github.com/supabase/supabase-flutter/issues/2389)). ([cfca334d](https://github.com/supabase/supabase-flutter/commit/cfca334d938c165b0e8c31eb20c49bd14feee4c7))
 - **BREAKING** **FIX**(realtime): keep postgres changes values as the server sent them ([#2406](https://github.com/supabase/supabase-flutter/issues/2406)). ([4e5a4f7d](https://github.com/supabase/supabase-flutter/commit/4e5a4f7d4b66d1c3e34488637faa620c9af69824))
 - **BREAKING** **FIX**(supabase_typegen): read a JSON column as PostgrestJson on the full row ([#2390](https://github.com/supabase/supabase-flutter/issues/2390)). ([568048fe](https://github.com/supabase/supabase-flutter/commit/568048fe278d9295abc81d97b3a79077688e7555))

#### `supabase_flutter` - `v3.0.0-dev.23`

 - **DOCS**: drop the typegen null note from the migration guide ([#2391](https://github.com/supabase/supabase-flutter/issues/2391)). ([48a12ae7](https://github.com/supabase/supabase-flutter/commit/48a12ae7942ad3fa8c62f83ceed5f98c8eb7c997))
 - **DOCS**: state the minimum Dart and Flutter versions for the v3 migration ([#2389](https://github.com/supabase/supabase-flutter/issues/2389)). ([cfca334d](https://github.com/supabase/supabase-flutter/commit/cfca334d938c165b0e8c31eb20c49bd14feee4c7))
 - **BREAKING** **FIX**(realtime): keep postgres changes values as the server sent them ([#2406](https://github.com/supabase/supabase-flutter/issues/2406)). ([4e5a4f7d](https://github.com/supabase/supabase-flutter/commit/4e5a4f7d4b66d1c3e34488637faa620c9af69824))
 - **BREAKING** **FIX**(supabase_typegen): read a JSON column as PostgrestJson on the full row ([#2390](https://github.com/supabase/supabase-flutter/issues/2390)). ([568048fe](https://github.com/supabase/supabase-flutter/commit/568048fe278d9295abc81d97b3a79077688e7555))

#### `supabase_realtime` - `v3.0.0-dev.21`

 - **BREAKING** **FIX**(realtime): keep postgres changes values as the server sent them ([#2406](https://github.com/supabase/supabase-flutter/issues/2406)). ([4e5a4f7d](https://github.com/supabase/supabase-flutter/commit/4e5a4f7d4b66d1c3e34488637faa620c9af69824))

#### `supabase_typegen` - `v0.12.0`

 - **BREAKING** **FIX**(supabase_typegen): give a colliding type name to the object that owns it ([#2413](https://github.com/supabase/supabase-flutter/issues/2413)). ([2581b08d](https://github.com/supabase/supabase-flutter/commit/2581b08d413a236581650505ed174a3f4a8e0e4b))
 - **BREAKING** **FIX**(supabase_typegen): read a JSON column as PostgrestJson on the full row ([#2390](https://github.com/supabase/supabase-flutter/issues/2390)). ([568048fe](https://github.com/supabase/supabase-flutter/commit/568048fe278d9295abc81d97b3a79077688e7555))

#### `supabase_auth` - `v3.0.0-dev.20`

 - **FIX**(auth): send verifyOTP fields as given instead of dropping them for recovery ([#2414](https://github.com/supabase/supabase-flutter/issues/2414)). ([961f0f87](https://github.com/supabase/supabase-flutter/commit/961f0f879fd0e3381f5991b797c283cd3eb36468))
 - **FIX**(auth): keep the session when removing a spent PKCE verifier fails ([#2408](https://github.com/supabase/supabase-flutter/issues/2408)). ([64d3f244](https://github.com/supabase/supabase-flutter/commit/64d3f244ab471d9c318bd4dd3cf10508f1213e4b))

#### `supabase_storage` - `v3.0.0-dev.20`

 - **FIX**(storage): accept any Cache-Control value in FileOptions.cacheControl ([#2415](https://github.com/supabase/supabase-flutter/issues/2415)). ([a975c044](https://github.com/supabase/supabase-flutter/commit/a975c044c774c3991bfc47949abd2dacddea2064))
 - **FEAT**(storage): support the abortIncompleteMultipartUpload lifecycle action ([#2402](https://github.com/supabase/supabase-flutter/issues/2402)). ([f773a869](https://github.com/supabase/supabase-flutter/commit/f773a869908fe2af1dc8d495240488cee29ce938))

#### `supabase_test` - `v0.10.1`

 - **FEAT**(storage): support the abortIncompleteMultipartUpload lifecycle action ([#2402](https://github.com/supabase/supabase-flutter/issues/2402)). ([f773a869](https://github.com/supabase/supabase-flutter/commit/f773a869908fe2af1dc8d495240488cee29ce938))


## 2026-12-17

### Changes

---

Packages with breaking changes:

 - [`postgrest` - `v3.0.0-dev.22`](#postgrest---v300-dev22)
 - [`supabase` - `v3.0.0-dev.22`](#supabase---v300-dev22)
 - [`supabase_common` - `v3.0.0-dev.15`](#supabase_common---v300-dev15)
 - [`supabase_flutter` - `v3.0.0-dev.22`](#supabase_flutter---v300-dev22)
 - [`supabase_storage` - `v3.0.0-dev.19`](#supabase_storage---v300-dev19)
 - [`supabase_test` - `v0.10.0`](#supabase_test---v0100)
 - [`supabase_typegen` - `v0.11.0`](#supabase_typegen---v0110)

Packages with other changes:

 - [`iceberg` - `v0.6.2`](#iceberg---v062)
 - [`supabase_auth` - `v3.0.0-dev.19`](#supabase_auth---v300-dev19)
 - [`supabase_flutter_web_auth` - `v0.4.2`](#supabase_flutter_web_auth---v042)
 - [`supabase_functions` - `v3.0.0-dev.17`](#supabase_functions---v300-dev17)
 - [`supabase_realtime` - `v3.0.0-dev.20`](#supabase_realtime---v300-dev20)
 - [`yet_another_json_isolate` - `v3.0.0-dev.4`](#yet_another_json_isolate---v300-dev4)

---

#### `postgrest` - `v3.0.0-dev.22`

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))
 - **FIX**(postgrest): return the plan of explain() after maybeSingle() ([#2359](https://github.com/supabase/supabase-flutter/issues/2359)). ([bf2b6d07](https://github.com/supabase/supabase-flutter/commit/bf2b6d07b414a8dcf04a149e15363853222eba42))
 - **FIX**(postgrest): read the result of an rpc typed as a list of scalars ([#2376](https://github.com/supabase/supabase-flutter/issues/2376)). ([409a5e7e](https://github.com/supabase/supabase-flutter/commit/409a5e7e04ce679496f48e0d51cf1de570515bbf))
 - **BREAKING** **FEAT**: align PostgREST and Storage automatic retry with the auto_retry specs ([#2379](https://github.com/supabase/supabase-flutter/issues/2379)). ([0d4ea14e](https://github.com/supabase/supabase-flutter/commit/0d4ea14eed98e256bee3e0b4ffff0b49c1d0038f))

#### `supabase` - `v3.0.0-dev.22`

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))
 - **FIX**(supabase): report a stream join the server rejects for good ([#2360](https://github.com/supabase/supabase-flutter/issues/2360)). ([7b0f871b](https://github.com/supabase/supabase-flutter/commit/7b0f871bb3b23368c99aec986fcb0f9740da59a2))
 - **FIX**(supabase): push the Authorization header token to realtime at sign-out ([#2347](https://github.com/supabase/supabase-flutter/issues/2347)). ([647170dd](https://github.com/supabase/supabase-flutter/commit/647170dde529af3e9ab5ea5f8ee782d6fac44646))
 - **FEAT**(realtime): typed broadcasts with channel.broadcast(event) ([#2373](https://github.com/supabase/supabase-flutter/issues/2373)). ([ccec61c1](https://github.com/supabase/supabase-flutter/commit/ccec61c143b0a192731d02030b0e2676541d3f5f))
 - **FEAT**(supabase): let a library add its own X-Client-Info parameters ([#2336](https://github.com/supabase/supabase-flutter/issues/2336)). ([7394f932](https://github.com/supabase/supabase-flutter/commit/7394f9325423c90fef608f8e0d3303f249192bee))
 - **DOCS**: bring the package skills up to date with main ([#2381](https://github.com/supabase/supabase-flutter/issues/2381)). ([f07bab53](https://github.com/supabase/supabase-flutter/commit/f07bab53eff5af2297c1880e3c825b4084089eb7))
 - **DOCS**: fix the first steps of the v3 migration for agents ([#2383](https://github.com/supabase/supabase-flutter/issues/2383)). ([72eb8ae5](https://github.com/supabase/supabase-flutter/commit/72eb8ae57185204a04243ac7dac2e215ffa70b0c))
 - **DOCS**: point agents to the migration skill and keep the skills updated ([#2380](https://github.com/supabase/supabase-flutter/issues/2380)). ([96c5ef74](https://github.com/supabase/supabase-flutter/commit/96c5ef7432607b16560c96b92d7b68deb3495c9c))
 - **BREAKING** **FEAT**: align PostgREST and Storage automatic retry with the auto_retry specs ([#2379](https://github.com/supabase/supabase-flutter/issues/2379)). ([0d4ea14e](https://github.com/supabase/supabase-flutter/commit/0d4ea14eed98e256bee3e0b4ffff0b49c1d0038f))

#### `supabase_common` - `v3.0.0-dev.15`

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))
 - **FIX**: read and write BC timestamps ([#2375](https://github.com/supabase/supabase-flutter/issues/2375)). ([fe261df1](https://github.com/supabase/supabase-flutter/commit/fe261df19fa29132be2fb07c444ee612a7e4bdd3))
 - **FEAT**(supabase): let a library add its own X-Client-Info parameters ([#2336](https://github.com/supabase/supabase-flutter/issues/2336)). ([7394f932](https://github.com/supabase/supabase-flutter/commit/7394f9325423c90fef608f8e0d3303f249192bee))
 - **BREAKING** **FEAT**: align PostgREST and Storage automatic retry with the auto_retry specs ([#2379](https://github.com/supabase/supabase-flutter/issues/2379)). ([0d4ea14e](https://github.com/supabase/supabase-flutter/commit/0d4ea14eed98e256bee3e0b4ffff0b49c1d0038f))

#### `supabase_flutter` - `v3.0.0-dev.22`

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))
 - **FIX**(supabase_flutter): cancel the armed reconnect of a dropped socket on pause ([#2353](https://github.com/supabase/supabase-flutter/issues/2353)). ([387f99b8](https://github.com/supabase/supabase-flutter/commit/387f99b889268fd29ec74bcef2b2d2e390cdda16))
 - **FEAT**(realtime): typed broadcasts with channel.broadcast(event) ([#2373](https://github.com/supabase/supabase-flutter/issues/2373)). ([ccec61c1](https://github.com/supabase/supabase-flutter/commit/ccec61c143b0a192731d02030b0e2676541d3f5f))
 - **FEAT**(supabase): let a library add its own X-Client-Info parameters ([#2336](https://github.com/supabase/supabase-flutter/issues/2336)). ([7394f932](https://github.com/supabase/supabase-flutter/commit/7394f9325423c90fef608f8e0d3303f249192bee))
 - **DOCS**: bring the package skills up to date with main ([#2381](https://github.com/supabase/supabase-flutter/issues/2381)). ([f07bab53](https://github.com/supabase/supabase-flutter/commit/f07bab53eff5af2297c1880e3c825b4084089eb7))
 - **DOCS**: fix the first steps of the v3 migration for agents ([#2383](https://github.com/supabase/supabase-flutter/issues/2383)). ([72eb8ae5](https://github.com/supabase/supabase-flutter/commit/72eb8ae57185204a04243ac7dac2e215ffa70b0c))
 - **DOCS**: point agents to the migration skill and keep the skills updated ([#2380](https://github.com/supabase/supabase-flutter/issues/2380)). ([96c5ef74](https://github.com/supabase/supabase-flutter/commit/96c5ef7432607b16560c96b92d7b68deb3495c9c))
 - **BREAKING** **FEAT**: align PostgREST and Storage automatic retry with the auto_retry specs ([#2379](https://github.com/supabase/supabase-flutter/issues/2379)). ([0d4ea14e](https://github.com/supabase/supabase-flutter/commit/0d4ea14eed98e256bee3e0b4ffff0b49c1d0038f))

#### `supabase_storage` - `v3.0.0-dev.19`

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))
 - **DOCS**(storage): describe list key as the last path segment and note FeatureNotEnabled ([#2368](https://github.com/supabase/supabase-flutter/issues/2368)). ([a5e314d4](https://github.com/supabase/supabase-flutter/commit/a5e314d42c8bff63aaa603386f7d4b86064ab845))
 - **BREAKING** **FEAT**: align PostgREST and Storage automatic retry with the auto_retry specs ([#2379](https://github.com/supabase/supabase-flutter/issues/2379)). ([0d4ea14e](https://github.com/supabase/supabase-flutter/commit/0d4ea14eed98e256bee3e0b4ffff0b49c1d0038f))

#### `supabase_test` - `v0.10.0`

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))
 - **FIX**(realtime): end a subscription only on a join error marked not retryable ([#2378](https://github.com/supabase/supabase-flutter/issues/2378)). ([52d09867](https://github.com/supabase/supabase-flutter/commit/52d0986706c1a3663274312e25c7b084237dd856))
 - **DOCS**: bring the package skills up to date with main ([#2381](https://github.com/supabase/supabase-flutter/issues/2381)). ([f07bab53](https://github.com/supabase/supabase-flutter/commit/f07bab53eff5af2297c1880e3c825b4084089eb7))
 - **BREAKING** **FEAT**: align PostgREST and Storage automatic retry with the auto_retry specs ([#2379](https://github.com/supabase/supabase-flutter/issues/2379)). ([0d4ea14e](https://github.com/supabase/supabase-flutter/commit/0d4ea14eed98e256bee3e0b4ffff0b49c1d0038f))

#### `supabase_typegen` - `v0.11.0`

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))
 - **DOCS**: bring the package skills up to date with main ([#2381](https://github.com/supabase/supabase-flutter/issues/2381)). ([f07bab53](https://github.com/supabase/supabase-flutter/commit/f07bab53eff5af2297c1880e3c825b4084089eb7))
 - **BREAKING** **FIX**(supabase_typegen): keep contextual keywords such as type as member names ([#2384](https://github.com/supabase/supabase-flutter/issues/2384)). ([0e63cacf](https://github.com/supabase/supabase-flutter/commit/0e63cacf35d349b9814bd32b0544f07262116bef))
 - **BREAKING** **FEAT**: align PostgREST and Storage automatic retry with the auto_retry specs ([#2379](https://github.com/supabase/supabase-flutter/issues/2379)). ([0d4ea14e](https://github.com/supabase/supabase-flutter/commit/0d4ea14eed98e256bee3e0b4ffff0b49c1d0038f))

#### `iceberg` - `v0.6.2`

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))

#### `supabase_auth` - `v3.0.0-dev.19`

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))
 - **FIX**(auth): keep a sign-out over a late MFA verify or identity link ([#2364](https://github.com/supabase/supabase-flutter/issues/2364)). ([8ca51480](https://github.com/supabase/supabase-flutter/commit/8ca51480c9804c28c0e858d55b5c3222cd825134))

#### `supabase_flutter_web_auth` - `v0.4.2`

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))

#### `supabase_functions` - `v3.0.0-dev.17`

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))

#### `supabase_realtime` - `v3.0.0-dev.20`

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))
 - **FIX**(realtime): end a subscription only on a join error marked not retryable ([#2378](https://github.com/supabase/supabase-flutter/issues/2378)). ([52d09867](https://github.com/supabase/supabase-flutter/commit/52d0986706c1a3663274312e25c7b084237dd856))
 - **FEAT**(realtime): typed broadcasts with channel.broadcast(event) ([#2373](https://github.com/supabase/supabase-flutter/issues/2373)). ([ccec61c1](https://github.com/supabase/supabase-flutter/commit/ccec61c143b0a192731d02030b0e2676541d3f5f))

#### `yet_another_json_isolate` - `v3.0.0-dev.4`

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))


## 2026-12-10

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`postgrest` - `v3.0.0-dev.21`](#postgrest---v300-dev21)
 - [`supabase` - `v3.0.0-dev.21`](#supabase---v300-dev21)
 - [`supabase_auth` - `v3.0.0-dev.18`](#supabase_auth---v300-dev18)
 - [`supabase_common` - `v3.0.0-dev.14`](#supabase_common---v300-dev14)
 - [`supabase_flutter` - `v3.0.0-dev.21`](#supabase_flutter---v300-dev21)
 - [`supabase_functions` - `v3.0.0-dev.16`](#supabase_functions---v300-dev16)
 - [`supabase_realtime` - `v3.0.0-dev.19`](#supabase_realtime---v300-dev19)
 - [`supabase_storage` - `v3.0.0-dev.18`](#supabase_storage---v300-dev18)
 - [`supabase_test` - `v0.9.3`](#supabase_test---v093)
 - [`iceberg` - `v0.6.1`](#iceberg---v061)
 - [`supabase_typegen` - `v0.10.1`](#supabase_typegen---v0101)
 - [`supabase_flutter_web_auth` - `v0.4.1`](#supabase_flutter_web_auth---v041)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_test` - `v0.9.3`
 - `iceberg` - `v0.6.1`
 - `supabase_typegen` - `v0.10.1`
 - `supabase_flutter_web_auth` - `v0.4.1`

---

#### `postgrest` - `v3.0.0-dev.21`

 - **FIX**(postgrest): retry a 503 or 520 whose body fails to arrive ([#2346](https://github.com/supabase/supabase-flutter/issues/2346)). ([a17ffbd2](https://github.com/supabase/supabase-flutter/commit/a17ffbd239e60101a374a64cd8aded8c09967fc2))
 - **FIX**: let a custom X-Client-Info in any casing replace the default ([#2337](https://github.com/supabase/supabase-flutter/issues/2337)). ([c1a5b413](https://github.com/supabase/supabase-flutter/commit/c1a5b413276cdd5684a3159776ff6aacf654b289))

#### `supabase` - `v3.0.0-dev.21`

 - **FIX**: let a custom X-Client-Info in any casing replace the default ([#2337](https://github.com/supabase/supabase-flutter/issues/2337)). ([c1a5b413](https://github.com/supabase/supabase-flutter/commit/c1a5b413276cdd5684a3159776ff6aacf654b289))
 - **FIX**(supabase): keep the abort signal on a redirect within the origin ([#2338](https://github.com/supabase/supabase-flutter/issues/2338)). ([2217f991](https://github.com/supabase/supabase-flutter/commit/2217f991db65f46728558634b93758a139c8415b))

#### `supabase_auth` - `v3.0.0-dev.18`

 - **FIX**: let a custom X-Client-Info in any casing replace the default ([#2337](https://github.com/supabase/supabase-flutter/issues/2337)). ([c1a5b413](https://github.com/supabase/supabase-flutter/commit/c1a5b413276cdd5684a3159776ff6aacf654b289))

#### `supabase_common` - `v3.0.0-dev.14`

 - **FIX**: let a custom X-Client-Info in any casing replace the default ([#2337](https://github.com/supabase/supabase-flutter/issues/2337)). ([c1a5b413](https://github.com/supabase/supabase-flutter/commit/c1a5b413276cdd5684a3159776ff6aacf654b289))
 - **FIX**(supabase): keep the abort signal on a redirect within the origin ([#2338](https://github.com/supabase/supabase-flutter/issues/2338)). ([2217f991](https://github.com/supabase/supabase-flutter/commit/2217f991db65f46728558634b93758a139c8415b))

#### `supabase_flutter` - `v3.0.0-dev.21`

 - **FIX**: let a custom X-Client-Info in any casing replace the default ([#2337](https://github.com/supabase/supabase-flutter/issues/2337)). ([c1a5b413](https://github.com/supabase/supabase-flutter/commit/c1a5b413276cdd5684a3159776ff6aacf654b289))

#### `supabase_functions` - `v3.0.0-dev.16`

 - **FIX**: let a custom X-Client-Info in any casing replace the default ([#2337](https://github.com/supabase/supabase-flutter/issues/2337)). ([c1a5b413](https://github.com/supabase/supabase-flutter/commit/c1a5b413276cdd5684a3159776ff6aacf654b289))

#### `supabase_realtime` - `v3.0.0-dev.19`

 - **FIX**: let a custom X-Client-Info in any casing replace the default ([#2337](https://github.com/supabase/supabase-flutter/issues/2337)). ([c1a5b413](https://github.com/supabase/supabase-flutter/commit/c1a5b413276cdd5684a3159776ff6aacf654b289))

#### `supabase_storage` - `v3.0.0-dev.18`

 - **FIX**: let a custom X-Client-Info in any casing replace the default ([#2337](https://github.com/supabase/supabase-flutter/issues/2337)). ([c1a5b413](https://github.com/supabase/supabase-flutter/commit/c1a5b413276cdd5684a3159776ff6aacf654b289))


## 2026-12-08

### Changes

---

Packages with breaking changes:

 - [`iceberg` - `v0.6.0`](#iceberg---v060)
 - [`postgrest` - `v3.0.0-dev.20`](#postgrest---v300-dev20)
 - [`supabase` - `v3.0.0-dev.20`](#supabase---v300-dev20)
 - [`supabase_auth` - `v3.0.0-dev.17`](#supabase_auth---v300-dev17)
 - [`supabase_common` - `v3.0.0-dev.13`](#supabase_common---v300-dev13)
 - [`supabase_flutter` - `v3.0.0-dev.20`](#supabase_flutter---v300-dev20)
 - [`supabase_flutter_web_auth` - `v0.4.0`](#supabase_flutter_web_auth---v040)
 - [`supabase_realtime` - `v3.0.0-dev.18`](#supabase_realtime---v300-dev18)
 - [`supabase_storage` - `v3.0.0-dev.17`](#supabase_storage---v300-dev17)
 - [`supabase_typegen` - `v0.10.0`](#supabase_typegen---v0100)

Packages with other changes:

 - [`supabase_test` - `v0.9.2`](#supabase_test---v092)
 - [`supabase_functions` - `v3.0.0-dev.15`](#supabase_functions---v300-dev15)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_functions` - `v3.0.0-dev.15`

---

#### `iceberg` - `v0.6.0`

 - **BREAKING** **FIX**: dispose and await every service client from SupabaseClient.dispose ([#2292](https://github.com/supabase/supabase-flutter/issues/2292)). ([439093b6](https://github.com/supabase/supabase-flutter/commit/439093b6b819c4406d1083c2783307cd41ebeb1c))

#### `postgrest` - `v3.0.0-dev.20`

 - **FIX**(postgrest): cancel the request when timeout() on a query passes ([#2332](https://github.com/supabase/supabase-flutter/issues/2332)). ([bec7ecdd](https://github.com/supabase/supabase-flutter/commit/bec7ecdd335174655998a70235255ef5a380ec12))
 - **FIX**(postgrest): make PostgrestApiException.toJson round-trip through fromJson ([#2290](https://github.com/supabase/supabase-flutter/issues/2290)). ([e9f0b3ba](https://github.com/supabase/supabase-flutter/commit/e9f0b3bac59ce38d84377d9584ee45bb77937551))
 - **FIX**(postgrest): merge a Prefer set on a typed builder like the untyped builders ([#2289](https://github.com/supabase/supabase-flutter/issues/2289)). ([cb2ca11c](https://github.com/supabase/supabase-flutter/commit/cb2ca11ce21627d936ab2ef96feacfef2b33ecc4))
 - **FIX**(postgrest): reject list and map arguments in an rpc head() ([#2276](https://github.com/supabase/supabase-flutter/issues/2276)). ([ec2d1aa3](https://github.com/supabase/supabase-flutter/commit/ec2d1aa3688d50312729fd7d04ecbaaf8f7bba20))
 - **FIX**(postgrest): merge a Prefer set on the query builder instead of replacing it ([#2249](https://github.com/supabase/supabase-flutter/issues/2249)). ([6d3f2cc5](https://github.com/supabase/supabase-flutter/commit/6d3f2cc5a454e3635288ed25143910da381e8e42))
 - **FIX**(postgrest): send NaN and Infinity as text in rpc() arguments ([#2277](https://github.com/supabase/supabase-flutter/issues/2277)). ([cbe3359f](https://github.com/supabase/supabase-flutter/commit/cbe3359f0d221e75cb18593b47d4ea1c0f54f052))
 - **FIX**(postgrest): send an rpc(get: true) argument starting with not. as a POST ([#2278](https://github.com/supabase/supabase-flutter/issues/2278)). ([1ab1ce48](https://github.com/supabase/supabase-flutter/commit/1ab1ce4863ea706e32eb8834653ce5b27cbf7f6f))
 - **FIX**(postgrest): send rpc(get: true) as a POST for list, map and not. arguments ([#2273](https://github.com/supabase/supabase-flutter/issues/2273)). ([ef2b5495](https://github.com/supabase/supabase-flutter/commit/ef2b5495af455ad7d5c110446ab1c44da0510c31))
 - **FIX**(postgrest): read NaN and Infinity floats instead of throwing ([#2257](https://github.com/supabase/supabase-flutter/issues/2257)). ([ba643a11](https://github.com/supabase/supabase-flutter/commit/ba643a1186a4c53da1b2bd29ec29fdf66568d753))
 - **FIX**(postgrest): send an empty query parameter as key= so an RPC gets it ([#2261](https://github.com/supabase/supabase-flutter/issues/2261)). ([0f813094](https://github.com/supabase/supabase-flutter/commit/0f8130945fa988662cc0cc68797b5ecd07b03744))
 - **BREAKING** **REFACTOR**(postgrest): name the server time value serverTime ([#2264](https://github.com/supabase/supabase-flutter/issues/2264)). ([322c0d5e](https://github.com/supabase/supabase-flutter/commit/322c0d5ec8cb58747ae0e2c071182ea1e7f5b3ef))

#### `supabase` - `v3.0.0-dev.20`

 - **FIX**(supabase): follow no redirect on the web ([#2335](https://github.com/supabase/supabase-flutter/issues/2335)). ([69ad7998](https://github.com/supabase/supabase-flutter/commit/69ad79984a0b58d9c70a22f0167244fbfe1ba9c1))
 - **FIX**(realtime): send httpSend without a bearer API key and keep the 404 body message ([#2325](https://github.com/supabase/supabase-flutter/issues/2325)). ([42f764f4](https://github.com/supabase/supabase-flutter/commit/42f764f404f57e290eade7279d8bdaa8cc640894))
 - **FIX**(supabase): listen to typed table changes in the client's default schema ([#2284](https://github.com/supabase/supabase-flutter/issues/2284)). ([0616a354](https://github.com/supabase/supabase-flutter/commit/0616a354b8f741d79291de10961cbb1eb758eca7))
 - **FIX**(supabase): refill a limited stream after a deletion ([#2279](https://github.com/supabase/supabase-flutter/issues/2279)). ([3bda9004](https://github.com/supabase/supabase-flutter/commit/3bda900434e4df9ab1fa58ce94c3a1348622f9c1))
 - **FIX**(supabase): keep the client's X-Client-Info when its headers are replaced ([#2251](https://github.com/supabase/supabase-flutter/issues/2251)). ([a6e497f8](https://github.com/supabase/supabase-flutter/commit/a6e497f84ce40faaa734e92af325e80a829a0f66))
 - **BREAKING** **FIX**(auth): emit signedOut without a session and sign out on any rejected refresh ([#2319](https://github.com/supabase/supabase-flutter/issues/2319)). ([2f199b6a](https://github.com/supabase/supabase-flutter/commit/2f199b6aa309d6e20d2deae27e8eb2cbc799858f))
 - **BREAKING** **FIX**(supabase): return a redirect to another origin instead of following it ([#2293](https://github.com/supabase/supabase-flutter/issues/2293)). ([1be830a3](https://github.com/supabase/supabase-flutter/commit/1be830a343d050f3578e573a86e5b2e4d6ae4c59))
 - **BREAKING** **FIX**: dispose and await every service client from SupabaseClient.dispose ([#2292](https://github.com/supabase/supabase-flutter/issues/2292)). ([439093b6](https://github.com/supabase/supabase-flutter/commit/439093b6b819c4406d1083c2783307cd41ebeb1c))
 - **BREAKING** **FEAT**(auth): decide what a session URL holds from its parameters ([#2320](https://github.com/supabase/supabase-flutter/issues/2320)). ([22e8fc44](https://github.com/supabase/supabase-flutter/commit/22e8fc44a1210f0e33b0572c4d23fd0667f5b6db))

#### `supabase_auth` - `v3.0.0-dev.17`

 - **REFACTOR**(auth): leave unset request fields to the service defaults ([#2316](https://github.com/supabase/supabase-flutter/issues/2316)). ([c3f5ead7](https://github.com/supabase/supabase-flutter/commit/c3f5ead7189c4282ae80a64a771c62a67d7d8a32))
 - **FIX**(supabase_auth): revoke the session a pending-flow exchange got after a sign out ([#2333](https://github.com/supabase/supabase-flutter/issues/2333)). ([6f17ea88](https://github.com/supabase/supabase-flutter/commit/6f17ea88f1e90cff45f2831e03c8bcd2c311bf2e))
 - **FIX**(auth): handle a redirect once and cancel it on sign-out ([#2322](https://github.com/supabase/supabase-flutter/issues/2322)). ([76a32aeb](https://github.com/supabase/supabase-flutter/commit/76a32aebe30fc03e6c5a4765e0466c80ff47f845))
 - **FIX**(auth): align getClaims local verification with the spec ([#2317](https://github.com/supabase/supabase-flutter/issues/2317)). ([20c3ac5b](https://github.com/supabase/supabase-flutter/commit/20c3ac5b4d6290041297391e55ebee2e992fb696))
 - **FIX**(auth): remove the verifier of a PKCE flow whose exchange was rejected ([#2300](https://github.com/supabase/supabase-flutter/issues/2300)). ([ed1b4a5e](https://github.com/supabase/supabase-flutter/commit/ed1b4a5e8aff97aaa4921d2477f67a7f887e522d))
 - **FIX**(auth): sign in on an email change link without that user's session ([#2296](https://github.com/supabase/supabase-flutter/issues/2296)). ([6feff892](https://github.com/supabase/supabase-flutter/commit/6feff892cb321ad829dcc96a4b75d54f8d06d2eb))
 - **FIX**(auth): align getClaims ES384 and ES512 verification with the spec ([#2280](https://github.com/supabase/supabase-flutter/issues/2280)). ([47fd5f58](https://github.com/supabase/supabase-flutter/commit/47fd5f5874bac5645fe401621ac744669d7e0c60))
 - **FIX**(auth): use error as the message of a URL without error_description ([#2295](https://github.com/supabase/supabase-flutter/issues/2295)). ([9de2d98e](https://github.com/supabase/supabase-flutter/commit/9de2d98e3bf732e5a11c82a00fc5dab3b7fa3f0e))
 - **FIX**(auth): export the admin MFA, OAuth and custom providers APIs ([#2288](https://github.com/supabase/supabase-flutter/issues/2288)). ([b873f857](https://github.com/supabase/supabase-flutter/commit/b873f857c7d9ab065a9a94340c857e16805d89d2))
 - **FIX**(auth): honor the == and hashCode contract in UserAttributes ([#2282](https://github.com/supabase/supabase-flutter/issues/2282)). ([d457b825](https://github.com/supabase/supabase-flutter/commit/d457b825116ec97140e70654ac0bb6510d60e052))
 - **FIX**(auth): refresh with the token another client persisted ([#2271](https://github.com/supabase/supabase-flutter/issues/2271)). ([21f5393b](https://github.com/supabase/supabase-flutter/commit/21f5393bc24cbdf0a5411a29b3869212f6f27cae))
 - **FIX**(auth): sign out after a global signOut that a refresh overlapped ([#2263](https://github.com/supabase/supabase-flutter/issues/2263)). ([b8ca96c2](https://github.com/supabase/supabase-flutter/commit/b8ca96c2d7937ffbe49ab13596b2887d759a8924))
 - **FIX**(auth): fail getClaims on a JWK Set without keys instead of emptying the cache ([#2253](https://github.com/supabase/supabase-flutter/issues/2253)). ([299a66aa](https://github.com/supabase/supabase-flutter/commit/299a66aae32fd53ddb4427ea2de8b0ca606d2fc4))
 - **BREAKING** **FIX**(auth): try every pending PKCE flow when a code carries no flow id ([#2318](https://github.com/supabase/supabase-flutter/issues/2318)). ([ef1ec38c](https://github.com/supabase/supabase-flutter/commit/ef1ec38c16212c78bfd0600f28454bead1f659da))
 - **BREAKING** **FIX**(auth): emit userUpdated for an identity link of the held user ([#2321](https://github.com/supabase/supabase-flutter/issues/2321)). ([e1008d70](https://github.com/supabase/supabase-flutter/commit/e1008d7035712c1c25ab03e874879aae76038e3f))
 - **BREAKING** **FIX**(auth): emit signedOut without a session and sign out on any rejected refresh ([#2319](https://github.com/supabase/supabase-flutter/issues/2319)). ([2f199b6a](https://github.com/supabase/supabase-flutter/commit/2f199b6aa309d6e20d2deae27e8eb2cbc799858f))
 - **BREAKING** **FIX**(auth): return OAuthClient from the admin OAuth client methods ([#2291](https://github.com/supabase/supabase-flutter/issues/2291)). ([39ba30bc](https://github.com/supabase/supabase-flutter/commit/39ba30bce77c5c88cee943c61464f63e2c28f991))
 - **BREAKING** **FIX**: dispose and await every service client from SupabaseClient.dispose ([#2292](https://github.com/supabase/supabase-flutter/issues/2292)). ([439093b6](https://github.com/supabase/supabase-flutter/commit/439093b6b819c4406d1083c2783307cd41ebeb1c))
 - **BREAKING** **FIX**(auth): return the PKCE flow id from getSSOSignInUrl ([#2285](https://github.com/supabase/supabase-flutter/issues/2285)). ([e66fe2fc](https://github.com/supabase/supabase-flutter/commit/e66fe2fca31479153d1714b89f00269a455244c2))
 - **BREAKING** **FEAT**(auth): decide what a session URL holds from its parameters ([#2320](https://github.com/supabase/supabase-flutter/issues/2320)). ([22e8fc44](https://github.com/supabase/supabase-flutter/commit/22e8fc44a1210f0e33b0572c4d23fd0667f5b6db))

#### `supabase_common` - `v3.0.0-dev.13`

 - **FIX**: correct dartdocs that contradict the code ([#2287](https://github.com/supabase/supabase-flutter/issues/2287)). ([c133afcc](https://github.com/supabase/supabase-flutter/commit/c133afcc4c8581bb882266e58c7a6d8947a00f87))
 - **BREAKING** **REFACTOR**(postgrest): name the server time value serverTime ([#2264](https://github.com/supabase/supabase-flutter/issues/2264)). ([322c0d5e](https://github.com/supabase/supabase-flutter/commit/322c0d5ec8cb58747ae0e2c071182ea1e7f5b3ef))
 - **BREAKING** **FEAT**(auth): decide what a session URL holds from its parameters ([#2320](https://github.com/supabase/supabase-flutter/issues/2320)). ([22e8fc44](https://github.com/supabase/supabase-flutter/commit/22e8fc44a1210f0e33b0572c4d23fd0667f5b6db))

#### `supabase_flutter` - `v3.0.0-dev.20`

 - **FIX**(supabase_flutter): keep a realtime socket the app closed closed on resume ([#2328](https://github.com/supabase/supabase-flutter/issues/2328)). ([db33a5a4](https://github.com/supabase/supabase-flutter/commit/db33a5a487f5d8ee48f9c987b632ecffd56bcdc0))
 - **FIX**(realtime): reconnect when creating the transport throws ([#2324](https://github.com/supabase/supabase-flutter/issues/2324)). ([0c1f4cce](https://github.com/supabase/supabase-flutter/commit/0c1f4ccec8e0f817964a93b9ae8ef7c23e0e82f1))
 - **FIX**(auth): sign in on an email change link without that user's session ([#2296](https://github.com/supabase/supabase-flutter/issues/2296)). ([6feff892](https://github.com/supabase/supabase-flutter/commit/6feff892cb321ad829dcc96a4b75d54f8d06d2eb))
 - **FIX**: correct dartdocs that contradict the code ([#2287](https://github.com/supabase/supabase-flutter/issues/2287)). ([c133afcc](https://github.com/supabase/supabase-flutter/commit/c133afcc4c8581bb882266e58c7a6d8947a00f87))
 - **BREAKING** **FIX**(supabase_flutter): keep the realtime socket open when the app is paused ([#2326](https://github.com/supabase/supabase-flutter/issues/2326)). ([171fc387](https://github.com/supabase/supabase-flutter/commit/171fc38771f6ffa1daf37090fee182fb901e1e47))
 - **BREAKING** **FIX**(auth): try every pending PKCE flow when a code carries no flow id ([#2318](https://github.com/supabase/supabase-flutter/issues/2318)). ([ef1ec38c](https://github.com/supabase/supabase-flutter/commit/ef1ec38c16212c78bfd0600f28454bead1f659da))
 - **BREAKING** **FIX**(supabase): return a redirect to another origin instead of following it ([#2293](https://github.com/supabase/supabase-flutter/issues/2293)). ([1be830a3](https://github.com/supabase/supabase-flutter/commit/1be830a343d050f3578e573a86e5b2e4d6ae4c59))
 - **BREAKING** **FIX**(auth): return the PKCE flow id from getSSOSignInUrl ([#2285](https://github.com/supabase/supabase-flutter/issues/2285)). ([e66fe2fc](https://github.com/supabase/supabase-flutter/commit/e66fe2fca31479153d1714b89f00269a455244c2))
 - **BREAKING** **FEAT**(auth): decide what a session URL holds from its parameters ([#2320](https://github.com/supabase/supabase-flutter/issues/2320)). ([22e8fc44](https://github.com/supabase/supabase-flutter/commit/22e8fc44a1210f0e33b0572c4d23fd0667f5b6db))

#### `supabase_flutter_web_auth` - `v0.4.0`

 - **BREAKING** **FEAT**(auth): decide what a session URL holds from its parameters ([#2320](https://github.com/supabase/supabase-flutter/issues/2320)). ([22e8fc44](https://github.com/supabase/supabase-flutter/commit/22e8fc44a1210f0e33b0572c4d23fd0667f5b6db))

#### `supabase_realtime` - `v3.0.0-dev.18`

 - **FIX**(realtime): let the broadcast content type replace a configured one in any letter case ([#2314](https://github.com/supabase/supabase-flutter/issues/2314)). ([268b556b](https://github.com/supabase/supabase-flutter/commit/268b556b2577ac637beaf41db75dcab2a17ef868))
 - **FIX**(supabase_flutter): keep a realtime socket the app closed closed on resume ([#2328](https://github.com/supabase/supabase-flutter/issues/2328)). ([db33a5a4](https://github.com/supabase/supabase-flutter/commit/db33a5a487f5d8ee48f9c987b632ecffd56bcdc0))
 - **FIX**(realtime): reconnect when creating the transport throws ([#2324](https://github.com/supabase/supabase-flutter/issues/2324)). ([0c1f4cce](https://github.com/supabase/supabase-flutter/commit/0c1f4ccec8e0f817964a93b9ae8ef7c23e0e82f1))
 - **FIX**(realtime): send httpSend without a bearer API key and keep the 404 body message ([#2325](https://github.com/supabase/supabase-flutter/issues/2325)). ([42f764f4](https://github.com/supabase/supabase-flutter/commit/42f764f404f57e290eade7279d8bdaa8cc640894))
 - **FIX**(realtime): count only failed joins as rejoin attempts ([#2297](https://github.com/supabase/supabase-flutter/issues/2297)). ([76962a4f](https://github.com/supabase/supabase-flutter/commit/76962a4fca8c5b840801703810d155bc1e5ee82c))
 - **FIX**: correct dartdocs that contradict the code ([#2287](https://github.com/supabase/supabase-flutter/issues/2287)). ([c133afcc](https://github.com/supabase/supabase-flutter/commit/c133afcc4c8581bb882266e58c7a6d8947a00f87))
 - **FIX**(realtime): compare PostgresChangePayload with any object without throwing ([#2281](https://github.com/supabase/supabase-flutter/issues/2281)). ([4c8cd720](https://github.com/supabase/supabase-flutter/commit/4c8cd720440303c9226d3790b53c1c17f2dc3348))
 - **FIX**(realtime): keep a channel subscribed while removeAllChannels waits ([#2266](https://github.com/supabase/supabase-flutter/issues/2266)). ([bb5230a0](https://github.com/supabase/supabase-flutter/commit/bb5230a07e68df1d4d78341e159e44101e0f359f))
 - **FIX**(realtime): drop presence messages from an earlier join ([#2275](https://github.com/supabase/supabase-flutter/issues/2275)). ([c30a9d1f](https://github.com/supabase/supabase-flutter/commit/c30a9d1fb98d977e4c2a24de02559ebed2519459))
 - **FIX**(realtime): report presence joins and leaves as the change to the state ([#2255](https://github.com/supabase/supabase-flutter/issues/2255)). ([0361087c](https://github.com/supabase/supabase-flutter/commit/0361087c21be185ec84eb57465e2487aab93a84e))
 - **FIX**(realtime): drop a buffered push from the channel once it times out ([#2268](https://github.com/supabase/supabase-flutter/issues/2268)). ([913eb679](https://github.com/supabase/supabase-flutter/commit/913eb679fbca42911df3482477f4891d5bae138b))
 - **BREAKING** **FIX**(realtime): fix the presence flag of the join at subscribe ([#2327](https://github.com/supabase/supabase-flutter/issues/2327)). ([e6917fc6](https://github.com/supabase/supabase-flutter/commit/e6917fc6708dc126c47c7f0397ab49aa6489c3fc))

#### `supabase_storage` - `v3.0.0-dev.17`

 - **FIX**(storage): report only the confirmed bytes once a resumable chunk fails ([#2311](https://github.com/supabase/supabase-flutter/issues/2311)). ([183d7b76](https://github.com/supabase/supabase-flutter/commit/183d7b769e7f489b93a5658b15fa0917aba90acb))
 - **FIX**(storage): keep the trace of a resumable upload request across retries and errors ([#2315](https://github.com/supabase/supabase-flutter/issues/2315)). ([4f15ada1](https://github.com/supabase/supabase-flutter/commit/4f15ada1a678f717ea4f2e146bf54070b44f2074))
 - **FIX**(storage): drop client-side checks the storage service already enforces ([#2312](https://github.com/supabase/supabase-flutter/issues/2312)). ([3a8810c7](https://github.com/supabase/supabase-flutter/commit/3a8810c74f2c79cbe5405ea65207ba627b77978b))
 - **FIX**(storage): report a resumable upload over an existing object as KeyAlreadyExists ([#2299](https://github.com/supabase/supabase-flutter/issues/2299)). ([cba2fc34](https://github.com/supabase/supabase-flutter/commit/cba2fc342c556607e790b4cd0a9da995a56c7353))
 - **FIX**(storage): make StorageFileApi.bucketId non-nullable ([#2286](https://github.com/supabase/supabase-flutter/issues/2286)). ([5d676a90](https://github.com/supabase/supabase-flutter/commit/5d676a909a8ae4564dda51a5ae99231a8c241f0c))
 - **BREAKING** **FIX**: dispose and await every service client from SupabaseClient.dispose ([#2292](https://github.com/supabase/supabase-flutter/issues/2292)). ([439093b6](https://github.com/supabase/supabase-flutter/commit/439093b6b819c4406d1083c2783307cd41ebeb1c))

#### `supabase_typegen` - `v0.10.0`

 - **FIX**(postgrest): send rpc(get: true) as a POST for list, map and not. arguments ([#2273](https://github.com/supabase/supabase-flutter/issues/2273)). ([ef2b5495](https://github.com/supabase/supabase-flutter/commit/ef2b5495af455ad7d5c110446ab1c44da0510c31))
 - **FIX**(postgrest): read NaN and Infinity floats instead of throwing ([#2257](https://github.com/supabase/supabase-flutter/issues/2257)). ([ba643a11](https://github.com/supabase/supabase-flutter/commit/ba643a1186a4c53da1b2bd29ec29fdf66568d753))
 - **BREAKING** **REFACTOR**(postgrest): name the server time value serverTime ([#2264](https://github.com/supabase/supabase-flutter/issues/2264)). ([322c0d5e](https://github.com/supabase/supabase-flutter/commit/322c0d5ec8cb58747ae0e2c071182ea1e7f5b3ef))
 - **BREAKING** **FEAT**(typegen): offer get on generated calls of volatile functions ([#2331](https://github.com/supabase/supabase-flutter/issues/2331)). ([807d4f37](https://github.com/supabase/supabase-flutter/commit/807d4f37c910ae4bb5eb7dddf67c6b3e2df0ed10))

#### `supabase_test` - `v0.9.2`

 - **FIX**(realtime): reconnect when creating the transport throws ([#2324](https://github.com/supabase/supabase-flutter/issues/2324)). ([0c1f4cce](https://github.com/supabase/supabase-flutter/commit/0c1f4ccec8e0f817964a93b9ae8ef7c23e0e82f1))


## 2026-12-02

### Changes

---

Packages with breaking changes:

 - [`iceberg` - `v0.5.0`](#iceberg---v050)
 - [`postgrest` - `v3.0.0-dev.19`](#postgrest---v300-dev19)
 - [`supabase` - `v3.0.0-dev.19`](#supabase---v300-dev19)
 - [`supabase_auth` - `v3.0.0-dev.16`](#supabase_auth---v300-dev16)
 - [`supabase_common` - `v3.0.0-dev.12`](#supabase_common---v300-dev12)
 - [`supabase_flutter` - `v3.0.0-dev.19`](#supabase_flutter---v300-dev19)
 - [`supabase_functions` - `v3.0.0-dev.14`](#supabase_functions---v300-dev14)
 - [`supabase_realtime` - `v3.0.0-dev.17`](#supabase_realtime---v300-dev17)
 - [`supabase_storage` - `v3.0.0-dev.16`](#supabase_storage---v300-dev16)

Packages with other changes:

 - [`supabase_flutter_web_auth` - `v0.3.3`](#supabase_flutter_web_auth---v033)
 - [`supabase_typegen` - `v0.9.2`](#supabase_typegen---v092)
 - [`supabase_test` - `v0.9.1`](#supabase_test---v091)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_test` - `v0.9.1`

---

#### `iceberg` - `v0.5.0`

 - **DOCS**(iceberg): note operations Supabase analytics buckets do not support ([#2198](https://github.com/supabase/supabase-flutter/issues/2198)). ([7b353af7](https://github.com/supabase/supabase-flutter/commit/7b353af745c70c505d5fbd90fcb43935e40bf609))
 - **BREAKING** **FEAT**(supabase): originate a trace context when no trace is active ([#1978](https://github.com/supabase/supabase-flutter/issues/1978)). ([dab9836c](https://github.com/supabase/supabase-flutter/commit/dab9836c3eb62b195e2c6cdd8f6ce76cd6c8fdaa))

#### `postgrest` - `v3.0.0-dev.19`

 - **FIX**(postgrest): read a whole number result of rpc<double> as a double ([#2228](https://github.com/supabase/supabase-flutter/issues/2228)). ([c4f0aa80](https://github.com/supabase/supabase-flutter/commit/c4f0aa80972e6e806dee6d6e72a56bd2ca17c66a))
 - **FIX**(postgrest): send null and nested list elements of filters as array literals ([#2212](https://github.com/supabase/supabase-flutter/issues/2212)). ([0031f9f6](https://github.com/supabase/supabase-flutter/commit/0031f9f6fbe7ff6318955af410065542899a15fc))
 - **FIX**(postgrest): send no columns parameter when bulk rows have no keys ([#2209](https://github.com/supabase/supabase-flutter/issues/2209)). ([7120bfb6](https://github.com/supabase/supabase-flutter/commit/7120bfb639cf98cf7d28edf46b9044cc2badb40b))
 - **FEAT**(postgrest): let generated write types set a column to the server's current time ([#2217](https://github.com/supabase/supabase-flutter/issues/2217)). ([a9d7614e](https://github.com/supabase/supabase-flutter/commit/a9d7614e6cb8d9975691d286192d8b7897e663e6))
 - **BREAKING** **FEAT**(supabase): originate a trace context when no trace is active ([#1978](https://github.com/supabase/supabase-flutter/issues/1978)). ([dab9836c](https://github.com/supabase/supabase-flutter/commit/dab9836c3eb62b195e2c6cdd8f6ce76cd6c8fdaa))

#### `supabase` - `v3.0.0-dev.19`

 - **FIX**(realtime): read the Authorization header case insensitively ([#2233](https://github.com/supabase/supabase-flutter/issues/2233)). ([02b9524b](https://github.com/supabase/supabase-flutter/commit/02b9524bc9fe8e7828ab0c967050ad73a7387c1b))
 - **FIX**(supabase): drop the apikey on a cross-origin redirect ([#2204](https://github.com/supabase/supabase-flutter/issues/2204)). ([df9f06b9](https://github.com/supabase/supabase-flutter/commit/df9f06b9fa84e3ec6b99dae8b4fdd2377d95a696))
 - **FEAT**(realtime): add RealtimeClient.dispose ([#2221](https://github.com/supabase/supabase-flutter/issues/2221)). ([a76a3e1d](https://github.com/supabase/supabase-flutter/commit/a76a3e1d6bc5cbed9afd11ff8506c0dc446d14e8))
 - **FEAT**(realtime): wait for the server to confirm postgres changes before reporting subscribed ([#2215](https://github.com/supabase/supabase-flutter/issues/2215)). ([a8312c92](https://github.com/supabase/supabase-flutter/commit/a8312c92da4c33ecfa646a6e147bdda1b59355b5))
 - **BREAKING** **FIX**(realtime): reject presence listeners after subscribe when presence is off ([#2201](https://github.com/supabase/supabase-flutter/issues/2201)). ([a6f51475](https://github.com/supabase/supabase-flutter/commit/a6f51475a3ab9ff06bc60214beb417a78d51d184))
 - **BREAKING** **FEAT**(supabase): originate a trace context when no trace is active ([#1978](https://github.com/supabase/supabase-flutter/issues/1978)). ([dab9836c](https://github.com/supabase/supabase-flutter/commit/dab9836c3eb62b195e2c6cdd8f6ce76cd6c8fdaa))

#### `supabase_auth` - `v3.0.0-dev.16`

 - **FIX**(auth): report a rejected refresh in signOut(scope: others) as expired ([#2239](https://github.com/supabase/supabase-flutter/issues/2239)). ([8675b08e](https://github.com/supabase/supabase-flutter/commit/8675b08e9b352af57cbc40bd7433bfed45ac76f5))
 - **FIX**(auth): back off the JWKS refetch after a failed download ([#2235](https://github.com/supabase/supabase-flutter/issues/2235)). ([16613502](https://github.com/supabase/supabase-flutter/commit/166135024b66fde4fe6e997906fbeef7b7eaefb0))
 - **FIX**(auth): discard the PKCE verifier when signUp returns a session ([#2226](https://github.com/supabase/supabase-flutter/issues/2226)). ([c7b0985b](https://github.com/supabase/supabase-flutter/commit/c7b0985bc90309657c380f1b0ba8d7621d0fff40))
 - **FIX**(auth): check a broadcast session against the storage before using it ([#2220](https://github.com/supabase/supabase-flutter/issues/2220)). ([f3d7c8e0](https://github.com/supabase/supabase-flutter/commit/f3d7c8e0fbe18e99b91d31b5ba78ce1c4bb516fb))
 - **FIX**(auth): honor storeSession in getSessionFromUrl for a pkce code ([#2213](https://github.com/supabase/supabase-flutter/issues/2213)). ([8cf52a3e](https://github.com/supabase/supabase-flutter/commit/8cf52a3e1b3e62090f3f0866599050c4e3de55ac))
 - **BREAKING** **FEAT**(supabase): originate a trace context when no trace is active ([#1978](https://github.com/supabase/supabase-flutter/issues/1978)). ([dab9836c](https://github.com/supabase/supabase-flutter/commit/dab9836c3eb62b195e2c6cdd8f6ce76cd6c8fdaa))

#### `supabase_common` - `v3.0.0-dev.12`

 - **FIX**(realtime): read the Authorization header case insensitively ([#2233](https://github.com/supabase/supabase-flutter/issues/2233)). ([02b9524b](https://github.com/supabase/supabase-flutter/commit/02b9524bc9fe8e7828ab0c967050ad73a7387c1b))
 - **FEAT**(postgrest): let generated write types set a column to the server's current time ([#2217](https://github.com/supabase/supabase-flutter/issues/2217)). ([a9d7614e](https://github.com/supabase/supabase-flutter/commit/a9d7614e6cb8d9975691d286192d8b7897e663e6))
 - **BREAKING** **FEAT**(supabase): originate a trace context when no trace is active ([#1978](https://github.com/supabase/supabase-flutter/issues/1978)). ([dab9836c](https://github.com/supabase/supabase-flutter/commit/dab9836c3eb62b195e2c6cdd8f6ce76cd6c8fdaa))

#### `supabase_flutter` - `v3.0.0-dev.19`

 - **FIX**(supabase_flutter): open only http and https OAuth URLs and match the callback against redirectTo ([#2219](https://github.com/supabase/supabase-flutter/issues/2219)). ([b0eda306](https://github.com/supabase/supabase-flutter/commit/b0eda306d6cdd0a92f0210f426144c8a6ae371ee))
 - **FIX**(supabase_flutter): clear auth parameters from the web URL after a failed exchange ([#2222](https://github.com/supabase/supabase-flutter/issues/2222)). ([2c0785f9](https://github.com/supabase/supabase-flutter/commit/2c0785f9edf148570ccba7f287f8e79dc6fe8b46))
 - **FIX**(auth): check a broadcast session against the storage before using it ([#2220](https://github.com/supabase/supabase-flutter/issues/2220)). ([f3d7c8e0](https://github.com/supabase/supabase-flutter/commit/f3d7c8e0fbe18e99b91d31b5ba78ce1c4bb516fb))
 - **FEAT**(realtime): add RealtimeClient.dispose ([#2221](https://github.com/supabase/supabase-flutter/issues/2221)). ([a76a3e1d](https://github.com/supabase/supabase-flutter/commit/a76a3e1d6bc5cbed9afd11ff8506c0dc446d14e8))
 - **FEAT**(realtime): wait for the server to confirm postgres changes before reporting subscribed ([#2215](https://github.com/supabase/supabase-flutter/issues/2215)). ([a8312c92](https://github.com/supabase/supabase-flutter/commit/a8312c92da4c33ecfa646a6e147bdda1b59355b5))
 - **BREAKING** **FIX**(realtime): reject presence listeners after subscribe when presence is off ([#2201](https://github.com/supabase/supabase-flutter/issues/2201)). ([a6f51475](https://github.com/supabase/supabase-flutter/commit/a6f51475a3ab9ff06bc60214beb417a78d51d184))
 - **BREAKING** **FEAT**(supabase): originate a trace context when no trace is active ([#1978](https://github.com/supabase/supabase-flutter/issues/1978)). ([dab9836c](https://github.com/supabase/supabase-flutter/commit/dab9836c3eb62b195e2c6cdd8f6ce76cd6c8fdaa))

#### `supabase_functions` - `v3.0.0-dev.14`

 - **FIX**(functions): use the default message when the reason phrase is empty ([#2229](https://github.com/supabase/supabase-flutter/issues/2229)). ([64a36d23](https://github.com/supabase/supabase-flutter/commit/64a36d23d022a34ac38e24b438d32c78354feb9e))
 - **BREAKING** **FIX**(functions): return a response that is not text as bytes ([#2208](https://github.com/supabase/supabase-flutter/issues/2208)). ([47c5421e](https://github.com/supabase/supabase-flutter/commit/47c5421e4466b3b8b968a433211ff16660bc2671))
 - **BREAKING** **FEAT**(supabase): originate a trace context when no trace is active ([#1978](https://github.com/supabase/supabase-flutter/issues/1978)). ([dab9836c](https://github.com/supabase/supabase-flutter/commit/dab9836c3eb62b195e2c6cdd8f6ce76cd6c8fdaa))

#### `supabase_realtime` - `v3.0.0-dev.17`

 - **REFACTOR**(realtime): settle presence pushes through one completion helper ([#2245](https://github.com/supabase/supabase-flutter/issues/2245)). ([85b649f7](https://github.com/supabase/supabase-flutter/commit/85b649f757e46705144b66645b93558fb8eaaf86))
 - **FIX**(realtime): quote special text values in Postgres change IN filters ([#2242](https://github.com/supabase/supabase-flutter/issues/2242)). ([8209d9e8](https://github.com/supabase/supabase-flutter/commit/8209d9e8d02d1c704172052c0c3e152eabfa638a))
 - **FIX**(realtime): fail a presence call at once when its channel closes or errors ([#2237](https://github.com/supabase/supabase-flutter/issues/2237)). ([1482b071](https://github.com/supabase/supabase-flutter/commit/1482b071993d7464a473d9ed6ca2fcb63470bc5d))
 - **FIX**(realtime): clear the presence state when the app unsubscribes ([#2241](https://github.com/supabase/supabase-flutter/issues/2241)). ([62980eff](https://github.com/supabase/supabase-flutter/commit/62980eff985dd6dbaf596e4c635c9654bc84692e))
 - **FIX**(realtime): read the Authorization header case insensitively ([#2233](https://github.com/supabase/supabase-flutter/issues/2233)). ([02b9524b](https://github.com/supabase/supabase-flutter/commit/02b9524bc9fe8e7828ab0c967050ad73a7387c1b))
 - **FIX**(realtime): stop waiting for the reply of a join that a server error failed ([#2231](https://github.com/supabase/supabase-flutter/issues/2231)). ([f0492b09](https://github.com/supabase/supabase-flutter/commit/f0492b09293c4a166ebe4a6b471f5fa4a6510a3f))
 - **FIX**(realtime): bound access token resolution with the httpSend timeout ([#2227](https://github.com/supabase/supabase-flutter/issues/2227)). ([5cba95f4](https://github.com/supabase/supabase-flutter/commit/5cba95f423d5accef928e48052dcbdfd2fcbd3c6))
 - **FIX**(realtime): send httpSend to the broadcast endpoint when a log level is set ([#2211](https://github.com/supabase/supabase-flutter/issues/2211)). ([60adf602](https://github.com/supabase/supabase-flutter/commit/60adf60204f54e70fa9520c0d8c35d10db3d9c0a))
 - **FIX**(realtime): keep the query of the endpoint passed to RealtimeClient ([#2216](https://github.com/supabase/supabase-flutter/issues/2216)). ([f9182deb](https://github.com/supabase/supabase-flutter/commit/f9182deb33fb7275520c9bd01788b9d7c9c0c3ad))
 - **FIX**(realtime): open one socket for connects that race after a drop ([#2200](https://github.com/supabase/supabase-flutter/issues/2200)). ([45783be7](https://github.com/supabase/supabase-flutter/commit/45783be7f7d89e8fdcde52065602f45f9f9e7c2e))
 - **FIX**(realtime): join a channel subscribed while the socket is closing ([#2191](https://github.com/supabase/supabase-flutter/issues/2191)). ([0c821b5c](https://github.com/supabase/supabase-flutter/commit/0c821b5c5da5232fb88a6e445751e6319ae9e2f7))
 - **FEAT**(realtime): add RealtimeClient.dispose ([#2221](https://github.com/supabase/supabase-flutter/issues/2221)). ([a76a3e1d](https://github.com/supabase/supabase-flutter/commit/a76a3e1d6bc5cbed9afd11ff8506c0dc446d14e8))
 - **FEAT**(realtime): wait for the server to confirm postgres changes before reporting subscribed ([#2215](https://github.com/supabase/supabase-flutter/issues/2215)). ([a8312c92](https://github.com/supabase/supabase-flutter/commit/a8312c92da4c33ecfa646a6e147bdda1b59355b5))
 - **BREAKING** **FIX**(realtime): fail presence track and untrack while the channel is not joined ([#2203](https://github.com/supabase/supabase-flutter/issues/2203)). ([6edcce85](https://github.com/supabase/supabase-flutter/commit/6edcce85fe583877d479ec1f230b206222d8b3d1))
 - **BREAKING** **FIX**(realtime): reject presence listeners after subscribe when presence is off ([#2201](https://github.com/supabase/supabase-flutter/issues/2201)). ([a6f51475](https://github.com/supabase/supabase-flutter/commit/a6f51475a3ab9ff06bc60214beb417a78d51d184))
 - **BREAKING** **FIX**(realtime): default onPostgresChanges schema to public ([#2199](https://github.com/supabase/supabase-flutter/issues/2199)). ([ccbc4945](https://github.com/supabase/supabase-flutter/commit/ccbc494585ef0d71427d751741166655bba9ab42))
 - **BREAKING** **FEAT**(supabase): originate a trace context when no trace is active ([#1978](https://github.com/supabase/supabase-flutter/issues/1978)). ([dab9836c](https://github.com/supabase/supabase-flutter/commit/dab9836c3eb62b195e2c6cdd8f6ce76cd6c8fdaa))

#### `supabase_storage` - `v3.0.0-dev.16`

 - **FIX**(storage): cancel the download when writeToFile fails before reading ([#2225](https://github.com/supabase/supabase-flutter/issues/2225)). ([be178a89](https://github.com/supabase/supabase-flutter/commit/be178a8952c34b1d8b29c22feebb0e5ce5ff3a13))
 - **FIX**(storage): reject dot segments in object keys ([#2205](https://github.com/supabase/supabase-flutter/issues/2205)). ([cb3e12da](https://github.com/supabase/supabase-flutter/commit/cb3e12da63dce387efde3a0bda456011b75c9009))
 - **FIX**(storage): read the Iceberg error envelope of analytics bucket errors ([#2202](https://github.com/supabase/supabase-flutter/issues/2202)). ([3ea91301](https://github.com/supabase/supabase-flutter/commit/3ea9130181c80210ecb3007181d091653c472190))
 - **BREAKING** **FIX**(storage): require topK in vector index queryVectors ([#2210](https://github.com/supabase/supabase-flutter/issues/2210)). ([4b0ef22e](https://github.com/supabase/supabase-flutter/commit/4b0ef22ea4e12e6ecf6532c974df4c97cdbb7e8d))
 - **BREAKING** **FEAT**(supabase): originate a trace context when no trace is active ([#1978](https://github.com/supabase/supabase-flutter/issues/1978)). ([dab9836c](https://github.com/supabase/supabase-flutter/commit/dab9836c3eb62b195e2c6cdd8f6ce76cd6c8fdaa))

#### `supabase_flutter_web_auth` - `v0.3.3`

 - **FIX**(supabase_flutter): open only http and https OAuth URLs and match the callback against redirectTo ([#2219](https://github.com/supabase/supabase-flutter/issues/2219)). ([b0eda306](https://github.com/supabase/supabase-flutter/commit/b0eda306d6cdd0a92f0210f426144c8a6ae371ee))
 - **FIX**(deps): allow flutter_web_auth_2 6.x ([#2196](https://github.com/supabase/supabase-flutter/issues/2196)). ([0cf28013](https://github.com/supabase/supabase-flutter/commit/0cf280134cb9114290a63335e55dc9a17a887f79))

#### `supabase_typegen` - `v0.9.2`

 - **FEAT**(postgrest): let generated write types set a column to the server's current time ([#2217](https://github.com/supabase/supabase-flutter/issues/2217)). ([a9d7614e](https://github.com/supabase/supabase-flutter/commit/a9d7614e6cb8d9975691d286192d8b7897e663e6))


## 2026-11-17

### Changes

---

Packages with breaking changes:

 - [`iceberg` - `v0.4.0`](#iceberg---v040)
 - [`postgrest` - `v3.0.0-dev.18`](#postgrest---v300-dev18)
 - [`supabase` - `v3.0.0-dev.18`](#supabase---v300-dev18)
 - [`supabase_auth` - `v3.0.0-dev.15`](#supabase_auth---v300-dev15)
 - [`supabase_common` - `v3.0.0-dev.11`](#supabase_common---v300-dev11)
 - [`supabase_flutter` - `v3.0.0-dev.18`](#supabase_flutter---v300-dev18)
 - [`supabase_functions` - `v3.0.0-dev.13`](#supabase_functions---v300-dev13)
 - [`supabase_realtime` - `v3.0.0-dev.16`](#supabase_realtime---v300-dev16)
 - [`supabase_storage` - `v3.0.0-dev.15`](#supabase_storage---v300-dev15)
 - [`supabase_test` - `v0.9.0`](#supabase_test---v090)

Packages with other changes:

 - [`supabase_typegen` - `v0.9.1`](#supabase_typegen---v091)
 - [`supabase_flutter_web_auth` - `v0.3.2`](#supabase_flutter_web_auth---v032)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_flutter_web_auth` - `v0.3.2`

---

#### `iceberg` - `v0.4.0`

 - **BREAKING** **FIX**: keep request queries out of exception text and personal data out of toString ([#2166](https://github.com/supabase/supabase-flutter/issues/2166)). ([fa447c92](https://github.com/supabase/supabase-flutter/commit/fa447c9291f2e038c8e9e41a71cfc257d04792c6))
 - **BREAKING** **FIX**(realtime): make RealtimeChannel type safe, including its broadcast and Postgres change API ([#2161](https://github.com/supabase/supabase-flutter/issues/2161)). ([9881a389](https://github.com/supabase/supabase-flutter/commit/9881a38922040b8764da55681bb05f996f078439))
 - **BREAKING** **FIX**: keep caller values inside their URL path segment ([#2164](https://github.com/supabase/supabase-flutter/issues/2164)). ([cfe0939f](https://github.com/supabase/supabase-flutter/commit/cfe0939f3f847852e71276bd0ebd7a28439c5096))

#### `postgrest` - `v3.0.0-dev.18`

 - **FIX**(postgrest): send rpc(get: true) as a POST when an argument cannot be a query parameter ([#2152](https://github.com/supabase/supabase-flutter/issues/2152)). ([e0e13357](https://github.com/supabase/supabase-flutter/commit/e0e133576d9c00899353a42818d1ef80e25a6c54))
 - **DOCS**: remove constructor dartdocs that only restate the class ([#2153](https://github.com/supabase/supabase-flutter/issues/2153)). ([395a49b6](https://github.com/supabase/supabase-flutter/commit/395a49b66d478f2c17b440979ed9de4f0417b235))
 - **BREAKING** **FIX**: keep request queries out of exception text and personal data out of toString ([#2166](https://github.com/supabase/supabase-flutter/issues/2166)). ([fa447c92](https://github.com/supabase/supabase-flutter/commit/fa447c9291f2e038c8e9e41a71cfc257d04792c6))
 - **BREAKING** **FIX**(realtime): make RealtimeChannel type safe, including its broadcast and Postgres change API ([#2161](https://github.com/supabase/supabase-flutter/issues/2161)). ([9881a389](https://github.com/supabase/supabase-flutter/commit/9881a38922040b8764da55681bb05f996f078439))
 - **BREAKING** **FIX**: keep caller values inside their URL path segment ([#2164](https://github.com/supabase/supabase-flutter/issues/2164)). ([cfe0939f](https://github.com/supabase/supabase-flutter/commit/cfe0939f3f847852e71276bd0ebd7a28439c5096))

#### `supabase` - `v3.0.0-dev.18`

 - **FIX**(storage): keep resumable upload requests on the storage origin ([#2163](https://github.com/supabase/supabase-flutter/issues/2163)). ([ea15518c](https://github.com/supabase/supabase-flutter/commit/ea15518c76ad45501178912a7463c5b8411bed57))
 - **FEAT**(realtime): reconnect early when the network becomes reachable ([#2181](https://github.com/supabase/supabase-flutter/issues/2181)). ([8f9a33ec](https://github.com/supabase/supabase-flutter/commit/8f9a33ec4988303db13c5ae882d50edb8969bf8d))
 - **FEAT**: follow the client_info spec in the X-Client-Info header ([#2178](https://github.com/supabase/supabase-flutter/issues/2178)). ([bbed98cb](https://github.com/supabase/supabase-flutter/commit/bbed98cb5d7d7f1b250d25c9dafc5ed03da63eea))
 - **DOCS**: remove constructor dartdocs that only restate the class ([#2153](https://github.com/supabase/supabase-flutter/issues/2153)). ([395a49b6](https://github.com/supabase/supabase-flutter/commit/395a49b66d478f2c17b440979ed9de4f0417b235))
 - **BREAKING** **FIX**(supabase): remove the channels and resumable uploads of a user on sign-out ([#2162](https://github.com/supabase/supabase-flutter/issues/2162)). ([87dfe23d](https://github.com/supabase/supabase-flutter/commit/87dfe23dc24058141fc7572e084b0fe9d020bb3c))
 - **BREAKING** **FIX**(realtime): make RealtimeChannel type safe, including its broadcast and Postgres change API ([#2161](https://github.com/supabase/supabase-flutter/issues/2161)). ([9881a389](https://github.com/supabase/supabase-flutter/commit/9881a38922040b8764da55681bb05f996f078439))
 - **BREAKING** **FIX**: keep caller values inside their URL path segment ([#2164](https://github.com/supabase/supabase-flutter/issues/2164)). ([cfe0939f](https://github.com/supabase/supabase-flutter/commit/cfe0939f3f847852e71276bd0ebd7a28439c5096))
 - **BREAKING** **FIX**(supabase): reject a supabaseUrl that does not use https ([#2160](https://github.com/supabase/supabase-flutter/issues/2160)). ([33cce842](https://github.com/supabase/supabase-flutter/commit/33cce842d95a0c3c90ac1c54fb5d8e627ce0ebc3))
 - **BREAKING** **FIX**(realtime): throw when channel() reuses a topic with other options ([#2159](https://github.com/supabase/supabase-flutter/issues/2159)). ([d08ca074](https://github.com/supabase/supabase-flutter/commit/d08ca074f34bf991788e26c47627ed487943a061))
 - **BREAKING** **FIX**(supabase_flutter): reject a secret key in Supabase.initialize ([#2158](https://github.com/supabase/supabase-flutter/issues/2158)). ([c6594036](https://github.com/supabase/supabase-flutter/commit/c6594036c4a7dd744cc48576c45beb43c3c350f0))
 - **BREAKING** **FIX**(auth): reject access_token links when the flow type is PKCE ([#2156](https://github.com/supabase/supabase-flutter/issues/2156)). ([6b96f1ef](https://github.com/supabase/supabase-flutter/commit/6b96f1efb529454d78d554fb8c31d3ef2297622c))

#### `supabase_auth` - `v3.0.0-dev.15`

 - **FIX**(auth): move a session stored under supabasePersistSessionKey to the storage key ([#2168](https://github.com/supabase/supabase-flutter/issues/2168)). ([b856e823](https://github.com/supabase/supabase-flutter/commit/b856e8238d698f93e9b01b6e2f8b3b63c0a80112))
 - **FEAT**: follow the client_info spec in the X-Client-Info header ([#2178](https://github.com/supabase/supabase-flutter/issues/2178)). ([bbed98cb](https://github.com/supabase/supabase-flutter/commit/bbed98cb5d7d7f1b250d25c9dafc5ed03da63eea))
 - **DOCS**: remove constructor dartdocs that only restate the class ([#2153](https://github.com/supabase/supabase-flutter/issues/2153)). ([395a49b6](https://github.com/supabase/supabase-flutter/commit/395a49b66d478f2c17b440979ed9de4f0417b235))
 - **BREAKING** **REFACTOR**: name the remaining auth and storage serializers fromJson and toJson ([#2165](https://github.com/supabase/supabase-flutter/issues/2165)). ([6efdfb92](https://github.com/supabase/supabase-flutter/commit/6efdfb92e0e22ef4716c61ee178b468493bfe9f7))
 - **BREAKING** **FIX**: keep request queries out of exception text and personal data out of toString ([#2166](https://github.com/supabase/supabase-flutter/issues/2166)). ([fa447c92](https://github.com/supabase/supabase-flutter/commit/fa447c9291f2e038c8e9e41a71cfc257d04792c6))
 - **BREAKING** **FIX**(realtime): make RealtimeChannel type safe, including its broadcast and Postgres change API ([#2161](https://github.com/supabase/supabase-flutter/issues/2161)). ([9881a389](https://github.com/supabase/supabase-flutter/commit/9881a38922040b8764da55681bb05f996f078439))
 - **BREAKING** **FIX**: keep caller values inside their URL path segment ([#2164](https://github.com/supabase/supabase-flutter/issues/2164)). ([cfe0939f](https://github.com/supabase/supabase-flutter/commit/cfe0939f3f847852e71276bd0ebd7a28439c5096))
 - **BREAKING** **FIX**(auth): reject access_token links when the flow type is PKCE ([#2156](https://github.com/supabase/supabase-flutter/issues/2156)). ([6b96f1ef](https://github.com/supabase/supabase-flutter/commit/6b96f1efb529454d78d554fb8c31d3ef2297622c))

#### `supabase_common` - `v3.0.0-dev.11`

 - **FEAT**: follow the client_info spec in the X-Client-Info header ([#2178](https://github.com/supabase/supabase-flutter/issues/2178)). ([bbed98cb](https://github.com/supabase/supabase-flutter/commit/bbed98cb5d7d7f1b250d25c9dafc5ed03da63eea))
 - **DOCS**: remove constructor dartdocs that only restate the class ([#2153](https://github.com/supabase/supabase-flutter/issues/2153)). ([395a49b6](https://github.com/supabase/supabase-flutter/commit/395a49b66d478f2c17b440979ed9de4f0417b235))
 - **BREAKING** **FIX**: keep request queries out of exception text and personal data out of toString ([#2166](https://github.com/supabase/supabase-flutter/issues/2166)). ([fa447c92](https://github.com/supabase/supabase-flutter/commit/fa447c9291f2e038c8e9e41a71cfc257d04792c6))
 - **BREAKING** **FIX**(realtime): make RealtimeChannel type safe, including its broadcast and Postgres change API ([#2161](https://github.com/supabase/supabase-flutter/issues/2161)). ([9881a389](https://github.com/supabase/supabase-flutter/commit/9881a38922040b8764da55681bb05f996f078439))
 - **BREAKING** **FIX**: keep caller values inside their URL path segment ([#2164](https://github.com/supabase/supabase-flutter/issues/2164)). ([cfe0939f](https://github.com/supabase/supabase-flutter/commit/cfe0939f3f847852e71276bd0ebd7a28439c5096))

#### `supabase_flutter` - `v3.0.0-dev.18`

 - **FIX**(auth): move a session stored under supabasePersistSessionKey to the storage key ([#2168](https://github.com/supabase/supabase-flutter/issues/2168)). ([b856e823](https://github.com/supabase/supabase-flutter/commit/b856e8238d698f93e9b01b6e2f8b3b63c0a80112))
 - **FEAT**(realtime): reconnect early when the network becomes reachable ([#2181](https://github.com/supabase/supabase-flutter/issues/2181)). ([8f9a33ec](https://github.com/supabase/supabase-flutter/commit/8f9a33ec4988303db13c5ae882d50edb8969bf8d))
 - **FEAT**(realtime): probe the connection when the app returns to the foreground ([#2179](https://github.com/supabase/supabase-flutter/issues/2179)). ([5540cda8](https://github.com/supabase/supabase-flutter/commit/5540cda85c6523557d3920519e6e2a7f64ac78a3))
 - **FEAT**: follow the client_info spec in the X-Client-Info header ([#2178](https://github.com/supabase/supabase-flutter/issues/2178)). ([bbed98cb](https://github.com/supabase/supabase-flutter/commit/bbed98cb5d7d7f1b250d25c9dafc5ed03da63eea))
 - **BREAKING** **FIX**(supabase): remove the channels and resumable uploads of a user on sign-out ([#2162](https://github.com/supabase/supabase-flutter/issues/2162)). ([87dfe23d](https://github.com/supabase/supabase-flutter/commit/87dfe23dc24058141fc7572e084b0fe9d020bb3c))
 - **BREAKING** **FIX**(realtime): make RealtimeChannel type safe, including its broadcast and Postgres change API ([#2161](https://github.com/supabase/supabase-flutter/issues/2161)). ([9881a389](https://github.com/supabase/supabase-flutter/commit/9881a38922040b8764da55681bb05f996f078439))
 - **BREAKING** **FIX**(supabase): reject a supabaseUrl that does not use https ([#2160](https://github.com/supabase/supabase-flutter/issues/2160)). ([33cce842](https://github.com/supabase/supabase-flutter/commit/33cce842d95a0c3c90ac1c54fb5d8e627ce0ebc3))
 - **BREAKING** **FIX**(realtime): throw when channel() reuses a topic with other options ([#2159](https://github.com/supabase/supabase-flutter/issues/2159)). ([d08ca074](https://github.com/supabase/supabase-flutter/commit/d08ca074f34bf991788e26c47627ed487943a061))
 - **BREAKING** **FIX**(supabase_flutter): reject a secret key in Supabase.initialize ([#2158](https://github.com/supabase/supabase-flutter/issues/2158)). ([c6594036](https://github.com/supabase/supabase-flutter/commit/c6594036c4a7dd744cc48576c45beb43c3c350f0))
 - **BREAKING** **FIX**(auth): reject access_token links when the flow type is PKCE ([#2156](https://github.com/supabase/supabase-flutter/issues/2156)). ([6b96f1ef](https://github.com/supabase/supabase-flutter/commit/6b96f1efb529454d78d554fb8c31d3ef2297622c))

#### `supabase_functions` - `v3.0.0-dev.13`

 - **BREAKING** **FIX**: keep request queries out of exception text and personal data out of toString ([#2166](https://github.com/supabase/supabase-flutter/issues/2166)). ([fa447c92](https://github.com/supabase/supabase-flutter/commit/fa447c9291f2e038c8e9e41a71cfc257d04792c6))
 - **BREAKING** **FIX**(realtime): make RealtimeChannel type safe, including its broadcast and Postgres change API ([#2161](https://github.com/supabase/supabase-flutter/issues/2161)). ([9881a389](https://github.com/supabase/supabase-flutter/commit/9881a38922040b8764da55681bb05f996f078439))
 - **BREAKING** **FIX**: keep caller values inside their URL path segment ([#2164](https://github.com/supabase/supabase-flutter/issues/2164)). ([cfe0939f](https://github.com/supabase/supabase-flutter/commit/cfe0939f3f847852e71276bd0ebd7a28439c5096))

#### `supabase_realtime` - `v3.0.0-dev.16`

 - **FEAT**(realtime): reconnect early when the network becomes reachable ([#2181](https://github.com/supabase/supabase-flutter/issues/2181)). ([8f9a33ec](https://github.com/supabase/supabase-flutter/commit/8f9a33ec4988303db13c5ae882d50edb8969bf8d))
 - **FEAT**(realtime): probe the connection when the app returns to the foreground ([#2179](https://github.com/supabase/supabase-flutter/issues/2179)). ([5540cda8](https://github.com/supabase/supabase-flutter/commit/5540cda85c6523557d3920519e6e2a7f64ac78a3))
 - **FEAT**: follow the client_info spec in the X-Client-Info header ([#2178](https://github.com/supabase/supabase-flutter/issues/2178)). ([bbed98cb](https://github.com/supabase/supabase-flutter/commit/bbed98cb5d7d7f1b250d25c9dafc5ed03da63eea))
 - **DOCS**: remove constructor dartdocs that only restate the class ([#2153](https://github.com/supabase/supabase-flutter/issues/2153)). ([395a49b6](https://github.com/supabase/supabase-flutter/commit/395a49b66d478f2c17b440979ed9de4f0417b235))
 - **BREAKING** **FIX**(realtime): take ReplayOption.since as a DateTime and make toJson internal ([#2182](https://github.com/supabase/supabase-flutter/issues/2182)). ([ac064913](https://github.com/supabase/supabase-flutter/commit/ac0649133620939b9a1c083a69841237396984b6))
 - **BREAKING** **FIX**: keep request queries out of exception text and personal data out of toString ([#2166](https://github.com/supabase/supabase-flutter/issues/2166)). ([fa447c92](https://github.com/supabase/supabase-flutter/commit/fa447c9291f2e038c8e9e41a71cfc257d04792c6))
 - **BREAKING** **FIX**(realtime): make RealtimeChannel type safe, including its broadcast and Postgres change API ([#2161](https://github.com/supabase/supabase-flutter/issues/2161)). ([9881a389](https://github.com/supabase/supabase-flutter/commit/9881a38922040b8764da55681bb05f996f078439))
 - **BREAKING** **FIX**(realtime): throw when channel() reuses a topic with other options ([#2159](https://github.com/supabase/supabase-flutter/issues/2159)). ([d08ca074](https://github.com/supabase/supabase-flutter/commit/d08ca074f34bf991788e26c47627ed487943a061))
 - **BREAKING** **FEAT**(realtime): persist broadcast messages for replay ([#2180](https://github.com/supabase/supabase-flutter/issues/2180)). ([97d8b4b7](https://github.com/supabase/supabase-flutter/commit/97d8b4b74b37b8ba723c377c56144b8598232b06))

#### `supabase_storage` - `v3.0.0-dev.15`

 - **FIX**(storage): keep resumable upload requests on the storage origin ([#2163](https://github.com/supabase/supabase-flutter/issues/2163)). ([ea15518c](https://github.com/supabase/supabase-flutter/commit/ea15518c76ad45501178912a7463c5b8411bed57))
 - **DOCS**: remove constructor dartdocs that only restate the class ([#2153](https://github.com/supabase/supabase-flutter/issues/2153)). ([395a49b6](https://github.com/supabase/supabase-flutter/commit/395a49b66d478f2c17b440979ed9de4f0417b235))
 - **BREAKING** **REFACTOR**: name the remaining auth and storage serializers fromJson and toJson ([#2165](https://github.com/supabase/supabase-flutter/issues/2165)). ([6efdfb92](https://github.com/supabase/supabase-flutter/commit/6efdfb92e0e22ef4716c61ee178b468493bfe9f7))
 - **BREAKING** **FIX**: keep request queries out of exception text and personal data out of toString ([#2166](https://github.com/supabase/supabase-flutter/issues/2166)). ([fa447c92](https://github.com/supabase/supabase-flutter/commit/fa447c9291f2e038c8e9e41a71cfc257d04792c6))
 - **BREAKING** **FIX**(supabase): remove the channels and resumable uploads of a user on sign-out ([#2162](https://github.com/supabase/supabase-flutter/issues/2162)). ([87dfe23d](https://github.com/supabase/supabase-flutter/commit/87dfe23dc24058141fc7572e084b0fe9d020bb3c))
 - **BREAKING** **FIX**(realtime): make RealtimeChannel type safe, including its broadcast and Postgres change API ([#2161](https://github.com/supabase/supabase-flutter/issues/2161)). ([9881a389](https://github.com/supabase/supabase-flutter/commit/9881a38922040b8764da55681bb05f996f078439))
 - **BREAKING** **FIX**: keep caller values inside their URL path segment ([#2164](https://github.com/supabase/supabase-flutter/issues/2164)). ([cfe0939f](https://github.com/supabase/supabase-flutter/commit/cfe0939f3f847852e71276bd0ebd7a28439c5096))

#### `supabase_test` - `v0.9.0`

 - **BREAKING** **REFACTOR**: name the remaining auth and storage serializers fromJson and toJson ([#2165](https://github.com/supabase/supabase-flutter/issues/2165)). ([6efdfb92](https://github.com/supabase/supabase-flutter/commit/6efdfb92e0e22ef4716c61ee178b468493bfe9f7))
 - **BREAKING** **FIX**(realtime): make RealtimeChannel type safe, including its broadcast and Postgres change API ([#2161](https://github.com/supabase/supabase-flutter/issues/2161)). ([9881a389](https://github.com/supabase/supabase-flutter/commit/9881a38922040b8764da55681bb05f996f078439))
 - **BREAKING** **FIX**: keep caller values inside their URL path segment ([#2164](https://github.com/supabase/supabase-flutter/issues/2164)). ([cfe0939f](https://github.com/supabase/supabase-flutter/commit/cfe0939f3f847852e71276bd0ebd7a28439c5096))
 - **BREAKING** **FEAT**(realtime): persist broadcast messages for replay ([#2180](https://github.com/supabase/supabase-flutter/issues/2180)). ([97d8b4b7](https://github.com/supabase/supabase-flutter/commit/97d8b4b74b37b8ba723c377c56144b8598232b06))

#### `supabase_typegen` - `v0.9.1`

 - **FIX**(typegen): keep stdin's descriptor taken so dart format does not hang ([#2175](https://github.com/supabase/supabase-flutter/issues/2175)). ([4be78a64](https://github.com/supabase/supabase-flutter/commit/4be78a6426a707f3395b5fcc59226cd72343e56a))
 - **FEAT**(typegen): warn when the project does not depend on supabase_typegen ([#2174](https://github.com/supabase/supabase-flutter/issues/2174)). ([2c39ca7a](https://github.com/supabase/supabase-flutter/commit/2c39ca7acde563bc7f3a769b3a2491f8cee46e6a))
 - **DOCS**: remove constructor dartdocs that only restate the class ([#2153](https://github.com/supabase/supabase-flutter/issues/2153)). ([395a49b6](https://github.com/supabase/supabase-flutter/commit/395a49b66d478f2c17b440979ed9de4f0417b235))
 - **DOCS**(typegen): add an example ([#2155](https://github.com/supabase/supabase-flutter/issues/2155)). ([e64b10c0](https://github.com/supabase/supabase-flutter/commit/e64b10c036f7e47f5cc258b2cf8a666d3989e372))


## 2026-11-11

### Changes

---

Packages with breaking changes:

 - [`postgrest` - `v3.0.0-dev.17`](#postgrest---v300-dev17)
 - [`supabase` - `v3.0.0-dev.17`](#supabase---v300-dev17)
 - [`supabase_flutter` - `v3.0.0-dev.17`](#supabase_flutter---v300-dev17)
 - [`supabase_storage` - `v3.0.0-dev.14`](#supabase_storage---v300-dev14)
 - [`supabase_test` - `v0.8.0`](#supabase_test---v080)
 - [`supabase_typegen` - `v0.9.0`](#supabase_typegen---v090)

Packages with other changes:

 - [`supabase_realtime` - `v3.0.0-dev.15`](#supabase_realtime---v300-dev15)
 - [`supabase_flutter_web_auth` - `v0.3.1`](#supabase_flutter_web_auth---v031)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_flutter_web_auth` - `v0.3.1`

---

#### `postgrest` - `v3.0.0-dev.17`

 - **FEAT**(typegen): generate typed getters for partial rows ([#2138](https://github.com/supabase/supabase-flutter/issues/2138)). ([48e0e47c](https://github.com/supabase/supabase-flutter/commit/48e0e47c01500a7800f350c2b9e456dbef6d0941))
 - **FEAT**(typegen): name the extensions a show import needs ([#2139](https://github.com/supabase/supabase-flutter/issues/2139)). ([efe9e947](https://github.com/supabase/supabase-flutter/commit/efe9e947baabb316b13fab746e36ceb5ab5dcd13))
 - **FEAT**(postgrest): construct a PostgrestPartialRow outside a query ([#2132](https://github.com/supabase/supabase-flutter/issues/2132)). ([1fc7500c](https://github.com/supabase/supabase-flutter/commit/1fc7500c0d0200eb7753a6e75eb35d6f08fe371d))
 - **BREAKING** **FEAT**(typegen): null writes SQL NULL in generated Insert/Update types and RPC arguments ([#2147](https://github.com/supabase/supabase-flutter/issues/2147)). ([53e34797](https://github.com/supabase/supabase-flutter/commit/53e347976ff7768f3926b139a41e6b713b1a12f4))

#### `supabase` - `v3.0.0-dev.17`

 - **FEAT**(typegen): generate typed getters for partial rows ([#2138](https://github.com/supabase/supabase-flutter/issues/2138)). ([48e0e47c](https://github.com/supabase/supabase-flutter/commit/48e0e47c01500a7800f350c2b9e456dbef6d0941))
 - **FEAT**(realtime): read v2 broadcasts and opt in to sending them to v2 clients ([#2145](https://github.com/supabase/supabase-flutter/issues/2145)). ([d613866a](https://github.com/supabase/supabase-flutter/commit/d613866a1527ba4fdb082eac6728dd0e08dcffa8))
 - **FEAT**(typegen): name the extensions a show import needs ([#2139](https://github.com/supabase/supabase-flutter/issues/2139)). ([efe9e947](https://github.com/supabase/supabase-flutter/commit/efe9e947baabb316b13fab746e36ceb5ab5dcd13))
 - **FEAT**(postgrest): construct a PostgrestPartialRow outside a query ([#2132](https://github.com/supabase/supabase-flutter/issues/2132)). ([1fc7500c](https://github.com/supabase/supabase-flutter/commit/1fc7500c0d0200eb7753a6e75eb35d6f08fe371d))
 - **DOCS**: say where the package skills install ([#2133](https://github.com/supabase/supabase-flutter/issues/2133)). ([5d08e46d](https://github.com/supabase/supabase-flutter/commit/5d08e46d4315ec71b25e5e8eb99e0cbf010413ce))
 - **BREAKING** **FEAT**(typegen): null writes SQL NULL in generated Insert/Update types and RPC arguments ([#2147](https://github.com/supabase/supabase-flutter/issues/2147)). ([53e34797](https://github.com/supabase/supabase-flutter/commit/53e347976ff7768f3926b139a41e6b713b1a12f4))

#### `supabase_flutter` - `v3.0.0-dev.17`

 - **FEAT**(typegen): generate typed getters for partial rows ([#2138](https://github.com/supabase/supabase-flutter/issues/2138)). ([48e0e47c](https://github.com/supabase/supabase-flutter/commit/48e0e47c01500a7800f350c2b9e456dbef6d0941))
 - **FEAT**(realtime): read v2 broadcasts and opt in to sending them to v2 clients ([#2145](https://github.com/supabase/supabase-flutter/issues/2145)). ([d613866a](https://github.com/supabase/supabase-flutter/commit/d613866a1527ba4fdb082eac6728dd0e08dcffa8))
 - **FEAT**(typegen): name the extensions a show import needs ([#2139](https://github.com/supabase/supabase-flutter/issues/2139)). ([efe9e947](https://github.com/supabase/supabase-flutter/commit/efe9e947baabb316b13fab746e36ceb5ab5dcd13))
 - **FEAT**(postgrest): construct a PostgrestPartialRow outside a query ([#2132](https://github.com/supabase/supabase-flutter/issues/2132)). ([1fc7500c](https://github.com/supabase/supabase-flutter/commit/1fc7500c0d0200eb7753a6e75eb35d6f08fe371d))
 - **DOCS**: say where the package skills install ([#2133](https://github.com/supabase/supabase-flutter/issues/2133)). ([5d08e46d](https://github.com/supabase/supabase-flutter/commit/5d08e46d4315ec71b25e5e8eb99e0cbf010413ce))
 - **BREAKING** **FEAT**(typegen): null writes SQL NULL in generated Insert/Update types and RPC arguments ([#2147](https://github.com/supabase/supabase-flutter/issues/2147)). ([53e34797](https://github.com/supabase/supabase-flutter/commit/53e347976ff7768f3926b139a41e6b713b1a12f4))

#### `supabase_storage` - `v3.0.0-dev.14`

 - **BREAKING** **FEAT**(storage): make list the cursor-based listing and drop the legacy list endpoint ([#2150](https://github.com/supabase/supabase-flutter/issues/2150)). ([11e1d189](https://github.com/supabase/supabase-flutter/commit/11e1d1890146c4efe2fd6702a93744c5055388ce))

#### `supabase_test` - `v0.8.0`

 - **FEAT**(typegen): generate typed getters for partial rows ([#2138](https://github.com/supabase/supabase-flutter/issues/2138)). ([48e0e47c](https://github.com/supabase/supabase-flutter/commit/48e0e47c01500a7800f350c2b9e456dbef6d0941))
 - **FEAT**(postgrest): construct a PostgrestPartialRow outside a query ([#2132](https://github.com/supabase/supabase-flutter/issues/2132)). ([1fc7500c](https://github.com/supabase/supabase-flutter/commit/1fc7500c0d0200eb7753a6e75eb35d6f08fe371d))
 - **BREAKING** **FEAT**(storage): make list the cursor-based listing and drop the legacy list endpoint ([#2150](https://github.com/supabase/supabase-flutter/issues/2150)). ([11e1d189](https://github.com/supabase/supabase-flutter/commit/11e1d1890146c4efe2fd6702a93744c5055388ce))
 - **BREAKING** **FEAT**(typegen): null writes SQL NULL in generated Insert/Update types and RPC arguments ([#2147](https://github.com/supabase/supabase-flutter/issues/2147)). ([53e34797](https://github.com/supabase/supabase-flutter/commit/53e347976ff7768f3926b139a41e6b713b1a12f4))

#### `supabase_typegen` - `v0.9.0`

 - **FIX**(typegen): type the partial row getter of a column of an unknown type as Object? ([#2148](https://github.com/supabase/supabase-flutter/issues/2148)). ([5b720b51](https://github.com/supabase/supabase-flutter/commit/5b720b516fb00d3484cfaa091c62679abd0d1d67))
 - **FEAT**(typegen): generate typed getters for partial rows ([#2138](https://github.com/supabase/supabase-flutter/issues/2138)). ([48e0e47c](https://github.com/supabase/supabase-flutter/commit/48e0e47c01500a7800f350c2b9e456dbef6d0941))
 - **FEAT**(typegen): name the extensions a show import needs ([#2139](https://github.com/supabase/supabase-flutter/issues/2139)). ([efe9e947](https://github.com/supabase/supabase-flutter/commit/efe9e947baabb316b13fab746e36ceb5ab5dcd13))
 - **FEAT**(typegen): generate toJson and copyWith on the Insert and Update types ([#2137](https://github.com/supabase/supabase-flutter/issues/2137)). ([fcf2739f](https://github.com/supabase/supabase-flutter/commit/fcf2739f523c08bb6d035c59b5412db7048fc5cf))
 - **DOCS**(typegen): document --workdir and --remote=<db-url> for gen types ([#2134](https://github.com/supabase/supabase-flutter/issues/2134)). ([2e7d2f63](https://github.com/supabase/supabase-flutter/commit/2e7d2f636de297b527dc80d62b2bbdf36ead8189))
 - **BREAKING** **FIX**(typegen): make GET opt-in for generated function calls ([#2146](https://github.com/supabase/supabase-flutter/issues/2146)). ([584b48f5](https://github.com/supabase/supabase-flutter/commit/584b48f5036e851d9061c88720b1b5e85d2e0fac))
 - **BREAKING** **FEAT**(typegen): null writes SQL NULL in generated Insert/Update types and RPC arguments ([#2147](https://github.com/supabase/supabase-flutter/issues/2147)). ([53e34797](https://github.com/supabase/supabase-flutter/commit/53e347976ff7768f3926b139a41e6b713b1a12f4))
 - **BREAKING** **FEAT**(typegen): enums from check constraints, JSON Schema types and non-null RETURNS TABLE columns ([#2135](https://github.com/supabase/supabase-flutter/issues/2135)). ([f16172e2](https://github.com/supabase/supabase-flutter/commit/f16172e2a2661f7220778fa67ad13da457313d15))

#### `supabase_realtime` - `v3.0.0-dev.15`

 - **FEAT**(realtime): read v2 broadcasts and opt in to sending them to v2 clients ([#2145](https://github.com/supabase/supabase-flutter/issues/2145)). ([d613866a](https://github.com/supabase/supabase-flutter/commit/d613866a1527ba4fdb082eac6728dd0e08dcffa8))


## 2026-11-05

### Changes

---

Packages with breaking changes:

 - [`postgrest` - `v3.0.0-dev.16`](#postgrest---v300-dev16)
 - [`supabase` - `v3.0.0-dev.16`](#supabase---v300-dev16)
 - [`supabase_auth` - `v3.0.0-dev.14`](#supabase_auth---v300-dev14)
 - [`supabase_flutter` - `v3.0.0-dev.16`](#supabase_flutter---v300-dev16)
 - [`supabase_flutter_web_auth` - `v0.3.0`](#supabase_flutter_web_auth---v030)
 - [`supabase_realtime` - `v3.0.0-dev.14`](#supabase_realtime---v300-dev14)
 - [`supabase_storage` - `v3.0.0-dev.13`](#supabase_storage---v300-dev13)
 - [`supabase_test` - `v0.7.0`](#supabase_test---v070)

Packages with other changes:

 - [`supabase_functions` - `v3.0.0-dev.12`](#supabase_functions---v300-dev12)
 - [`supabase_typegen` - `v0.8.2`](#supabase_typegen---v082)

---

#### `postgrest` - `v3.0.0-dev.16`

 - **FIX**(postgrest): explain a maybeSingle() function call that returns no row object ([#2116](https://github.com/supabase/supabase-flutter/issues/2116)). ([d7eb4936](https://github.com/supabase/supabase-flutter/commit/d7eb4936613840b661f1b97c2a892f40c19c9c1d))
 - **FIX**(postgrest): count the rows of a maybeSingle() read from Content-Range ([#2113](https://github.com/supabase/supabase-flutter/issues/2113)). ([e19c2626](https://github.com/supabase/supabase-flutter/commit/e19c2626ed665aa5565f1c58cc1cc09bccc1897d))
 - **BREAKING** **FIX**(postgrest): remove defaultToNull from the typed insert and upsert methods ([#2106](https://github.com/supabase/supabase-flutter/issues/2106)). ([886f3d05](https://github.com/supabase/supabase-flutter/commit/886f3d05f43615aef6881a81cd264c1b4f1467f8))

#### `supabase` - `v3.0.0-dev.16`

 - **DOCS**(supabase_typegen): say when to regenerate the schema in the package skills ([#2115](https://github.com/supabase/supabase-flutter/issues/2115)). ([8bf5f102](https://github.com/supabase/supabase-flutter/commit/8bf5f10226f2f8305ff474660b55722080abf239))
 - **BREAKING** **FIX**(realtime): align reconnect, rejoin and heartbeat recovery with the SDK spec ([#2114](https://github.com/supabase/supabase-flutter/issues/2114)). ([5e69683b](https://github.com/supabase/supabase-flutter/commit/5e69683bf62d5bde666f528f5c986cad00e3fb67))
 - **BREAKING** **FIX**(postgrest): remove defaultToNull from the typed insert and upsert methods ([#2106](https://github.com/supabase/supabase-flutter/issues/2106)). ([886f3d05](https://github.com/supabase/supabase-flutter/commit/886f3d05f43615aef6881a81cd264c1b4f1467f8))
 - **BREAKING** **FEAT**(storage): return the response head from downloadStream before the body ([#2105](https://github.com/supabase/supabase-flutter/issues/2105)). ([cdfd66cb](https://github.com/supabase/supabase-flutter/commit/cdfd66cb225d2a8a9fc8b334eaba3375b506da0d))

#### `supabase_auth` - `v3.0.0-dev.14`

 - **FIX**(supabase_auth): keep a refresh that overlaps updateUser ([#2122](https://github.com/supabase/supabase-flutter/issues/2122)). ([81cff845](https://github.com/supabase/supabase-flutter/commit/81cff84551109db2913432d121aa058028f49065))
 - **FIX**(auth): sign out as asked when a global or others sign out finds the refresh token rejected ([#2110](https://github.com/supabase/supabase-flutter/issues/2110)). ([f0844018](https://github.com/supabase/supabase-flutter/commit/f08440186cd89a58953da70b89de70d630454447))
 - **FIX**(auth): fail a global or others sign out answered with session_not_found ([#2108](https://github.com/supabase/supabase-flutter/issues/2108)). ([95a2fc52](https://github.com/supabase/supabase-flutter/commit/95a2fc52af4ddad8a992a6c106861c10bc3f1f69))
 - **FIX**(auth): emit a sessionMissing sign out for an unreadable stored session at startup ([#2107](https://github.com/supabase/supabase-flutter/issues/2107)). ([79cd3568](https://github.com/supabase/supabase-flutter/commit/79cd356887f5caf1e8be1207f4ffaf645bb77b61))
 - **BREAKING** **FIX**(auth): judge session expiry from the time the device received it ([#2123](https://github.com/supabase/supabase-flutter/issues/2123)). ([f075820d](https://github.com/supabase/supabase-flutter/commit/f075820d3ea97a958f627e18cb322cbd91253b24))
 - **BREAKING** **FIX**(supabase_flutter): only take auth redirects from deep links by default ([#2126](https://github.com/supabase/supabase-flutter/issues/2126)). ([1e1448ef](https://github.com/supabase/supabase-flutter/commit/1e1448efbec1b15c0ba7337eaf09393044a90993))
 - **BREAKING** **FIX**(auth): align signOut with the sign-out spec ([#2111](https://github.com/supabase/supabase-flutter/issues/2111)). ([de2ed636](https://github.com/supabase/supabase-flutter/commit/de2ed636aa977ed083cc6829ea85846832a8b621))

#### `supabase_flutter` - `v3.0.0-dev.16`

 - **FIX**(auth): sign out as asked when a global or others sign out finds the refresh token rejected ([#2110](https://github.com/supabase/supabase-flutter/issues/2110)). ([f0844018](https://github.com/supabase/supabase-flutter/commit/f08440186cd89a58953da70b89de70d630454447))
 - **DOCS**(supabase_typegen): say when to regenerate the schema in the package skills ([#2115](https://github.com/supabase/supabase-flutter/issues/2115)). ([8bf5f102](https://github.com/supabase/supabase-flutter/commit/8bf5f10226f2f8305ff474660b55722080abf239))
 - **BREAKING** **FIX**(supabase_flutter): only take auth redirects from deep links by default ([#2126](https://github.com/supabase/supabase-flutter/issues/2126)). ([1e1448ef](https://github.com/supabase/supabase-flutter/commit/1e1448efbec1b15c0ba7337eaf09393044a90993))
 - **BREAKING** **FIX**(auth): align signOut with the sign-out spec ([#2111](https://github.com/supabase/supabase-flutter/issues/2111)). ([de2ed636](https://github.com/supabase/supabase-flutter/commit/de2ed636aa977ed083cc6829ea85846832a8b621))
 - **BREAKING** **FIX**(postgrest): remove defaultToNull from the typed insert and upsert methods ([#2106](https://github.com/supabase/supabase-flutter/issues/2106)). ([886f3d05](https://github.com/supabase/supabase-flutter/commit/886f3d05f43615aef6881a81cd264c1b4f1467f8))

#### `supabase_flutter_web_auth` - `v0.3.0`

 - **BREAKING** **FIX**(auth): align signOut with the sign-out spec ([#2111](https://github.com/supabase/supabase-flutter/issues/2111)). ([de2ed636](https://github.com/supabase/supabase-flutter/commit/de2ed636aa977ed083cc6829ea85846832a8b621))

#### `supabase_realtime` - `v3.0.0-dev.14`

 - **FIX**(realtime): time out a hung accessToken callback ([#2124](https://github.com/supabase/supabase-flutter/issues/2124)). ([290fdb0e](https://github.com/supabase/supabase-flutter/commit/290fdb0e2fadb6d0af7ecdac43d40f003d3e9690))
 - **BREAKING** **FIX**(realtime): classify channel join errors and stop retrying fatal ones ([#2125](https://github.com/supabase/supabase-flutter/issues/2125)). ([72c3db96](https://github.com/supabase/supabase-flutter/commit/72c3db96b0471a99095c35d006abde2220fe3987))
 - **BREAKING** **FIX**(realtime): align reconnect, rejoin and heartbeat recovery with the SDK spec ([#2114](https://github.com/supabase/supabase-flutter/issues/2114)). ([5e69683b](https://github.com/supabase/supabase-flutter/commit/5e69683bf62d5bde666f528f5c986cad00e3fb67))

#### `supabase_storage` - `v3.0.0-dev.13`

 - **FIX**(storage): find Content-Encoding in any casing when sizing a download ([#2109](https://github.com/supabase/supabase-flutter/issues/2109)). ([ed2c8748](https://github.com/supabase/supabase-flutter/commit/ed2c8748601788c47d21e91ba2174683cee88721))
 - **BREAKING** **FEAT**(storage): return the response head from downloadStream before the body ([#2105](https://github.com/supabase/supabase-flutter/issues/2105)). ([cdfd66cb](https://github.com/supabase/supabase-flutter/commit/cdfd66cb225d2a8a9fc8b334eaba3375b506da0d))

#### `supabase_test` - `v0.7.0`

 - **BREAKING** **FIX**(auth): judge session expiry from the time the device received it ([#2123](https://github.com/supabase/supabase-flutter/issues/2123)). ([f075820d](https://github.com/supabase/supabase-flutter/commit/f075820d3ea97a958f627e18cb322cbd91253b24))
 - **BREAKING** **FIX**(realtime): classify channel join errors and stop retrying fatal ones ([#2125](https://github.com/supabase/supabase-flutter/issues/2125)). ([72c3db96](https://github.com/supabase/supabase-flutter/commit/72c3db96b0471a99095c35d006abde2220fe3987))

#### `supabase_functions` - `v3.0.0-dev.12`

 - **FIX**(functions): keep a query string in the function name when adding query parameters ([#2120](https://github.com/supabase/supabase-flutter/issues/2120)). ([e5daacd1](https://github.com/supabase/supabase-flutter/commit/e5daacd1992a35613b1c15d9899612f88eadbd9b))

#### `supabase_typegen` - `v0.8.2`

 - **FIX**(typegen): key view columns into hidden-schema tables deterministically ([#2130](https://github.com/supabase/supabase-flutter/issues/2130)). ([c5953f73](https://github.com/supabase/supabase-flutter/commit/c5953f73f3fd5be62e00eb3b8be5b259b3aa6a8a))
 - **DOCS**(supabase_typegen): say when to regenerate the schema in the package skills ([#2115](https://github.com/supabase/supabase-flutter/issues/2115)). ([8bf5f102](https://github.com/supabase/supabase-flutter/commit/8bf5f10226f2f8305ff474660b55722080abf239))


## 2026-10-29

### Changes

---

Packages with breaking changes:

 - [`supabase_auth` - `v3.0.0-dev.13`](#supabase_auth---v300-dev13)

Packages with other changes:

 - [`iceberg` - `v0.3.1`](#iceberg---v031)
 - [`postgrest` - `v3.0.0-dev.15`](#postgrest---v300-dev15)
 - [`supabase` - `v3.0.0-dev.15`](#supabase---v300-dev15)
 - [`supabase_common` - `v3.0.0-dev.10`](#supabase_common---v300-dev10)
 - [`supabase_flutter` - `v3.0.0-dev.15`](#supabase_flutter---v300-dev15)
 - [`supabase_functions` - `v3.0.0-dev.11`](#supabase_functions---v300-dev11)
 - [`supabase_realtime` - `v3.0.0-dev.13`](#supabase_realtime---v300-dev13)
 - [`supabase_storage` - `v3.0.0-dev.12`](#supabase_storage---v300-dev12)
 - [`supabase_typegen` - `v0.8.1`](#supabase_typegen---v081)
 - [`supabase_test` - `v0.6.2`](#supabase_test---v062)
 - [`supabase_flutter_web_auth` - `v0.2.2`](#supabase_flutter_web_auth---v022)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_test` - `v0.6.2`
 - `supabase_flutter_web_auth` - `v0.2.2`

---

#### `supabase_auth` - `v3.0.0-dev.13`

 - **REFACTOR**: name the description argument of jsonObject and jsonObjectList ([#2097](https://github.com/supabase/supabase-flutter/issues/2097)). ([659cf76b](https://github.com/supabase/supabase-flutter/commit/659cf76b59a0ba7c4f3c91d67a1d181864fa9797))
 - **REFACTOR**: share the JsonFields helper through supabase_common ([#2082](https://github.com/supabase/supabase-flutter/issues/2082)). ([f45bc196](https://github.com/supabase/supabase-flutter/commit/f45bc19652ba4627e6d951d5a3605e2fa7c41eb6))
 - **FIX**(auth): align getClaims and ErrorCode with the canonical spec ([#2099](https://github.com/supabase/supabase-flutter/issues/2099)). ([54bcd2ff](https://github.com/supabase/supabase-flutter/commit/54bcd2ff3c17320695c4e6c8d503be522c99ebd1))
 - **FIX**: build per request log messages lazily and lower redundant log records to fine ([#2101](https://github.com/supabase/supabase-flutter/issues/2101)). ([b7ccb177](https://github.com/supabase/supabase-flutter/commit/b7ccb177101b0f5564b32a9493d8bdc7e8a18b4d))
 - **FIX**: keep query strings, header values, payloads and user objects out of diagnostic logs ([#2095](https://github.com/supabase/supabase-flutter/issues/2095)). ([75d21fdc](https://github.com/supabase/supabase-flutter/commit/75d21fdc70651df26ba461d4b91f678a236c5e54))
 - **FIX**(auth): honor allowExpired when verifying asymmetric tokens in getClaims ([#2094](https://github.com/supabase/supabase-flutter/issues/2094)). ([68ce0800](https://github.com/supabase/supabase-flutter/commit/68ce08002ab45f143fb0b2a581da68698ac7f251))
 - **FIX**(auth): keep PKCE verifiers when an email response is malformed ([#2096](https://github.com/supabase/supabase-flutter/issues/2096)). ([33751792](https://github.com/supabase/supabase-flutter/commit/33751792fdf5119254aecad63feb4781c76193c6))
 - **FIX**(auth): check the token header algorithm against the matched JWK in getClaims ([#2091](https://github.com/supabase/supabase-flutter/issues/2091)). ([4db0e290](https://github.com/supabase/supabase-flutter/commit/4db0e2909743347a9af64f56cafa79d223d8abf8))
 - **FIX**(auth): read decoded JSON through JsonFields ([#2086](https://github.com/supabase/supabase-flutter/issues/2086)). ([ce697772](https://github.com/supabase/supabase-flutter/commit/ce697772848e6407148ec96b6409c5126afd2491))
 - **FIX**: check the shape of auth payloads and onError results instead of catching TypeError ([#2081](https://github.com/supabase/supabase-flutter/issues/2081)). ([48cd29f2](https://github.com/supabase/supabase-flutter/commit/48cd29f2a2c36bc4f12a2b1c3bf6ce7013154881))
 - **FIX**: check input shapes instead of catching TypeError and NoSuchMethodError ([#2080](https://github.com/supabase/supabase-flutter/issues/2080)). ([b4d8fc01](https://github.com/supabase/supabase-flutter/commit/b4d8fc015466c9ba8065cec62963543d6c233108))
 - **FIX**(auth): drop the error handling for servers without error codes and dead JWT rethrows ([#2077](https://github.com/supabase/supabase-flutter/issues/2077)). ([855b811d](https://github.com/supabase/supabase-flutter/commit/855b811d90d11a0fcad37a0f39177869324454e2))
 - **DOCS**: document SDK compatibility with Supabase services ([#2074](https://github.com/supabase/supabase-flutter/issues/2074)). ([072eee45](https://github.com/supabase/supabase-flutter/commit/072eee4561eea35ad9dc49886497fbec402ed848))
 - **BREAKING** **REFACTOR**(auth): rename AuthPKCEGrantCodeExchangeError to AuthPKCEGrantCodeExchangeException ([#2079](https://github.com/supabase/supabase-flutter/issues/2079)). ([ac6f0522](https://github.com/supabase/supabase-flutter/commit/ac6f0522f5bd2837dc640b94c7a04f311641533c))

#### `iceberg` - `v0.3.1`

 - **FIX**: build per request log messages lazily and lower redundant log records to fine ([#2101](https://github.com/supabase/supabase-flutter/issues/2101)). ([b7ccb177](https://github.com/supabase/supabase-flutter/commit/b7ccb177101b0f5564b32a9493d8bdc7e8a18b4d))
 - **FIX**: keep query strings, header values, payloads and user objects out of diagnostic logs ([#2095](https://github.com/supabase/supabase-flutter/issues/2095)). ([75d21fdc](https://github.com/supabase/supabase-flutter/commit/75d21fdc70651df26ba461d4b91f678a236c5e54))
 - **FIX**(realtime): read decoded JSON through JsonFields ([#2085](https://github.com/supabase/supabase-flutter/issues/2085)). ([84e18263](https://github.com/supabase/supabase-flutter/commit/84e182632087c852214dd1c03fd645fbf8af3e29))
 - **FIX**(iceberg): read decoded JSON through JsonFields ([#2084](https://github.com/supabase/supabase-flutter/issues/2084)). ([607d1514](https://github.com/supabase/supabase-flutter/commit/607d15143a5c68b230d23962f77e1d45973cd52c))

#### `postgrest` - `v3.0.0-dev.15`

 - **FIX**: build per request log messages lazily and lower redundant log records to fine ([#2101](https://github.com/supabase/supabase-flutter/issues/2101)). ([b7ccb177](https://github.com/supabase/supabase-flutter/commit/b7ccb177101b0f5564b32a9493d8bdc7e8a18b4d))
 - **FIX**(postgrest): read the count of an embedded relation through JsonFields ([#2087](https://github.com/supabase/supabase-flutter/issues/2087)). ([b76fd5e9](https://github.com/supabase/supabase-flutter/commit/b76fd5e99c1c55088336e984235c9c59a8e54610))
 - **FIX**: keep query strings, header values, payloads and user objects out of diagnostic logs ([#2095](https://github.com/supabase/supabase-flutter/issues/2095)). ([75d21fdc](https://github.com/supabase/supabase-flutter/commit/75d21fdc70651df26ba461d4b91f678a236c5e54))
 - **FIX**(postgrest): merge a Prefer header set with setHeader instead of replacing it ([#2090](https://github.com/supabase/supabase-flutter/issues/2090)). ([c2e8faf1](https://github.com/supabase/supabase-flutter/commit/c2e8faf1cbbd200216493a70c08fb2ecd2a8d49d))
 - **FIX**: check the shape of auth payloads and onError results instead of catching TypeError ([#2081](https://github.com/supabase/supabase-flutter/issues/2081)). ([48cd29f2](https://github.com/supabase/supabase-flutter/commit/48cd29f2a2c36bc4f12a2b1c3bf6ce7013154881))
 - **FIX**(postgrest): keep the original stack trace when an async whenComplete action rethrows ([#2078](https://github.com/supabase/supabase-flutter/issues/2078)). ([1be5285c](https://github.com/supabase/supabase-flutter/commit/1be5285c7eeee55bb2adb8b457251c6c742aa21f))
 - **FIX**: check input shapes instead of catching TypeError and NoSuchMethodError ([#2080](https://github.com/supabase/supabase-flutter/issues/2080)). ([b4d8fc01](https://github.com/supabase/supabase-flutter/commit/b4d8fc015466c9ba8065cec62963543d6c233108))
 - **FEAT**(postgrest): write nothing for empty typed insertAll and upsertAll, accept a raw access token per request ([#2100](https://github.com/supabase/supabase-flutter/issues/2100)). ([3e214140](https://github.com/supabase/supabase-flutter/commit/3e2141403ac92d2892fb16cb8506b06fb1c2b361))
 - **FEAT**(postgrest): send features=typed-api in X-Client-Info for typed API requests ([#2072](https://github.com/supabase/supabase-flutter/issues/2072)). ([a825ebd8](https://github.com/supabase/supabase-flutter/commit/a825ebd8c401da56a59ed6928c99137cf5241158))
 - **DOCS**: document SDK compatibility with Supabase services ([#2074](https://github.com/supabase/supabase-flutter/issues/2074)). ([072eee45](https://github.com/supabase/supabase-flutter/commit/072eee4561eea35ad9dc49886497fbec402ed848))

#### `supabase` - `v3.0.0-dev.15`

 - **FIX**: build per request log messages lazily and lower redundant log records to fine ([#2101](https://github.com/supabase/supabase-flutter/issues/2101)). ([b7ccb177](https://github.com/supabase/supabase-flutter/commit/b7ccb177101b0f5564b32a9493d8bdc7e8a18b4d))
 - **FIX**(postgrest): read the count of an embedded relation through JsonFields ([#2087](https://github.com/supabase/supabase-flutter/issues/2087)). ([b76fd5e9](https://github.com/supabase/supabase-flutter/commit/b76fd5e99c1c55088336e984235c9c59a8e54610))
 - **FIX**: keep query strings, header values, payloads and user objects out of diagnostic logs ([#2095](https://github.com/supabase/supabase-flutter/issues/2095)). ([75d21fdc](https://github.com/supabase/supabase-flutter/commit/75d21fdc70651df26ba461d4b91f678a236c5e54))
 - **FIX**(supabase): refresh the realtime access token on reconnects and heartbeats ([#2075](https://github.com/supabase/supabase-flutter/issues/2075)). ([3a1a9738](https://github.com/supabase/supabase-flutter/commit/3a1a97387b1021a6c4c2442e88df955ae40a9a9d))
 - **FEAT**(postgrest): send features=typed-api in X-Client-Info for typed API requests ([#2072](https://github.com/supabase/supabase-flutter/issues/2072)). ([a825ebd8](https://github.com/supabase/supabase-flutter/commit/a825ebd8c401da56a59ed6928c99137cf5241158))
 - **DOCS**: document SDK compatibility with Supabase services ([#2074](https://github.com/supabase/supabase-flutter/issues/2074)). ([072eee45](https://github.com/supabase/supabase-flutter/commit/072eee4561eea35ad9dc49886497fbec402ed848))

#### `supabase_common` - `v3.0.0-dev.10`

 - **REFACTOR**: name the description argument of jsonObject and jsonObjectList ([#2097](https://github.com/supabase/supabase-flutter/issues/2097)). ([659cf76b](https://github.com/supabase/supabase-flutter/commit/659cf76b59a0ba7c4f3c91d67a1d181864fa9797))
 - **REFACTOR**: share the JsonFields helper through supabase_common ([#2082](https://github.com/supabase/supabase-flutter/issues/2082)). ([f45bc196](https://github.com/supabase/supabase-flutter/commit/f45bc19652ba4627e6d951d5a3605e2fa7c41eb6))
 - **FIX**: keep query strings, header values, payloads and user objects out of diagnostic logs ([#2095](https://github.com/supabase/supabase-flutter/issues/2095)). ([75d21fdc](https://github.com/supabase/supabase-flutter/commit/75d21fdc70651df26ba461d4b91f678a236c5e54))
 - **FIX**(realtime): read decoded JSON through JsonFields ([#2085](https://github.com/supabase/supabase-flutter/issues/2085)). ([84e18263](https://github.com/supabase/supabase-flutter/commit/84e182632087c852214dd1c03fd645fbf8af3e29))
 - **FEAT**(postgrest): send features=typed-api in X-Client-Info for typed API requests ([#2072](https://github.com/supabase/supabase-flutter/issues/2072)). ([a825ebd8](https://github.com/supabase/supabase-flutter/commit/a825ebd8c401da56a59ed6928c99137cf5241158))

#### `supabase_flutter` - `v3.0.0-dev.15`

 - **FIX**: build per request log messages lazily and lower redundant log records to fine ([#2101](https://github.com/supabase/supabase-flutter/issues/2101)). ([b7ccb177](https://github.com/supabase/supabase-flutter/commit/b7ccb177101b0f5564b32a9493d8bdc7e8a18b4d))
 - **FIX**: keep query strings, header values, payloads and user objects out of diagnostic logs ([#2095](https://github.com/supabase/supabase-flutter/issues/2095)). ([75d21fdc](https://github.com/supabase/supabase-flutter/commit/75d21fdc70651df26ba461d4b91f678a236c5e54))
 - **DOCS**: document SDK compatibility with Supabase services ([#2074](https://github.com/supabase/supabase-flutter/issues/2074)). ([072eee45](https://github.com/supabase/supabase-flutter/commit/072eee4561eea35ad9dc49886497fbec402ed848))

#### `supabase_functions` - `v3.0.0-dev.11`

 - **FIX**: build per request log messages lazily and lower redundant log records to fine ([#2101](https://github.com/supabase/supabase-flutter/issues/2101)). ([b7ccb177](https://github.com/supabase/supabase-flutter/commit/b7ccb177101b0f5564b32a9493d8bdc7e8a18b4d))
 - **FIX**: keep query strings, header values, payloads and user objects out of diagnostic logs ([#2095](https://github.com/supabase/supabase-flutter/issues/2095)). ([75d21fdc](https://github.com/supabase/supabase-flutter/commit/75d21fdc70651df26ba461d4b91f678a236c5e54))
 - **DOCS**: document SDK compatibility with Supabase services ([#2074](https://github.com/supabase/supabase-flutter/issues/2074)). ([072eee45](https://github.com/supabase/supabase-flutter/commit/072eee4561eea35ad9dc49886497fbec402ed848))

#### `supabase_realtime` - `v3.0.0-dev.13`

 - **REFACTOR**: name the description argument of jsonObject and jsonObjectList ([#2097](https://github.com/supabase/supabase-flutter/issues/2097)). ([659cf76b](https://github.com/supabase/supabase-flutter/commit/659cf76b59a0ba7c4f3c91d67a1d181864fa9797))
 - **FIX**(postgrest): read the count of an embedded relation through JsonFields ([#2087](https://github.com/supabase/supabase-flutter/issues/2087)). ([b76fd5e9](https://github.com/supabase/supabase-flutter/commit/b76fd5e99c1c55088336e984235c9c59a8e54610))
 - **FIX**: keep query strings, header values, payloads and user objects out of diagnostic logs ([#2095](https://github.com/supabase/supabase-flutter/issues/2095)). ([75d21fdc](https://github.com/supabase/supabase-flutter/commit/75d21fdc70651df26ba461d4b91f678a236c5e54))
 - **FIX**(realtime): fail the send when a broadcast payload cannot be encoded ([#2093](https://github.com/supabase/supabase-flutter/issues/2093)). ([5d8b699b](https://github.com/supabase/supabase-flutter/commit/5d8b699b3268f490094091739b08d03662d0395d))
 - **FIX**(realtime): resolve the access token through the callback in httpSend ([#2092](https://github.com/supabase/supabase-flutter/issues/2092)). ([1d4ff372](https://github.com/supabase/supabase-flutter/commit/1d4ff372bda16134ad62e00f23cb65f1cc4d614a))
 - **FIX**(realtime): read decoded JSON through JsonFields ([#2085](https://github.com/supabase/supabase-flutter/issues/2085)). ([84e18263](https://github.com/supabase/supabase-flutter/commit/84e182632087c852214dd1c03fd645fbf8af3e29))
 - **FIX**(realtime): stop a join reply from dropping a fresh access token ([#2076](https://github.com/supabase/supabase-flutter/issues/2076)). ([19c6109f](https://github.com/supabase/supabase-flutter/commit/19c6109faac1b05210533c2b2a8b950179e97cb7))
 - **DOCS**: document SDK compatibility with Supabase services ([#2074](https://github.com/supabase/supabase-flutter/issues/2074)). ([072eee45](https://github.com/supabase/supabase-flutter/commit/072eee4561eea35ad9dc49886497fbec402ed848))

#### `supabase_storage` - `v3.0.0-dev.12`

 - **REFACTOR**: name the description argument of jsonObject and jsonObjectList ([#2097](https://github.com/supabase/supabase-flutter/issues/2097)). ([659cf76b](https://github.com/supabase/supabase-flutter/commit/659cf76b59a0ba7c4f3c91d67a1d181864fa9797))
 - **FIX**: build per request log messages lazily and lower redundant log records to fine ([#2101](https://github.com/supabase/supabase-flutter/issues/2101)). ([b7ccb177](https://github.com/supabase/supabase-flutter/commit/b7ccb177101b0f5564b32a9493d8bdc7e8a18b4d))
 - **FIX**(storage): align resumable upload errors, legacy list defaults and compliance entries with the spec ([#2098](https://github.com/supabase/supabase-flutter/issues/2098)). ([39cc36ab](https://github.com/supabase/supabase-flutter/commit/39cc36abcd684e77cb76e83dc029cebaf5398a95))
 - **FIX**: keep query strings, header values, payloads and user objects out of diagnostic logs ([#2095](https://github.com/supabase/supabase-flutter/issues/2095)). ([75d21fdc](https://github.com/supabase/supabase-flutter/commit/75d21fdc70651df26ba461d4b91f678a236c5e54))
 - **FIX**(realtime): read decoded JSON through JsonFields ([#2085](https://github.com/supabase/supabase-flutter/issues/2085)). ([84e18263](https://github.com/supabase/supabase-flutter/commit/84e182632087c852214dd1c03fd645fbf8af3e29))
 - **FIX**(storage): read decoded JSON through JsonFields ([#2083](https://github.com/supabase/supabase-flutter/issues/2083)). ([16884b1a](https://github.com/supabase/supabase-flutter/commit/16884b1addee942aaf4b0bf9cda04bcbd5f948c9))
 - **FEAT**(storage): add byte-capped collect and atomic write-to-file for streamed downloads ([#2103](https://github.com/supabase/supabase-flutter/issues/2103)). ([b7ec9e6a](https://github.com/supabase/supabase-flutter/commit/b7ec9e6ad7479fdbe4d07f6e63c174436a4debb5))
 - **FEAT**(storage): report download progress through an optional onProgress callback ([#2102](https://github.com/supabase/supabase-flutter/issues/2102)). ([c489fd47](https://github.com/supabase/supabase-flutter/commit/c489fd4755f6908b3a90c84effb5a2ddc3cce2e0))
 - **DOCS**: document SDK compatibility with Supabase services ([#2074](https://github.com/supabase/supabase-flutter/issues/2074)). ([072eee45](https://github.com/supabase/supabase-flutter/commit/072eee4561eea35ad9dc49886497fbec402ed848))

#### `supabase_typegen` - `v0.8.1`

 - **REFACTOR**: share the JsonFields helper through supabase_common ([#2082](https://github.com/supabase/supabase-flutter/issues/2082)). ([f45bc196](https://github.com/supabase/supabase-flutter/commit/f45bc19652ba4627e6d951d5a3605e2fa7c41eb6))
 - **FIX**(realtime): read decoded JSON through JsonFields ([#2085](https://github.com/supabase/supabase-flutter/issues/2085)). ([84e18263](https://github.com/supabase/supabase-flutter/commit/84e182632087c852214dd1c03fd645fbf8af3e29))
 - **FIX**: check the shape of auth payloads and onError results instead of catching TypeError ([#2081](https://github.com/supabase/supabase-flutter/issues/2081)). ([48cd29f2](https://github.com/supabase/supabase-flutter/commit/48cd29f2a2c36bc4f12a2b1c3bf6ce7013154881))
 - **FIX**: check input shapes instead of catching TypeError and NoSuchMethodError ([#2080](https://github.com/supabase/supabase-flutter/issues/2080)). ([b4d8fc01](https://github.com/supabase/supabase-flutter/commit/b4d8fc015466c9ba8065cec62963543d6c233108))


## 2026-10-27

### Changes

---

Packages with breaking changes:

 - [`postgrest` - `v3.0.0-dev.14`](#postgrest---v300-dev14)
 - [`supabase` - `v3.0.0-dev.14`](#supabase---v300-dev14)
 - [`supabase_auth` - `v3.0.0-dev.12`](#supabase_auth---v300-dev12)
 - [`supabase_realtime` - `v3.0.0-dev.12`](#supabase_realtime---v300-dev12)
 - [`supabase_typegen` - `v0.8.0`](#supabase_typegen---v080)

Packages with other changes:

 - [`supabase_flutter` - `v3.0.0-dev.14`](#supabase_flutter---v300-dev14)
 - [`supabase_storage` - `v3.0.0-dev.11`](#supabase_storage---v300-dev11)
 - [`supabase_test` - `v0.6.1`](#supabase_test---v061)
 - [`supabase_flutter_web_auth` - `v0.2.1`](#supabase_flutter_web_auth---v021)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_test` - `v0.6.1`
 - `supabase_flutter_web_auth` - `v0.2.1`

---

#### `postgrest` - `v3.0.0-dev.14`

 - **FEAT**(postgrest): filter inside an embed, add requiring and relation isNull on the typed surface ([#2061](https://github.com/supabase/supabase-flutter/issues/2061)). ([a9537321](https://github.com/supabase/supabase-flutter/commit/a9537321592a8be6d58b4205e4bc037428776c80))
 - **BREAKING** **FEAT**(postgrest): a dedicated type for json and jsonb columns ([#2063](https://github.com/supabase/supabase-flutter/issues/2063)). ([fe3cbec3](https://github.com/supabase/supabase-flutter/commit/fe3cbec34cad3909040d4d471cbf79d13baf9fc1))

#### `supabase` - `v3.0.0-dev.14`

 - **FEAT**(postgrest): filter inside an embed, add requiring and relation isNull on the typed surface ([#2061](https://github.com/supabase/supabase-flutter/issues/2061)). ([a9537321](https://github.com/supabase/supabase-flutter/commit/a9537321592a8be6d58b4205e4bc037428776c80))
 - **BREAKING** **REFACTOR**(realtime): typed channel results, presence config names and an inspectable channel ([#2066](https://github.com/supabase/supabase-flutter/issues/2066)). ([6816686e](https://github.com/supabase/supabase-flutter/commit/6816686e051fe2b93e308a343ac2587198ea40b4))

#### `supabase_auth` - `v3.0.0-dev.12`

 - **BREAKING** **REFACTOR**(auth): remove setInitialSession and align the remaining auth return types ([#2067](https://github.com/supabase/supabase-flutter/issues/2067)). ([bab0646a](https://github.com/supabase/supabase-flutter/commit/bab0646a8fbdbf876ca7cc5f2c659914964af6e9))

#### `supabase_realtime` - `v3.0.0-dev.12`

 - **PERF**(realtime): build the per-message log records only when finest logging is enabled ([#2062](https://github.com/supabase/supabase-flutter/issues/2062)). ([7d8c3665](https://github.com/supabase/supabase-flutter/commit/7d8c366554477ab88f911a6e3ab481b6df59ad86))
 - **BREAKING** **REFACTOR**(realtime): typed channel results, presence config names and an inspectable channel ([#2066](https://github.com/supabase/supabase-flutter/issues/2066)). ([6816686e](https://github.com/supabase/supabase-flutter/commit/6816686e051fe2b93e308a343ac2587198ea40b4))

#### `supabase_typegen` - `v0.8.0`

 - **BREAKING** **FEAT**(postgrest): a dedicated type for json and jsonb columns ([#2063](https://github.com/supabase/supabase-flutter/issues/2063)). ([fe3cbec3](https://github.com/supabase/supabase-flutter/commit/fe3cbec34cad3909040d4d471cbf79d13baf9fc1))

#### `supabase_flutter` - `v3.0.0-dev.14`

 - **FEAT**(postgrest): filter inside an embed, add requiring and relation isNull on the typed surface ([#2061](https://github.com/supabase/supabase-flutter/issues/2061)). ([a9537321](https://github.com/supabase/supabase-flutter/commit/a9537321592a8be6d58b4205e4bc037428776c80))

#### `supabase_storage` - `v3.0.0-dev.11`

 - **FIX**(storage): no retry after a fully sent upload times out, encode bucket ids, send client headers with signed uploads ([#2065](https://github.com/supabase/supabase-flutter/issues/2065)). ([54e705ec](https://github.com/supabase/supabase-flutter/commit/54e705ecbc7a4641223091fd4feae739af3a7e5e))


## 2026-10-26

### Changes

---

Packages with breaking changes:

 - [`iceberg` - `v0.3.0`](#iceberg---v030)
 - [`postgrest` - `v3.0.0-dev.13`](#postgrest---v300-dev13)
 - [`supabase` - `v3.0.0-dev.13`](#supabase---v300-dev13)
 - [`supabase_auth` - `v3.0.0-dev.11`](#supabase_auth---v300-dev11)
 - [`supabase_common` - `v3.0.0-dev.9`](#supabase_common---v300-dev9)
 - [`supabase_flutter` - `v3.0.0-dev.13`](#supabase_flutter---v300-dev13)
 - [`supabase_flutter_web_auth` - `v0.2.0`](#supabase_flutter_web_auth---v020)
 - [`supabase_functions` - `v3.0.0-dev.10`](#supabase_functions---v300-dev10)
 - [`supabase_realtime` - `v3.0.0-dev.11`](#supabase_realtime---v300-dev11)
 - [`supabase_storage` - `v3.0.0-dev.10`](#supabase_storage---v300-dev10)
 - [`supabase_test` - `v0.6.0`](#supabase_test---v060)
 - [`supabase_typegen` - `v0.7.0`](#supabase_typegen---v070)
 - [`yet_another_json_isolate` - `v3.0.0-dev.3`](#yet_another_json_isolate---v300-dev3)

Packages with other changes:

 - There are no other changes in this release.

---

#### `iceberg` - `v0.3.0`

 - **FIX**(supabase_common): cancel the retry backoff on abort and honour long Retry-After and jitter at the cap ([#2043](https://github.com/supabase/supabase-flutter/issues/2043)). ([63dfd112](https://github.com/supabase/supabase-flutter/commit/63dfd1127fcef3c923913e5ed30542b595348f84))
 - **DOCS**: update every README to the v3 API ([#2008](https://github.com/supabase/supabase-flutter/issues/2008)). ([9357d479](https://github.com/supabase/supabase-flutter/commit/9357d479e5a12a1b72176e2846d714831da6b0f7))
 - **BREAKING** **FIX**(typegen): suffix names that clash with SDK and Flutter types, and decode unknown enum labels and infinite timestamps ([#2044](https://github.com/supabase/supabase-flutter/issues/2044)). ([96e7e88f](https://github.com/supabase/supabase-flutter/commit/96e7e88fcc4b87bbcf75c8579d78933adbe34010))
 - **BREAKING** **FIX**(iceberg): parse Supabase error bodies, add timeout and abort, and stop swallowing config errors ([#2038](https://github.com/supabase/supabase-flutter/issues/2038)). ([6ea556d3](https://github.com/supabase/supabase-flutter/commit/6ea556d3fd980021d5fd16414de7de19f76299c9))

#### `postgrest` - `v3.0.0-dev.13`

 - **PERF**(postgrest): stop wrapping every inserted and upserted row in a cast view ([#2058](https://github.com/supabase/supabase-flutter/issues/2058)). ([a05c51bf](https://github.com/supabase/supabase-flutter/commit/a05c51bf5298150c1787f69c8c35c64acbe15371))
 - **FIX**(supabase_common): cancel the retry backoff on abort and honour long Retry-After and jitter at the cap ([#2043](https://github.com/supabase/supabase-flutter/issues/2043)). ([63dfd112](https://github.com/supabase/supabase-flutter/commit/63dfd1127fcef3c923913e5ed30542b595348f84))
 - **FIX**(postgrest): buffer the untyped asStream result and correct dartdocs that disagree with behavior ([#2042](https://github.com/supabase/supabase-flutter/issues/2042)). ([ed797335](https://github.com/supabase/supabase-flutter/commit/ed797335edae3026cd00b2ad1642b6b92d78a7b0))
 - **FIX**(postgrest): warn on a bare await of typed update() and delete() ([#2007](https://github.com/supabase/supabase-flutter/issues/2007)). ([ae452e4a](https://github.com/supabase/supabase-flutter/commit/ae452e4a99343e65d7bd764bd7c2f95da6000a58))
 - **FEAT**(supabase): run the typed function calls through the client interceptors ([#2056](https://github.com/supabase/supabase-flutter/issues/2056)). ([60f8267c](https://github.com/supabase/supabase-flutter/commit/60f8267c925a802d0d0e8c2a4afab1cafd83fd18))
 - **DOCS**: fix README, MIGRATION.md and skill content that disagrees with the v3 code ([#2039](https://github.com/supabase/supabase-flutter/issues/2039)). ([26073d57](https://github.com/supabase/supabase-flutter/commit/26073d57936bfc812cd96e7950c2127f2f6c9bbb))
 - **DOCS**: update every README to the v3 API ([#2008](https://github.com/supabase/supabase-flutter/issues/2008)). ([9357d479](https://github.com/supabase/supabase-flutter/commit/9357d479e5a12a1b72176e2846d714831da6b0f7))
 - **BREAKING** **REFACTOR**(postgrest): hide internals and align the untyped builder with the typed one ([#2029](https://github.com/supabase/supabase-flutter/issues/2029)). ([875ea125](https://github.com/supabase/supabase-flutter/commit/875ea125e65dccc0e938c37ba9c02ad71b59befc))
 - **BREAKING** **REFACTOR**(yet_another_json_isolate): drop initialize(), align web and IO behavior, and keep small toJson objects off the isolate ([#2041](https://github.com/supabase/supabase-flutter/issues/2041)). ([69474c10](https://github.com/supabase/supabase-flutter/commit/69474c10251f3cbda642396d025d88c4e685040f))
 - **BREAKING** **PERF**(yet_another_json_isolate,postgrest,functions): encode request bodies to UTF-8 bytes on the calling isolate in slices ([#2057](https://github.com/supabase/supabase-flutter/issues/2057)). ([776b9f52](https://github.com/supabase/supabase-flutter/commit/776b9f527ac400a7f08bd499d76dcf2bafa7c043))
 - **BREAKING** **FIX**(postgrest): stop transforms from silently changing or dropping part of a request ([#2026](https://github.com/supabase/supabase-flutter/issues/2026)). ([f9924ac8](https://github.com/supabase/supabase-flutter/commit/f9924ac8c7167a7aab8e39885f3dd91f342b9b43))
 - **BREAKING** **FIX**(typegen): suffix names that clash with SDK and Flutter types, and decode unknown enum labels and infinite timestamps ([#2044](https://github.com/supabase/supabase-flutter/issues/2044)). ([96e7e88f](https://github.com/supabase/supabase-flutter/commit/96e7e88fcc4b87bbcf75c8579d78933adbe34010))
 - **BREAKING** **FIX**(postgrest): send DateTime filter operands with their offset from UTC ([#2024](https://github.com/supabase/supabase-flutter/issues/2024)). ([5248812b](https://github.com/supabase/supabase-flutter/commit/5248812bae286d9bdf16ccf9b57215db900ba2d8))
 - **BREAKING** **FIX**(postgrest): apply column defaults to keys missing from some rows in insertAll and upsertAll ([#2032](https://github.com/supabase/supabase-flutter/issues/2032)). ([5a47e227](https://github.com/supabase/supabase-flutter/commit/5a47e227147a723c4f18e7a09071b8078f224d4f))
 - **BREAKING** **FEAT**(supabase): run the typed table requests through client interceptors ([#1940](https://github.com/supabase/supabase-flutter/issues/1940)). ([4efd670b](https://github.com/supabase/supabase-flutter/commit/4efd670bfe3e6a521246a5372877b9aaae31222d))
 - **BREAKING** **FEAT**(supabase): reject unsupported typed stream orderings at compile time ([#2014](https://github.com/supabase/supabase-flutter/issues/2014)). ([6083d666](https://github.com/supabase/supabase-flutter/commit/6083d666e515751f46f3c8547871bd11dcab0c17))
 - **BREAKING** **FEAT**(supabase): typed stream order() takes a PostgrestOrdering like the typed query ([#2010](https://github.com/supabase/supabase-flutter/issues/2010)). ([4a32d1f5](https://github.com/supabase/supabase-flutter/commit/4a32d1f5198de07d195356e27d22c2705705049e))

#### `supabase` - `v3.0.0-dev.13`

 - **REFACTOR**(supabase): remove pause from the client interceptors ([#2059](https://github.com/supabase/supabase-flutter/issues/2059)). ([4152d15d](https://github.com/supabase/supabase-flutter/commit/4152d15d8af80cc44fee624c83f3fef23640e893))
 - **FIX**(supabase_common): cancel the retry backoff on abort and honour long Retry-After and jitter at the cap ([#2043](https://github.com/supabase/supabase-flutter/issues/2043)). ([63dfd112](https://github.com/supabase/supabase-flutter/commit/63dfd1127fcef3c923913e5ed30542b595348f84))
 - **FIX**(postgrest): buffer the untyped asStream result and correct dartdocs that disagree with behavior ([#2042](https://github.com/supabase/supabase-flutter/issues/2042)). ([ed797335](https://github.com/supabase/supabase-flutter/commit/ed797335edae3026cd00b2ad1642b6b92d78a7b0))
 - **FIX**(realtime): keep the realtime access token in sync with third-party auth and every session change ([#2016](https://github.com/supabase/supabase-flutter/issues/2016)). ([e934c86d](https://github.com/supabase/supabase-flutter/commit/e934c86d64b42138edf6f412bf7a8cf23791e14d))
 - **FIX**(supabase_flutter): dispose Supabase inside testWidgets without hanging ([#2012](https://github.com/supabase/supabase-flutter/issues/2012)). ([05184afb](https://github.com/supabase/supabase-flutter/commit/05184afb7bf51efd25dfc3c61702192d6793e620))
 - **FEAT**(supabase): run the typed function calls through the client interceptors ([#2056](https://github.com/supabase/supabase-flutter/issues/2056)). ([60f8267c](https://github.com/supabase/supabase-flutter/commit/60f8267c925a802d0d0e8c2a4afab1cafd83fd18))
 - **FEAT**: ship agent skills with supabase_flutter, supabase, supabase_typegen and supabase_test ([#2011](https://github.com/supabase/supabase-flutter/issues/2011)). ([3f415f4e](https://github.com/supabase/supabase-flutter/commit/3f415f4e88a7d7c328583fb310480bd64d4bea9a))
 - **DOCS**: fix stale v3 docs and compile-check the root README, MIGRATION.md and example READMEs ([#2052](https://github.com/supabase/supabase-flutter/issues/2052)). ([6d9c9554](https://github.com/supabase/supabase-flutter/commit/6d9c95543682d93e9ec187e06463eeedfdf25021))
 - **DOCS**: fix README, MIGRATION.md and skill content that disagrees with the v3 code ([#2039](https://github.com/supabase/supabase-flutter/issues/2039)). ([26073d57](https://github.com/supabase/supabase-flutter/commit/26073d57936bfc812cd96e7950c2127f2f6c9bbb))
 - **DOCS**: update every README to the v3 API ([#2008](https://github.com/supabase/supabase-flutter/issues/2008)). ([9357d479](https://github.com/supabase/supabase-flutter/commit/9357d479e5a12a1b72176e2846d714831da6b0f7))
 - **BREAKING** **REFACTOR**(supabase): client setup and options consistency before 3.0.0 ([#2021](https://github.com/supabase/supabase-flutter/issues/2021)). ([1fc6cf16](https://github.com/supabase/supabase-flutter/commit/1fc6cf16e2aeec5d3ecd8ed4160b059d24013949))
 - **BREAKING** **REFACTOR**(supabase_test): take HttpMethod for method matching and align names with supabase_flutter's testing helpers ([#2025](https://github.com/supabase/supabase-flutter/issues/2025)). ([941320dd](https://github.com/supabase/supabase-flutter/commit/941320dd1180e82feec5bd9ff0021c3774d88f57))
 - **BREAKING** **REFACTOR**(yet_another_json_isolate): drop initialize(), align web and IO behavior, and keep small toJson objects off the isolate ([#2041](https://github.com/supabase/supabase-flutter/issues/2041)). ([69474c10](https://github.com/supabase/supabase-flutter/commit/69474c10251f3cbda642396d025d88c4e685040f))
 - **BREAKING** **FIX**(realtime): reject invalid broadcast payloads in release builds and document that v2 and v3 broadcasts are incompatible ([#2051](https://github.com/supabase/supabase-flutter/issues/2051)). ([9edc8083](https://github.com/supabase/supabase-flutter/commit/9edc8083c2ac4dd30f16a3719c80480f6cc110a4))
 - **BREAKING** **FIX**(supabase): make stream() survive reconnects without losing or corrupting rows ([#2028](https://github.com/supabase/supabase-flutter/issues/2028)). ([bf951b88](https://github.com/supabase/supabase-flutter/commit/bf951b88925b08062bac14666a50553713440f6a))
 - **BREAKING** **FIX**(realtime): rejoin after disconnect and keep one channel per name ([#2030](https://github.com/supabase/supabase-flutter/issues/2030)). ([9a5e18ff](https://github.com/supabase/supabase-flutter/commit/9a5e18ff7596260c3953bf442881d5f48c40fe8e))
 - **BREAKING** **FIX**(realtime): send broadcast data under payload without mutating the caller's map ([#2036](https://github.com/supabase/supabase-flutter/issues/2036)). ([31695439](https://github.com/supabase/supabase-flutter/commit/31695439c3a7e4aae82f1641de0cb5579fff98e0))
 - **BREAKING** **FIX**(postgrest): apply column defaults to keys missing from some rows in insertAll and upsertAll ([#2032](https://github.com/supabase/supabase-flutter/issues/2032)). ([5a47e227](https://github.com/supabase/supabase-flutter/commit/5a47e227147a723c4f18e7a09071b8078f224d4f))
 - **BREAKING** **FIX**(supabase): keep the session token off static headers and parse service urls ([#2022](https://github.com/supabase/supabase-flutter/issues/2022)). ([919a940f](https://github.com/supabase/supabase-flutter/commit/919a940f68c026151ede499991963a5acae806e5))
 - **BREAKING** **FEAT**(supabase): run the typed table requests through client interceptors ([#1940](https://github.com/supabase/supabase-flutter/issues/1940)). ([4efd670b](https://github.com/supabase/supabase-flutter/commit/4efd670bfe3e6a521246a5372877b9aaae31222d))
 - **BREAKING** **FEAT**(functions): response headers, a region type, consistent naming and errors that stay in FunctionsException ([#2031](https://github.com/supabase/supabase-flutter/issues/2031)). ([48bb86ad](https://github.com/supabase/supabase-flutter/commit/48bb86ad63853df00efaadd9796d113b5f785148))
 - **BREAKING** **FEAT**(supabase): reject unsupported typed stream orderings at compile time ([#2014](https://github.com/supabase/supabase-flutter/issues/2014)). ([6083d666](https://github.com/supabase/supabase-flutter/commit/6083d666e515751f46f3c8547871bd11dcab0c17))
 - **BREAKING** **FEAT**(supabase): typed stream order() takes a PostgrestOrdering like the typed query ([#2010](https://github.com/supabase/supabase-flutter/issues/2010)). ([4a32d1f5](https://github.com/supabase/supabase-flutter/commit/4a32d1f5198de07d195356e27d22c2705705049e))

#### `supabase_auth` - `v3.0.0-dev.11`

 - **FIX**(supabase_common): cancel the retry backoff on abort and honour long Retry-After and jitter at the cap ([#2043](https://github.com/supabase/supabase-flutter/issues/2043)). ([63dfd112](https://github.com/supabase/supabase-flutter/commit/63dfd1127fcef3c923913e5ed30542b595348f84))
 - **FIX**(auth): keep the session when a refresh is rate limited or answered by a proxy ([#2033](https://github.com/supabase/supabase-flutter/issues/2033)). ([8f8c5046](https://github.com/supabase/supabase-flutter/commit/8f8c5046156b0ad116b4c8df95d5b123b27482fc))
 - **DOCS**: fix README, MIGRATION.md and skill content that disagrees with the v3 code ([#2039](https://github.com/supabase/supabase-flutter/issues/2039)). ([26073d57](https://github.com/supabase/supabase-flutter/commit/26073d57936bfc812cd96e7950c2127f2f6c9bbb))
 - **BREAKING** **REFACTOR**(supabase_test): take HttpMethod for method matching and align names with supabase_flutter's testing helpers ([#2025](https://github.com/supabase/supabase-flutter/issues/2025)). ([941320dd](https://github.com/supabase/supabase-flutter/commit/941320dd1180e82feec5bd9ff0021c3774d88f57))
 - **BREAKING** **FIX**(auth): signOut must not report success when the server revoke was skipped or lost ([#2053](https://github.com/supabase/supabase-flutter/issues/2053)). ([62b923e6](https://github.com/supabase/supabase-flutter/commit/62b923e65b18f53511afecc90bfe323efd6a6f15))
 - **BREAKING** **FIX**(supabase_test): fast failures, clock-aware sessions, a real signedIn event and stubs that match what the SDK sends ([#2035](https://github.com/supabase/supabase-flutter/issues/2035)). ([9e74106e](https://github.com/supabase/supabase-flutter/commit/9e74106e95f8e35744a9a453af3ebb032bb95f78))
 - **BREAKING** **FIX**(auth): refresh user-scoped tokens, keep restored sessions and announce user switches as signedIn ([#2037](https://github.com/supabase/supabase-flutter/issues/2037)). ([3ff29e0d](https://github.com/supabase/supabase-flutter/commit/3ff29e0dbe3cb8caf763cd309c17d4393696943a))
 - **BREAKING** **FIX**(auth): harden PKCE verifiers, redirectType, signOut and dispose edge cases ([#2027](https://github.com/supabase/supabase-flutter/issues/2027)). ([c4dadffb](https://github.com/supabase/supabase-flutter/commit/c4dadffb64799eba4dc945fe51929ec92f8fece2))

#### `supabase_common` - `v3.0.0-dev.9`

 - **FIX**(supabase_common): cancel the retry backoff on abort and honour long Retry-After and jitter at the cap ([#2043](https://github.com/supabase/supabase-flutter/issues/2043)). ([63dfd112](https://github.com/supabase/supabase-flutter/commit/63dfd1127fcef3c923913e5ed30542b595348f84))
 - **DOCS**: fix README, MIGRATION.md and skill content that disagrees with the v3 code ([#2039](https://github.com/supabase/supabase-flutter/issues/2039)). ([26073d57](https://github.com/supabase/supabase-flutter/commit/26073d57936bfc812cd96e7950c2127f2f6c9bbb))
 - **BREAKING** **FIX**(typegen): suffix names that clash with SDK and Flutter types, and decode unknown enum labels and infinite timestamps ([#2044](https://github.com/supabase/supabase-flutter/issues/2044)). ([96e7e88f](https://github.com/supabase/supabase-flutter/commit/96e7e88fcc4b87bbcf75c8579d78933adbe34010))
 - **BREAKING** **FIX**(postgrest): send DateTime filter operands with their offset from UTC ([#2024](https://github.com/supabase/supabase-flutter/issues/2024)). ([5248812b](https://github.com/supabase/supabase-flutter/commit/5248812bae286d9bdf16ccf9b57215db900ba2d8))
 - **BREAKING** **FIX**(supabase): keep the session token off static headers and parse service urls ([#2022](https://github.com/supabase/supabase-flutter/issues/2022)). ([919a940f](https://github.com/supabase/supabase-flutter/commit/919a940f68c026151ede499991963a5acae806e5))

#### `supabase_flutter` - `v3.0.0-dev.13`

 - **REFACTOR**(supabase): remove pause from the client interceptors ([#2059](https://github.com/supabase/supabase-flutter/issues/2059)). ([4152d15d](https://github.com/supabase/supabase-flutter/commit/4152d15d8af80cc44fee624c83f3fef23640e893))
 - **FIX**(examples): make the setup SQL safe, keep realtime room messages and create auth streams once ([#2040](https://github.com/supabase/supabase-flutter/issues/2040)). ([7bd1d4ce](https://github.com/supabase/supabase-flutter/commit/7bd1d4ce2c93f1f8ad3003e357d96c5983c28e09))
 - **FIX**(postgrest): buffer the untyped asStream result and correct dartdocs that disagree with behavior ([#2042](https://github.com/supabase/supabase-flutter/issues/2042)). ([ed797335](https://github.com/supabase/supabase-flutter/commit/ed797335edae3026cd00b2ad1642b6b92d78a7b0))
 - **FIX**(supabase_flutter): dispose Supabase inside testWidgets without hanging ([#2012](https://github.com/supabase/supabase-flutter/issues/2012)). ([05184afb](https://github.com/supabase/supabase-flutter/commit/05184afb7bf51efd25dfc3c61702192d6793e620))
 - **FEAT**: ship agent skills with supabase_flutter, supabase, supabase_typegen and supabase_test ([#2011](https://github.com/supabase/supabase-flutter/issues/2011)). ([3f415f4e](https://github.com/supabase/supabase-flutter/commit/3f415f4e88a7d7c328583fb310480bd64d4bea9a))
 - **DOCS**: fix README, MIGRATION.md and skill content that disagrees with the v3 code ([#2039](https://github.com/supabase/supabase-flutter/issues/2039)). ([26073d57](https://github.com/supabase/supabase-flutter/commit/26073d57936bfc812cd96e7950c2127f2f6c9bbb))
 - **DOCS**: update every README to the v3 API ([#2008](https://github.com/supabase/supabase-flutter/issues/2008)). ([9357d479](https://github.com/supabase/supabase-flutter/commit/9357d479e5a12a1b72176e2846d714831da6b0f7))
 - **BREAKING** **REFACTOR**(supabase): client setup and options consistency before 3.0.0 ([#2021](https://github.com/supabase/supabase-flutter/issues/2021)). ([1fc6cf16](https://github.com/supabase/supabase-flutter/commit/1fc6cf16e2aeec5d3ecd8ed4160b059d24013949))
 - **BREAKING** **REFACTOR**(supabase_test): take HttpMethod for method matching and align names with supabase_flutter's testing helpers ([#2025](https://github.com/supabase/supabase-flutter/issues/2025)). ([941320dd](https://github.com/supabase/supabase-flutter/commit/941320dd1180e82feec5bd9ff0021c3774d88f57))
 - **BREAKING** **PERF**(yet_another_json_isolate,postgrest,functions): encode request bodies to UTF-8 bytes on the calling isolate in slices ([#2057](https://github.com/supabase/supabase-flutter/issues/2057)). ([776b9f52](https://github.com/supabase/supabase-flutter/commit/776b9f527ac400a7f08bd499d76dcf2bafa7c043))
 - **BREAKING** **FIX**(auth): signOut must not report success when the server revoke was skipped or lost ([#2053](https://github.com/supabase/supabase-flutter/issues/2053)). ([62b923e6](https://github.com/supabase/supabase-flutter/commit/62b923e65b18f53511afecc90bfe323efd6a6f15))
 - **BREAKING** **FIX**(realtime): reject invalid broadcast payloads in release builds and document that v2 and v3 broadcasts are incompatible ([#2051](https://github.com/supabase/supabase-flutter/issues/2051)). ([9edc8083](https://github.com/supabase/supabase-flutter/commit/9edc8083c2ac4dd30f16a3719c80480f6cc110a4))
 - **BREAKING** **FIX**(supabase): make stream() survive reconnects without losing or corrupting rows ([#2028](https://github.com/supabase/supabase-flutter/issues/2028)). ([bf951b88](https://github.com/supabase/supabase-flutter/commit/bf951b88925b08062bac14666a50553713440f6a))
 - **BREAKING** **FIX**(supabase_test): fast failures, clock-aware sessions, a real signedIn event and stubs that match what the SDK sends ([#2035](https://github.com/supabase/supabase-flutter/issues/2035)). ([9e74106e](https://github.com/supabase/supabase-flutter/commit/9e74106e95f8e35744a9a453af3ebb032bb95f78))
 - **BREAKING** **FIX**(supabase_flutter): keep cold-start auth links and make initialize safe against concurrent calls and dispose ([#2034](https://github.com/supabase/supabase-flutter/issues/2034)). ([7d376e8e](https://github.com/supabase/supabase-flutter/commit/7d376e8eccea611c021428beb52408ed93e0cfd2))
 - **BREAKING** **FIX**(realtime): rejoin after disconnect and keep one channel per name ([#2030](https://github.com/supabase/supabase-flutter/issues/2030)). ([9a5e18ff](https://github.com/supabase/supabase-flutter/commit/9a5e18ff7596260c3953bf442881d5f48c40fe8e))
 - **BREAKING** **FIX**(auth): refresh user-scoped tokens, keep restored sessions and announce user switches as signedIn ([#2037](https://github.com/supabase/supabase-flutter/issues/2037)). ([3ff29e0d](https://github.com/supabase/supabase-flutter/commit/3ff29e0dbe3cb8caf763cd309c17d4393696943a))
 - **BREAKING** **FIX**(realtime): send broadcast data under payload without mutating the caller's map ([#2036](https://github.com/supabase/supabase-flutter/issues/2036)). ([31695439](https://github.com/supabase/supabase-flutter/commit/31695439c3a7e4aae82f1641de0cb5579fff98e0))
 - **BREAKING** **FIX**(postgrest): apply column defaults to keys missing from some rows in insertAll and upsertAll ([#2032](https://github.com/supabase/supabase-flutter/issues/2032)). ([5a47e227](https://github.com/supabase/supabase-flutter/commit/5a47e227147a723c4f18e7a09071b8078f224d4f))
 - **BREAKING** **FEAT**(supabase): run the typed table requests through client interceptors ([#1940](https://github.com/supabase/supabase-flutter/issues/1940)). ([4efd670b](https://github.com/supabase/supabase-flutter/commit/4efd670bfe3e6a521246a5372877b9aaae31222d))
 - **BREAKING** **FEAT**(functions): response headers, a region type, consistent naming and errors that stay in FunctionsException ([#2031](https://github.com/supabase/supabase-flutter/issues/2031)). ([48bb86ad](https://github.com/supabase/supabase-flutter/commit/48bb86ad63853df00efaadd9796d113b5f785148))

#### `supabase_flutter_web_auth` - `v0.2.0`

 - **DOCS**: fix README, MIGRATION.md and skill content that disagrees with the v3 code ([#2039](https://github.com/supabase/supabase-flutter/issues/2039)). ([26073d57](https://github.com/supabase/supabase-flutter/commit/26073d57936bfc812cd96e7950c2127f2f6c9bbb))
 - **DOCS**: update every README to the v3 API ([#2008](https://github.com/supabase/supabase-flutter/issues/2008)). ([9357d479](https://github.com/supabase/supabase-flutter/commit/9357d479e5a12a1b72176e2846d714831da6b0f7))
 - **BREAKING** **FIX**(supabase_flutter_web_auth): report a cancelled sign-in without throwing ([#2018](https://github.com/supabase/supabase-flutter/issues/2018)). ([849aadca](https://github.com/supabase/supabase-flutter/commit/849aadca7f56e9a9dcda4b2998cb1d56e3228c8b))

#### `supabase_functions` - `v3.0.0-dev.10`

 - **FIX**(supabase_common): cancel the retry backoff on abort and honour long Retry-After and jitter at the cap ([#2043](https://github.com/supabase/supabase-flutter/issues/2043)). ([63dfd112](https://github.com/supabase/supabase-flutter/commit/63dfd1127fcef3c923913e5ed30542b595348f84))
 - **DOCS**: fix README, MIGRATION.md and skill content that disagrees with the v3 code ([#2039](https://github.com/supabase/supabase-flutter/issues/2039)). ([26073d57](https://github.com/supabase/supabase-flutter/commit/26073d57936bfc812cd96e7950c2127f2f6c9bbb))
 - **BREAKING** **REFACTOR**(yet_another_json_isolate): drop initialize(), align web and IO behavior, and keep small toJson objects off the isolate ([#2041](https://github.com/supabase/supabase-flutter/issues/2041)). ([69474c10](https://github.com/supabase/supabase-flutter/commit/69474c10251f3cbda642396d025d88c4e685040f))
 - **BREAKING** **PERF**(yet_another_json_isolate,postgrest,functions): encode request bodies to UTF-8 bytes on the calling isolate in slices ([#2057](https://github.com/supabase/supabase-flutter/issues/2057)). ([776b9f52](https://github.com/supabase/supabase-flutter/commit/776b9f527ac400a7f08bd499d76dcf2bafa7c043))
 - **BREAKING** **FEAT**(functions): response headers, a region type, consistent naming and errors that stay in FunctionsException ([#2031](https://github.com/supabase/supabase-flutter/issues/2031)). ([48bb86ad](https://github.com/supabase/supabase-flutter/commit/48bb86ad63853df00efaadd9796d113b5f785148))

#### `supabase_realtime` - `v3.0.0-dev.11`

 - **FIX**(supabase_common): cancel the retry backoff on abort and honour long Retry-After and jitter at the cap ([#2043](https://github.com/supabase/supabase-flutter/issues/2043)). ([63dfd112](https://github.com/supabase/supabase-flutter/commit/63dfd1127fcef3c923913e5ed30542b595348f84))
 - **FIX**(realtime): keep the realtime access token in sync with third-party auth and every session change ([#2016](https://github.com/supabase/supabase-flutter/issues/2016)). ([e934c86d](https://github.com/supabase/supabase-flutter/commit/e934c86d64b42138edf6f412bf7a8cf23791e14d))
 - **DOCS**: fix README, MIGRATION.md and skill content that disagrees with the v3 code ([#2039](https://github.com/supabase/supabase-flutter/issues/2039)). ([26073d57](https://github.com/supabase/supabase-flutter/commit/26073d57936bfc812cd96e7950c2127f2f6c9bbb))
 - **BREAKING** **FIX**(realtime): reject invalid broadcast payloads in release builds and document that v2 and v3 broadcasts are incompatible ([#2051](https://github.com/supabase/supabase-flutter/issues/2051)). ([9edc8083](https://github.com/supabase/supabase-flutter/commit/9edc8083c2ac4dd30f16a3719c80480f6cc110a4))
 - **BREAKING** **FIX**(realtime): rejoin after disconnect and keep one channel per name ([#2030](https://github.com/supabase/supabase-flutter/issues/2030)). ([9a5e18ff](https://github.com/supabase/supabase-flutter/commit/9a5e18ff7596260c3953bf442881d5f48c40fe8e))
 - **BREAKING** **FIX**(realtime): send broadcast data under payload without mutating the caller's map ([#2036](https://github.com/supabase/supabase-flutter/issues/2036)). ([31695439](https://github.com/supabase/supabase-flutter/commit/31695439c3a7e4aae82f1641de0cb5579fff98e0))
 - **BREAKING** **FIX**(postgrest): send DateTime filter operands with their offset from UTC ([#2024](https://github.com/supabase/supabase-flutter/issues/2024)). ([5248812b](https://github.com/supabase/supabase-flutter/commit/5248812bae286d9bdf16ccf9b57215db900ba2d8))

#### `supabase_storage` - `v3.0.0-dev.10`

 - **FIX**(supabase_common): cancel the retry backoff on abort and honour long Retry-After and jitter at the cap ([#2043](https://github.com/supabase/supabase-flutter/issues/2043)). ([63dfd112](https://github.com/supabase/supabase-flutter/commit/63dfd1127fcef3c923913e5ed30542b595348f84))
 - **FIX**(postgrest): buffer the untyped asStream result and correct dartdocs that disagree with behavior ([#2042](https://github.com/supabase/supabase-flutter/issues/2042)). ([ed797335](https://github.com/supabase/supabase-flutter/commit/ed797335edae3026cd00b2ad1642b6b92d78a7b0))
 - **BREAKING** **REFACTOR**(storage): consistent bucket option types, return shapes and hidden wire helpers ([#2019](https://github.com/supabase/supabase-flutter/issues/2019)). ([362f8f85](https://github.com/supabase/supabase-flutter/commit/362f8f85dc2e4b6607afa76d6e1617ee3c3e3985))
 - **BREAKING** **REFACTOR**(supabase_test): take HttpMethod for method matching and align names with supabase_flutter's testing helpers ([#2025](https://github.com/supabase/supabase-flutter/issues/2025)). ([941320dd](https://github.com/supabase/supabase-flutter/commit/941320dd1180e82feec5bd9ff0021c3774d88f57))
 - **BREAKING** **FIX**(iceberg): parse Supabase error bodies, add timeout and abort, and stop swallowing config errors ([#2038](https://github.com/supabase/supabase-flutter/issues/2038)). ([6ea556d3](https://github.com/supabase/supabase-flutter/commit/6ea556d3fd980021d5fd16414de7de19f76299c9))

#### `supabase_test` - `v0.6.0`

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

#### `supabase_typegen` - `v0.7.0`

 - **FIX**(typegen): disambiguate embeds of opposite-direction keys and junction tables, alias embeds named like columns ([#2020](https://github.com/supabase/supabase-flutter/issues/2020)). ([587a2535](https://github.com/supabase/supabase-flutter/commit/587a2535f3da4875f3e0961d2e44e7abf38a3f67))
 - **FIX**(typegen): respect formatter settings on stdout and fail loudly on bad input ([#2023](https://github.com/supabase/supabase-flutter/issues/2023)). ([428d3052](https://github.com/supabase/supabase-flutter/commit/428d3052ebe8e2ca38bd90fa1d50f485873c1afd))
 - **FEAT**: ship agent skills with supabase_flutter, supabase, supabase_typegen and supabase_test ([#2011](https://github.com/supabase/supabase-flutter/issues/2011)). ([3f415f4e](https://github.com/supabase/supabase-flutter/commit/3f415f4e88a7d7c328583fb310480bd64d4bea9a))
 - **DOCS**: update every README to the v3 API ([#2008](https://github.com/supabase/supabase-flutter/issues/2008)). ([9357d479](https://github.com/supabase/supabase-flutter/commit/9357d479e5a12a1b72176e2846d714831da6b0f7))
 - **BREAKING** **FIX**(typegen): stop renaming generated types that clash with supabase_flutter and Flutter names ([#2047](https://github.com/supabase/supabase-flutter/issues/2047)). ([3d6a2b87](https://github.com/supabase/supabase-flutter/commit/3d6a2b874bc509f55887f44f4be093981e60c371))
 - **BREAKING** **FIX**(typegen): suffix names that clash with SDK and Flutter types, and decode unknown enum labels and infinite timestamps ([#2044](https://github.com/supabase/supabase-flutter/issues/2044)). ([96e7e88f](https://github.com/supabase/supabase-flutter/commit/96e7e88fcc4b87bbcf75c8579d78933adbe34010))
 - **BREAKING** **FIX**(postgrest): send DateTime filter operands with their offset from UTC ([#2024](https://github.com/supabase/supabase-flutter/issues/2024)). ([5248812b](https://github.com/supabase/supabase-flutter/commit/5248812bae286d9bdf16ccf9b57215db900ba2d8))

#### `yet_another_json_isolate` - `v3.0.0-dev.3`

 - **DOCS**: update every README to the v3 API ([#2008](https://github.com/supabase/supabase-flutter/issues/2008)). ([9357d479](https://github.com/supabase/supabase-flutter/commit/9357d479e5a12a1b72176e2846d714831da6b0f7))
 - **BREAKING** **REFACTOR**(yet_another_json_isolate): drop initialize(), align web and IO behavior, and keep small toJson objects off the isolate ([#2041](https://github.com/supabase/supabase-flutter/issues/2041)). ([69474c10](https://github.com/supabase/supabase-flutter/commit/69474c10251f3cbda642396d025d88c4e685040f))
 - **BREAKING** **PERF**(yet_another_json_isolate,postgrest,functions): encode request bodies to UTF-8 bytes on the calling isolate in slices ([#2057](https://github.com/supabase/supabase-flutter/issues/2057)). ([776b9f52](https://github.com/supabase/supabase-flutter/commit/776b9f527ac400a7f08bd499d76dcf2bafa7c043))


## 2026-10-21

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`postgrest` - `v3.0.0-dev.12`](#postgrest---v300-dev12)
 - [`supabase` - `v3.0.0-dev.12`](#supabase---v300-dev12)
 - [`supabase_test` - `v0.5.2`](#supabase_test---v052)
 - [`supabase_flutter` - `v3.0.0-dev.12`](#supabase_flutter---v300-dev12)
 - [`supabase_flutter_web_auth` - `v0.1.10`](#supabase_flutter_web_auth---v0110)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_flutter` - `v3.0.0-dev.12`
 - `supabase_flutter_web_auth` - `v0.1.10`

---

#### `postgrest` - `v3.0.0-dev.12`

 - **FEAT**(supabase): add typed onTableChanges for postgres changes ([#2003](https://github.com/supabase/supabase-flutter/issues/2003)). ([74e9870b](https://github.com/supabase/supabase-flutter/commit/74e9870b8768bc42d6a93d88dbc5fecbef1417c1))
 - **FEAT**(postgrest): select every column alongside embeds in selectOnly ([#2004](https://github.com/supabase/supabase-flutter/issues/2004)). ([c9e6f4b8](https://github.com/supabase/supabase-flutter/commit/c9e6f4b8222d4f755ac74d5540f9ad5ea25aed63))
 - **FEAT**(postgrest): count the rows of a to-many relation without aggregates ([#2005](https://github.com/supabase/supabase-flutter/issues/2005)). ([511cfb57](https://github.com/supabase/supabase-flutter/commit/511cfb5767e55ad00f913b2619f6b0b64aa26196))
 - **DOCS**(postgrest): correct the aggregate setting, read inference and stale migration notes ([#2002](https://github.com/supabase/supabase-flutter/issues/2002)). ([e8c4ed0e](https://github.com/supabase/supabase-flutter/commit/e8c4ed0e4bf1c8b1df436270352bcf56dde23df7))

#### `supabase` - `v3.0.0-dev.12`

 - **FEAT**(supabase): add typed onTableChanges for postgres changes ([#2003](https://github.com/supabase/supabase-flutter/issues/2003)). ([74e9870b](https://github.com/supabase/supabase-flutter/commit/74e9870b8768bc42d6a93d88dbc5fecbef1417c1))

#### `supabase_test` - `v0.5.2`

 - **FEAT**(supabase): add typed onTableChanges for postgres changes ([#2003](https://github.com/supabase/supabase-flutter/issues/2003)). ([74e9870b](https://github.com/supabase/supabase-flutter/commit/74e9870b8768bc42d6a93d88dbc5fecbef1417c1))


## 2026-10-21

### Changes

---

Packages with breaking changes:

 - [`postgrest` - `v3.0.0-dev.11`](#postgrest---v300-dev11)
 - [`supabase` - `v3.0.0-dev.11`](#supabase---v300-dev11)
 - [`supabase_auth` - `v3.0.0-dev.10`](#supabase_auth---v300-dev10)
 - [`supabase_common` - `v3.0.0-dev.8`](#supabase_common---v300-dev8)
 - [`supabase_functions` - `v3.0.0-dev.9`](#supabase_functions---v300-dev9)
 - [`supabase_storage` - `v3.0.0-dev.9`](#supabase_storage---v300-dev9)
 - [`supabase_typegen` - `v0.6.0`](#supabase_typegen---v060)

Packages with other changes:

 - [`supabase_flutter` - `v3.0.0-dev.11`](#supabase_flutter---v300-dev11)
 - [`supabase_realtime` - `v3.0.0-dev.10`](#supabase_realtime---v300-dev10)
 - [`supabase_test` - `v0.5.1`](#supabase_test---v051)
 - [`iceberg` - `v0.2.1`](#iceberg---v021)
 - [`supabase_flutter_web_auth` - `v0.1.9`](#supabase_flutter_web_auth---v019)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_test` - `v0.5.1`
 - `iceberg` - `v0.2.1`
 - `supabase_flutter_web_auth` - `v0.1.9`

---

#### `postgrest` - `v3.0.0-dev.11`

 - **FIX**(postgrest): address a hinted embed by its table name outside the select list ([#1962](https://github.com/supabase/supabase-flutter/issues/1962)). ([8d9a929d](https://github.com/supabase/supabase-flutter/commit/8d9a929d7b43588551fc54bdcc5f13924cf80eab))
 - **FEAT**(postgrest): retry typed calls of stable and immutable functions over GET ([#1982](https://github.com/supabase/supabase-flutter/issues/1982)). ([5ca35d92](https://github.com/supabase/supabase-flutter/commit/5ca35d92b3e079911c98f9949a58af54a33cb0b6))
 - **BREAKING** **REFACTOR**: move the Postgres value types to supabase_common ([#1993](https://github.com/supabase/supabase-flutter/issues/1993)). ([abd3148a](https://github.com/supabase/supabase-flutter/commit/abd3148ac21a1792412eb767683eaa0541598b0c))
 - **BREAKING** **FIX**(typegen): read oid and xid8 columns as numbers ([#1992](https://github.com/supabase/supabase-flutter/issues/1992)). ([a0261a9d](https://github.com/supabase/supabase-flutter/commit/a0261a9d4aed7593bab52b94728ba47d5919c3c1))
 - **BREAKING** **FIX**(postgrest): key aggregates and casts by their own expression ([#1988](https://github.com/supabase/supabase-flutter/issues/1988)). ([5609af7f](https://github.com/supabase/supabase-flutter/commit/5609af7f3c38525daf22218eec1194fcac5b901d))
 - **BREAKING** **FIX**: throw AccessTokenException when the accessToken callback fails ([#1989](https://github.com/supabase/supabase-flutter/issues/1989)). ([069478cd](https://github.com/supabase/supabase-flutter/commit/069478cdb44bb9493b7e54652588e4255b960500))
 - **BREAKING** **FEAT**(typegen): read multirange columns into a multirange type ([#1999](https://github.com/supabase/supabase-flutter/issues/1999)). ([e5b8bdeb](https://github.com/supabase/supabase-flutter/commit/e5b8bdebc835d5c7ce8153b623c938980563a064))
 - **BREAKING** **FEAT**(typegen): read geometric columns into value types ([#1998](https://github.com/supabase/supabase-flutter/issues/1998)). ([995cf727](https://github.com/supabase/supabase-flutter/commit/995cf7271ea46dc8530f6a896365a21beca9840a))
 - **BREAKING** **FEAT**(typegen): read inet and cidr columns into a network address type ([#1997](https://github.com/supabase/supabase-flutter/issues/1997)). ([ed69ae31](https://github.com/supabase/supabase-flutter/commit/ed69ae312021cdfdad5f54f9e59f064dd54d6ed3))
 - **BREAKING** **FEAT**(typegen): read int2vector and oidvector columns as integer lists ([#1996](https://github.com/supabase/supabase-flutter/issues/1996)). ([a1526378](https://github.com/supabase/supabase-flutter/commit/a15263780dcfffd30c198346dd0ec2828a612964))
 - **BREAKING** **FEAT**(typegen): read pg_lsn and macaddr columns into value types ([#1994](https://github.com/supabase/supabase-flutter/issues/1994)). ([307fe4ad](https://github.com/supabase/supabase-flutter/commit/307fe4adbec1f63506054288512831cdc90b0f8f))
 - **BREAKING** **FEAT**(postgrest): quote JSON path keys and add int array-index methods ([#1983](https://github.com/supabase/supabase-flutter/issues/1983)). ([2d3262b6](https://github.com/supabase/supabase-flutter/commit/2d3262b6cdc8dc119cf1dac6986cecd7bba07134))

#### `supabase` - `v3.0.0-dev.11`

 - **FIX**(supabase): reject stream filters on integer vector columns ([#2000](https://github.com/supabase/supabase-flutter/issues/2000)). ([48ac11c6](https://github.com/supabase/supabase-flutter/commit/48ac11c62ee27ffb3f6762d6e357a0a927550517))
 - **FIX**(auth): check persistSession up front and give examples a storage ([#1972](https://github.com/supabase/supabase-flutter/issues/1972)). ([2640236a](https://github.com/supabase/supabase-flutter/commit/2640236a3e5b55b85215faa33d5ffed8cd2337c2))
 - **FEAT**(storage): resumable uploads with pause, resume and cancel ([#1984](https://github.com/supabase/supabase-flutter/issues/1984)). ([23f25e2b](https://github.com/supabase/supabase-flutter/commit/23f25e2bd8507c5c202d99824ed1c0b43d6f0668))
 - **BREAKING** **FIX**: throw AccessTokenException when the accessToken callback fails ([#1989](https://github.com/supabase/supabase-flutter/issues/1989)). ([069478cd](https://github.com/supabase/supabase-flutter/commit/069478cdb44bb9493b7e54652588e4255b960500))
 - **BREAKING** **FIX**(auth): throw when a client has no asyncStorage for the pkce flow ([#1971](https://github.com/supabase/supabase-flutter/issues/1971)). ([042d36d3](https://github.com/supabase/supabase-flutter/commit/042d36d376cf44a2f538f4dbbde4e105c4679841))
 - **BREAKING** **FEAT**(typegen): read int2vector and oidvector columns as integer lists ([#1996](https://github.com/supabase/supabase-flutter/issues/1996)). ([a1526378](https://github.com/supabase/supabase-flutter/commit/a15263780dcfffd30c198346dd0ec2828a612964))

#### `supabase_auth` - `v3.0.0-dev.10`

 - **FIX**(auth): check persistSession up front and give examples a storage ([#1972](https://github.com/supabase/supabase-flutter/issues/1972)). ([2640236a](https://github.com/supabase/supabase-flutter/commit/2640236a3e5b55b85215faa33d5ffed8cd2337c2))
 - **FEAT**(auth): add admin SSO provider management ([#1966](https://github.com/supabase/supabase-flutter/issues/1966)). ([baefc9ca](https://github.com/supabase/supabase-flutter/commit/baefc9ca47586ab5e6d3c2dcd938c819e96b126d))
 - **FEAT**(auth): add admin updateFactor for MFA factors ([#1965](https://github.com/supabase/supabase-flutter/issues/1965)). ([1fce37c3](https://github.com/supabase/supabase-flutter/commit/1fce37c3dcf1a2ecb3ebf22051f46888a462b429))
 - **DOCS**(auth): note that listProviders ignores the prefix when both filters are given ([#1967](https://github.com/supabase/supabase-flutter/issues/1967)). ([35f6cffd](https://github.com/supabase/supabase-flutter/commit/35f6cffd557855b69c95139df24e263b69482864))
 - **BREAKING** **FIX**(auth): throw AuthSessionMissingException when a token response has no session ([#1970](https://github.com/supabase/supabase-flutter/issues/1970)). ([373fbd49](https://github.com/supabase/supabase-flutter/commit/373fbd495ef9aeaec45f2aa9a945f2043519aa3c))
 - **BREAKING** **FIX**(auth): throw when a client has no asyncStorage for the pkce flow ([#1971](https://github.com/supabase/supabase-flutter/issues/1971)). ([042d36d3](https://github.com/supabase/supabase-flutter/commit/042d36d376cf44a2f538f4dbbde4e105c4679841))

#### `supabase_common` - `v3.0.0-dev.8`

 - **FIX**(storage): harden resumable upload failure, cancel and record handling ([#1985](https://github.com/supabase/supabase-flutter/issues/1985)). ([bec2d2db](https://github.com/supabase/supabase-flutter/commit/bec2d2db418844dc12a69349ec4ad091d3aa6cd1))
 - **BREAKING** **REFACTOR**: move the Postgres value types to supabase_common ([#1993](https://github.com/supabase/supabase-flutter/issues/1993)). ([abd3148a](https://github.com/supabase/supabase-flutter/commit/abd3148ac21a1792412eb767683eaa0541598b0c))
 - **BREAKING** **FIX**: throw AccessTokenException when the accessToken callback fails ([#1989](https://github.com/supabase/supabase-flutter/issues/1989)). ([069478cd](https://github.com/supabase/supabase-flutter/commit/069478cdb44bb9493b7e54652588e4255b960500))
 - **BREAKING** **FEAT**(typegen): read multirange columns into a multirange type ([#1999](https://github.com/supabase/supabase-flutter/issues/1999)). ([e5b8bdeb](https://github.com/supabase/supabase-flutter/commit/e5b8bdebc835d5c7ce8153b623c938980563a064))
 - **BREAKING** **FEAT**(typegen): read geometric columns into value types ([#1998](https://github.com/supabase/supabase-flutter/issues/1998)). ([995cf727](https://github.com/supabase/supabase-flutter/commit/995cf7271ea46dc8530f6a896365a21beca9840a))
 - **BREAKING** **FEAT**(typegen): read inet and cidr columns into a network address type ([#1997](https://github.com/supabase/supabase-flutter/issues/1997)). ([ed69ae31](https://github.com/supabase/supabase-flutter/commit/ed69ae312021cdfdad5f54f9e59f064dd54d6ed3))
 - **BREAKING** **FEAT**(typegen): read pg_lsn and macaddr columns into value types ([#1994](https://github.com/supabase/supabase-flutter/issues/1994)). ([307fe4ad](https://github.com/supabase/supabase-flutter/commit/307fe4adbec1f63506054288512831cdc90b0f8f))
 - **BREAKING** **FEAT**(storage): report upload progress and download byte ranges ([#1981](https://github.com/supabase/supabase-flutter/issues/1981)). ([fc76df7d](https://github.com/supabase/supabase-flutter/commit/fc76df7d34f9332cede7f49371c9d4f7db624ff2))

#### `supabase_functions` - `v3.0.0-dev.9`

 - **BREAKING** **FIX**: throw AccessTokenException when the accessToken callback fails ([#1989](https://github.com/supabase/supabase-flutter/issues/1989)). ([069478cd](https://github.com/supabase/supabase-flutter/commit/069478cdb44bb9493b7e54652588e4255b960500))

#### `supabase_storage` - `v3.0.0-dev.9`

 - **FIX**(storage): harden resumable upload failure, cancel and record handling ([#1985](https://github.com/supabase/supabase-flutter/issues/1985)). ([bec2d2db](https://github.com/supabase/supabase-flutter/commit/bec2d2db418844dc12a69349ec4ad091d3aa6cd1))
 - **FIX**(storage): omit an empty transform when signing a URL ([#1979](https://github.com/supabase/supabase-flutter/issues/1979)). ([e22a8cde](https://github.com/supabase/supabase-flutter/commit/e22a8cdebc23c9b261ddd3a8f4f615fa987acbaf))
 - **FEAT**(storage): purge the CDN cache for the whole project ([#1987](https://github.com/supabase/supabase-flutter/issues/1987)). ([760cdb62](https://github.com/supabase/supabase-flutter/commit/760cdb62d5f89a52cef57407c1982c8ad4ee124f))
 - **FEAT**(storage): resumable uploads with pause, resume and cancel ([#1984](https://github.com/supabase/supabase-flutter/issues/1984)). ([23f25e2b](https://github.com/supabase/supabase-flutter/commit/23f25e2bd8507c5c202d99824ed1c0b43d6f0668))
 - **DOCS**(storage): say that a purge without transformations also drops the variants ([#1980](https://github.com/supabase/supabase-flutter/issues/1980)). ([eb621d29](https://github.com/supabase/supabase-flutter/commit/eb621d297f0fda74ac7b64659b6115d8464279b9))
 - **BREAKING** **FIX**: throw AccessTokenException when the accessToken callback fails ([#1989](https://github.com/supabase/supabase-flutter/issues/1989)). ([069478cd](https://github.com/supabase/supabase-flutter/commit/069478cdb44bb9493b7e54652588e4255b960500))
 - **BREAKING** **FEAT**(storage): report upload progress and download byte ranges ([#1981](https://github.com/supabase/supabase-flutter/issues/1981)). ([fc76df7d](https://github.com/supabase/supabase-flutter/commit/fc76df7d34f9332cede7f49371c9d4f7db624ff2))

#### `supabase_typegen` - `v0.6.0`

 - **FIX**(supabase): reject stream filters on integer vector columns ([#2000](https://github.com/supabase/supabase-flutter/issues/2000)). ([48ac11c6](https://github.com/supabase/supabase-flutter/commit/48ac11c62ee27ffb3f6762d6e357a0a927550517))
 - **FIX**(typegen): read built-in type names only from pg_catalog ([#1990](https://github.com/supabase/supabase-flutter/issues/1990)). ([18d2f426](https://github.com/supabase/supabase-flutter/commit/18d2f4262fd7188019f523e3d6d89b41376ce243))
 - **FIX**(typegen): keep a schema or function name with a line break inside one doc comment code span ([#1976](https://github.com/supabase/supabase-flutter/issues/1976)). ([55c05659](https://github.com/supabase/supabase-flutter/commit/55c05659b173214bfb669c29fa5664a5718de3aa))
 - **FEAT**(postgrest): retry typed calls of stable and immutable functions over GET ([#1982](https://github.com/supabase/supabase-flutter/issues/1982)). ([5ca35d92](https://github.com/supabase/supabase-flutter/commit/5ca35d92b3e079911c98f9949a58af54a33cb0b6))
 - **FEAT**(typegen): non-null view columns from postgrest-typegen 0.6.0 ([#1968](https://github.com/supabase/supabase-flutter/issues/1968)). ([c9f89d51](https://github.com/supabase/supabase-flutter/commit/c9f89d5193bd368e4af9f478dedea091ead2c382))
 - **BREAKING** **REFACTOR**: move the Postgres value types to supabase_common ([#1993](https://github.com/supabase/supabase-flutter/issues/1993)). ([abd3148a](https://github.com/supabase/supabase-flutter/commit/abd3148ac21a1792412eb767683eaa0541598b0c))
 - **BREAKING** **FIX**(typegen): read oid and xid8 columns as numbers ([#1992](https://github.com/supabase/supabase-flutter/issues/1992)). ([a0261a9d](https://github.com/supabase/supabase-flutter/commit/a0261a9d4aed7593bab52b94728ba47d5919c3c1))
 - **BREAKING** **FIX**(typegen): map string-serialized catalog types to String ([#1991](https://github.com/supabase/supabase-flutter/issues/1991)). ([2a0e6865](https://github.com/supabase/supabase-flutter/commit/2a0e686516415861136c216a014f17c91a2f382c))
 - **BREAKING** **FIX**(postgrest): key aggregates and casts by their own expression ([#1988](https://github.com/supabase/supabase-flutter/issues/1988)). ([5609af7f](https://github.com/supabase/supabase-flutter/commit/5609af7f3c38525daf22218eec1194fcac5b901d))
 - **BREAKING** **FEAT**(typegen): read multirange columns into a multirange type ([#1999](https://github.com/supabase/supabase-flutter/issues/1999)). ([e5b8bdeb](https://github.com/supabase/supabase-flutter/commit/e5b8bdebc835d5c7ce8153b623c938980563a064))
 - **BREAKING** **FEAT**(typegen): read geometric columns into value types ([#1998](https://github.com/supabase/supabase-flutter/issues/1998)). ([995cf727](https://github.com/supabase/supabase-flutter/commit/995cf7271ea46dc8530f6a896365a21beca9840a))
 - **BREAKING** **FEAT**(typegen): read inet and cidr columns into a network address type ([#1997](https://github.com/supabase/supabase-flutter/issues/1997)). ([ed69ae31](https://github.com/supabase/supabase-flutter/commit/ed69ae312021cdfdad5f54f9e59f064dd54d6ed3))
 - **BREAKING** **FEAT**(typegen): read int2vector and oidvector columns as integer lists ([#1996](https://github.com/supabase/supabase-flutter/issues/1996)). ([a1526378](https://github.com/supabase/supabase-flutter/commit/a15263780dcfffd30c198346dd0ec2828a612964))
 - **BREAKING** **FEAT**(typegen): read pg_lsn and macaddr columns into value types ([#1994](https://github.com/supabase/supabase-flutter/issues/1994)). ([307fe4ad](https://github.com/supabase/supabase-flutter/commit/307fe4adbec1f63506054288512831cdc90b0f8f))
 - **BREAKING** **FEAT**(typegen): generate only from the document the Supabase CLI pipes in ([#1963](https://github.com/supabase/supabase-flutter/issues/1963)). ([b44859b8](https://github.com/supabase/supabase-flutter/commit/b44859b8fd9480d18bec2a16ef56ff18cf0accdc))

#### `supabase_flutter` - `v3.0.0-dev.11`

 - **FEAT**(storage): resumable uploads with pause, resume and cancel ([#1984](https://github.com/supabase/supabase-flutter/issues/1984)). ([23f25e2b](https://github.com/supabase/supabase-flutter/commit/23f25e2bd8507c5c202d99824ed1c0b43d6f0668))

#### `supabase_realtime` - `v3.0.0-dev.10`

 - **FIX**(realtime): do not flush a join that its channel has since resent ([#1986](https://github.com/supabase/supabase-flutter/issues/1986)). ([4024fdb6](https://github.com/supabase/supabase-flutter/commit/4024fdb65699668e4e007520c98ffa95f491d03f))


## 2026-10-15

### Changes

---

Packages with breaking changes:

 - [`iceberg` - `v0.2.0`](#iceberg---v020)
 - [`postgrest` - `v3.0.0-dev.10`](#postgrest---v300-dev10)
 - [`supabase` - `v3.0.0-dev.10`](#supabase---v300-dev10)
 - [`supabase_auth` - `v3.0.0-dev.9`](#supabase_auth---v300-dev9)
 - [`supabase_common` - `v3.0.0-dev.7`](#supabase_common---v300-dev7)
 - [`supabase_flutter` - `v3.0.0-dev.10`](#supabase_flutter---v300-dev10)
 - [`supabase_functions` - `v3.0.0-dev.8`](#supabase_functions---v300-dev8)
 - [`supabase_realtime` - `v3.0.0-dev.9`](#supabase_realtime---v300-dev9)
 - [`supabase_storage` - `v3.0.0-dev.8`](#supabase_storage---v300-dev8)
 - [`supabase_test` - `v0.5.0`](#supabase_test---v050)

Packages with other changes:

 - [`supabase_typegen` - `v0.5.2`](#supabase_typegen---v052)
 - [`supabase_flutter_web_auth` - `v0.1.8`](#supabase_flutter_web_auth---v018)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_flutter_web_auth` - `v0.1.8`

---

#### `iceberg` - `v0.2.0`

 - **BREAKING** **FIX**: decode unknown server values for open-set enums instead of throwing ([#1953](https://github.com/supabase/supabase-flutter/issues/1953)). ([7d22a986](https://github.com/supabase/supabase-flutter/commit/7d22a9861ee1a8aabdc1e834280c8233e24cc5f3))
 - **BREAKING** **FEAT**: wrap transport failures and bring realtime into the SupabaseException hierarchy ([#1928](https://github.com/supabase/supabase-flutter/issues/1928)). ([c090fc98](https://github.com/supabase/supabase-flutter/commit/c090fc98bcb96bc9019df2ffbe3d3c40b8f3f759))

#### `postgrest` - `v3.0.0-dev.10`

 - **FIX**: honor Retry-After and abort signals in retries, and share one retry loop ([#1929](https://github.com/supabase/supabase-flutter/issues/1929)). ([7b74d7e5](https://github.com/supabase/supabase-flutter/commit/7b74d7e5cd994ecf68d8595b59a5119d049424db))
 - **FIX**(postgrest): encode null, nested list and map values in rpc GET parameters ([#1926](https://github.com/supabase/supabase-flutter/issues/1926)). ([6c39e248](https://github.com/supabase/supabase-flutter/commit/6c39e2484f101cbe976eb4690bae4dcf54eb66be))
 - **BREAKING** **REFACTOR**: remove SupabaseClientPlugin and the public PostgrestTableExecutor ([#1939](https://github.com/supabase/supabase-flutter/issues/1939)). ([d5da36c0](https://github.com/supabase/supabase-flutter/commit/d5da36c01a9d03b111d9e46c1063017c2ad38dcd))
 - **BREAKING** **FEAT**(postgrest): order and limit inside a to-many embed on the typed surface ([#1960](https://github.com/supabase/supabase-flutter/issues/1960)). ([973de4f9](https://github.com/supabase/supabase-flutter/commit/973de4f9b66237239f774bbdd00b8c0f8f4ffecd))
 - **BREAKING** **FEAT**(postgrest): make rpc a PostgrestRpc getter with typed entry points ([#1958](https://github.com/supabase/supabase-flutter/issues/1958)). ([08392a90](https://github.com/supabase/supabase-flutter/commit/08392a9005cf5aa49f20724bffd0c9a76f9fe931))
 - **BREAKING** **FEAT**: make the request timeout an idle timeout and add it to auth, storage and functions ([#1938](https://github.com/supabase/supabase-flutter/issues/1938)). ([e312f31a](https://github.com/supabase/supabase-flutter/commit/e312f31a5e5d013b334c941bd66804521d783e41))
 - **BREAKING** **FEAT**: wrap transport failures and bring realtime into the SupabaseException hierarchy ([#1928](https://github.com/supabase/supabase-flutter/issues/1928)). ([c090fc98](https://github.com/supabase/supabase-flutter/commit/c090fc98bcb96bc9019df2ffbe3d3c40b8f3f759))

#### `supabase` - `v3.0.0-dev.10`

 - **BREAKING** **REFACTOR**: remove SupabaseClientPlugin and the public PostgrestTableExecutor ([#1939](https://github.com/supabase/supabase-flutter/issues/1939)). ([d5da36c0](https://github.com/supabase/supabase-flutter/commit/d5da36c01a9d03b111d9e46c1063017c2ad38dcd))
 - **BREAKING** **FIX**: decode unknown server values for open-set enums instead of throwing ([#1953](https://github.com/supabase/supabase-flutter/issues/1953)). ([7d22a986](https://github.com/supabase/supabase-flutter/commit/7d22a9861ee1a8aabdc1e834280c8233e24cc5f3))
 - **BREAKING** **FEAT**(postgrest): make rpc a PostgrestRpc getter with typed entry points ([#1958](https://github.com/supabase/supabase-flutter/issues/1958)). ([08392a90](https://github.com/supabase/supabase-flutter/commit/08392a9005cf5aa49f20724bffd0c9a76f9fe931))
 - **BREAKING** **FEAT**: make the request timeout an idle timeout and add it to auth, storage and functions ([#1938](https://github.com/supabase/supabase-flutter/issues/1938)). ([e312f31a](https://github.com/supabase/supabase-flutter/commit/e312f31a5e5d013b334c941bd66804521d783e41))
 - **BREAKING** **FEAT**: wrap transport failures and bring realtime into the SupabaseException hierarchy ([#1928](https://github.com/supabase/supabase-flutter/issues/1928)). ([c090fc98](https://github.com/supabase/supabase-flutter/commit/c090fc98bcb96bc9019df2ffbe3d3c40b8f3f759))

#### `supabase_auth` - `v3.0.0-dev.9`

 - **REFACTOR**(auth): use package:clock for session expiry checks ([#1952](https://github.com/supabase/supabase-flutter/issues/1952)). ([e79ccbc5](https://github.com/supabase/supabase-flutter/commit/e79ccbc5e0de7dfb459eae9a161559d4116dc0e4))
 - **FIX**(auth): share JWKS fetches in getClaims and limit refetches for unknown kids ([#1948](https://github.com/supabase/supabase-flutter/issues/1948)). ([4a6084d8](https://github.com/supabase/supabase-flutter/commit/4a6084d8b46debed2e47acf4c92e75b03ea2085c))
 - **FIX**(auth): expire the cached JWKS in getClaims after its TTL ([#1946](https://github.com/supabase/supabase-flutter/issues/1946)). ([e180f412](https://github.com/supabase/supabase-flutter/commit/e180f412352273230f46ceae5c4a8fc732c4ec9d))
 - **FIX**(auth): only apply an updateUser response to the session of the same user ([#1936](https://github.com/supabase/supabase-flutter/issues/1936)). ([f09fbf93](https://github.com/supabase/supabase-flutter/commit/f09fbf93b7d5b2a59cdf9fbab675b54860eea6e6))
 - **FIX**: honor Retry-After and abort signals in retries, and share one retry loop ([#1929](https://github.com/supabase/supabase-flutter/issues/1929)). ([7b74d7e5](https://github.com/supabase/supabase-flutter/commit/7b74d7e5cd994ecf68d8595b59a5119d049424db))
 - **FEAT**(auth): add a lazy Stream<User> paginator over admin listUsers ([#1954](https://github.com/supabase/supabase-flutter/issues/1954)). ([9602dbed](https://github.com/supabase/supabase-flutter/commit/9602dbedd8a609fc74abd3710c84805628f313ac))
 - **BREAKING** **FIX**(auth): decode omitted OAuthClient fields and drop the unused scope ([#1957](https://github.com/supabase/supabase-flutter/issues/1957)). ([b223d074](https://github.com/supabase/supabase-flutter/commit/b223d074f455ecb35c9a37585a5e64eb829c1388))
 - **BREAKING** **FIX**: decode unknown server values for open-set enums instead of throwing ([#1953](https://github.com/supabase/supabase-flutter/issues/1953)). ([7d22a986](https://github.com/supabase/supabase-flutter/commit/7d22a9861ee1a8aabdc1e834280c8233e24cc5f3))
 - **BREAKING** **FEAT**: make the request timeout an idle timeout and add it to auth, storage and functions ([#1938](https://github.com/supabase/supabase-flutter/issues/1938)). ([e312f31a](https://github.com/supabase/supabase-flutter/commit/e312f31a5e5d013b334c941bd66804521d783e41))
 - **BREAKING** **FEAT**: wrap transport failures and bring realtime into the SupabaseException hierarchy ([#1928](https://github.com/supabase/supabase-flutter/issues/1928)). ([c090fc98](https://github.com/supabase/supabase-flutter/commit/c090fc98bcb96bc9019df2ffbe3d3c40b8f3f759))

#### `supabase_common` - `v3.0.0-dev.7`

 - **REFACTOR**(auth): use package:clock for session expiry checks ([#1952](https://github.com/supabase/supabase-flutter/issues/1952)). ([e79ccbc5](https://github.com/supabase/supabase-flutter/commit/e79ccbc5e0de7dfb459eae9a161559d4116dc0e4))
 - **FIX**: honor Retry-After and abort signals in retries, and share one retry loop ([#1929](https://github.com/supabase/supabase-flutter/issues/1929)). ([7b74d7e5](https://github.com/supabase/supabase-flutter/commit/7b74d7e5cd994ecf68d8595b59a5119d049424db))
 - **BREAKING** **FIX**: decode unknown server values for open-set enums instead of throwing ([#1953](https://github.com/supabase/supabase-flutter/issues/1953)). ([7d22a986](https://github.com/supabase/supabase-flutter/commit/7d22a9861ee1a8aabdc1e834280c8233e24cc5f3))
 - **BREAKING** **FEAT**: make the request timeout an idle timeout and add it to auth, storage and functions ([#1938](https://github.com/supabase/supabase-flutter/issues/1938)). ([e312f31a](https://github.com/supabase/supabase-flutter/commit/e312f31a5e5d013b334c941bd66804521d783e41))
 - **BREAKING** **FEAT**: wrap transport failures and bring realtime into the SupabaseException hierarchy ([#1928](https://github.com/supabase/supabase-flutter/issues/1928)). ([c090fc98](https://github.com/supabase/supabase-flutter/commit/c090fc98bcb96bc9019df2ffbe3d3c40b8f3f759))

#### `supabase_flutter` - `v3.0.0-dev.10`

 - **REFACTOR**(auth): use package:clock for session expiry checks ([#1952](https://github.com/supabase/supabase-flutter/issues/1952)). ([e79ccbc5](https://github.com/supabase/supabase-flutter/commit/e79ccbc5e0de7dfb459eae9a161559d4116dc0e4))
 - **BREAKING** **REFACTOR**: remove SupabaseClientPlugin and the public PostgrestTableExecutor ([#1939](https://github.com/supabase/supabase-flutter/issues/1939)). ([d5da36c0](https://github.com/supabase/supabase-flutter/commit/d5da36c01a9d03b111d9e46c1063017c2ad38dcd))
 - **BREAKING** **FEAT**: make the request timeout an idle timeout and add it to auth, storage and functions ([#1938](https://github.com/supabase/supabase-flutter/issues/1938)). ([e312f31a](https://github.com/supabase/supabase-flutter/commit/e312f31a5e5d013b334c941bd66804521d783e41))

#### `supabase_functions` - `v3.0.0-dev.8`

 - **BREAKING** **FEAT**: make the request timeout an idle timeout and add it to auth, storage and functions ([#1938](https://github.com/supabase/supabase-flutter/issues/1938)). ([e312f31a](https://github.com/supabase/supabase-flutter/commit/e312f31a5e5d013b334c941bd66804521d783e41))
 - **BREAKING** **FEAT**: wrap transport failures and bring realtime into the SupabaseException hierarchy ([#1928](https://github.com/supabase/supabase-flutter/issues/1928)). ([c090fc98](https://github.com/supabase/supabase-flutter/commit/c090fc98bcb96bc9019df2ffbe3d3c40b8f3f759))

#### `supabase_realtime` - `v3.0.0-dev.9`

 - **FIX**(realtime): keep a rejoining channel from unsubscribing itself ([#1949](https://github.com/supabase/supabase-flutter/issues/1949)). ([8a8eb1fc](https://github.com/supabase/supabase-flutter/commit/8a8eb1fc3ac08d7fa1578254d3ac075ae9171493))
 - **FIX**(realtime): ignore system errors from a superseded channel join ([#1927](https://github.com/supabase/supabase-flutter/issues/1927)). ([ba3647fc](https://github.com/supabase/supabase-flutter/commit/ba3647fcfbe4b9a59dbf18aa6c5b468fd4a5ada8))
 - **BREAKING** **REFACTOR**(realtime): drop the legacy 1.0.0 protocol ([#1956](https://github.com/supabase/supabase-flutter/issues/1956)). ([0b9d5e4c](https://github.com/supabase/supabase-flutter/commit/0b9d5e4c21eeb30200c8164767bda27d70b0f1ff))
 - **BREAKING** **FIX**: decode unknown server values for open-set enums instead of throwing ([#1953](https://github.com/supabase/supabase-flutter/issues/1953)). ([7d22a986](https://github.com/supabase/supabase-flutter/commit/7d22a9861ee1a8aabdc1e834280c8233e24cc5f3))
 - **BREAKING** **FEAT**: wrap transport failures and bring realtime into the SupabaseException hierarchy ([#1928](https://github.com/supabase/supabase-flutter/issues/1928)). ([c090fc98](https://github.com/supabase/supabase-flutter/commit/c090fc98bcb96bc9019df2ffbe3d3c40b8f3f759))

#### `supabase_storage` - `v3.0.0-dev.8`

 - **FIX**(storage): exists reads the object info and is false only for a missing key ([#1947](https://github.com/supabase/supabase-flutter/issues/1947)). ([7c3f187f](https://github.com/supabase/supabase-flutter/commit/7c3f187fbac6ef3ce24418952ae387a744afb5c6))
 - **FIX**(storage): keep the trailing slash of the listPaginated prefix ([#1943](https://github.com/supabase/supabase-flutter/issues/1943)). ([76e3c0a8](https://github.com/supabase/supabase-flutter/commit/76e3c0a83cc08ce65ff854934354efe3b2ea59c2))
 - **BREAKING** **FIX**: decode unknown server values for open-set enums instead of throwing ([#1953](https://github.com/supabase/supabase-flutter/issues/1953)). ([7d22a986](https://github.com/supabase/supabase-flutter/commit/7d22a9861ee1a8aabdc1e834280c8233e24cc5f3))
 - **BREAKING** **FEAT**: make the request timeout an idle timeout and add it to auth, storage and functions ([#1938](https://github.com/supabase/supabase-flutter/issues/1938)). ([e312f31a](https://github.com/supabase/supabase-flutter/commit/e312f31a5e5d013b334c941bd66804521d783e41))
 - **BREAKING** **FEAT**: wrap transport failures and bring realtime into the SupabaseException hierarchy ([#1928](https://github.com/supabase/supabase-flutter/issues/1928)). ([c090fc98](https://github.com/supabase/supabase-flutter/commit/c090fc98bcb96bc9019df2ffbe3d3c40b8f3f759))

#### `supabase_test` - `v0.5.0`

 - **BREAKING** **REFACTOR**: remove SupabaseClientPlugin and the public PostgrestTableExecutor ([#1939](https://github.com/supabase/supabase-flutter/issues/1939)). ([d5da36c0](https://github.com/supabase/supabase-flutter/commit/d5da36c01a9d03b111d9e46c1063017c2ad38dcd))

#### `supabase_typegen` - `v0.5.2`

 - **FEAT**(typegen): generate typed RPC methods from rpcFunctions ([#1959](https://github.com/supabase/supabase-flutter/issues/1959)). ([82e457bb](https://github.com/supabase/supabase-flutter/commit/82e457bb197e698d21796ae1cb5fb6c09de8a6c5))


## 2026-10-06

### Changes

---

Packages with breaking changes:

 - [`postgrest` - `v3.0.0-dev.9`](#postgrest---v300-dev9)
 - [`supabase` - `v3.0.0-dev.9`](#supabase---v300-dev9)
 - [`supabase_auth` - `v3.0.0-dev.8`](#supabase_auth---v300-dev8)
 - [`supabase_realtime` - `v3.0.0-dev.8`](#supabase_realtime---v300-dev8)
 - [`supabase_storage` - `v3.0.0-dev.7`](#supabase_storage---v300-dev7)

Packages with other changes:

 - [`iceberg` - `v0.1.5`](#iceberg---v015)
 - [`supabase_common` - `v3.0.0-dev.6`](#supabase_common---v300-dev6)
 - [`supabase_flutter` - `v3.0.0-dev.9`](#supabase_flutter---v300-dev9)
 - [`supabase_functions` - `v3.0.0-dev.7`](#supabase_functions---v300-dev7)
 - [`supabase_typegen` - `v0.5.1`](#supabase_typegen---v051)
 - [`supabase_test` - `v0.4.3`](#supabase_test---v043)
 - [`supabase_flutter_web_auth` - `v0.1.7`](#supabase_flutter_web_auth---v017)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_test` - `v0.4.3`
 - `supabase_flutter_web_auth` - `v0.1.7`

---

#### `postgrest` - `v3.0.0-dev.9`

 - **REFACTOR**: define shared HTTP header names in supabase_common ([#1917](https://github.com/supabase/supabase-flutter/issues/1917)). ([625d7c7c](https://github.com/supabase/supabase-flutter/commit/625d7c7c15c4c8ceb670e5ff7e9c5d18b42daa4f))
 - **FIX**(postgrest): key long JSON paths by a SHA-256 digest of the expression ([#1924](https://github.com/supabase/supabase-flutter/issues/1924)). ([7e91e7e3](https://github.com/supabase/supabase-flutter/commit/7e91e7e3ecdb1fe5fa7cfc24e7e3944af3e8b4cb))
 - **FIX**(postgrest): read a JSON path ending in an array index under the key PostgREST answers with ([#1915](https://github.com/supabase/supabase-flutter/issues/1915)). ([cb12a186](https://github.com/supabase/supabase-flutter/commit/cb12a1861e7eb2fc61221d85898468954ec31e85))
 - **FIX**(postgrest): strip nulls on plain and single() responses ([#1910](https://github.com/supabase/supabase-flutter/issues/1910)). ([37c29c9a](https://github.com/supabase/supabase-flutter/commit/37c29c9a18df8bd5cbf9da564acb137c209b98f9))
 - **FEAT**(postgrest): add computed fields and computed relationships to the typed table surface ([#1905](https://github.com/supabase/supabase-flutter/issues/1905)). ([69e46365](https://github.com/supabase/supabase-flutter/commit/69e4636557617f2ea6c85fba1e69fc0f56b5ec76))
 - **FEAT**(postgrest): add retry, requestTimeout, abortSignal and setHeader to the typed builders ([#1907](https://github.com/supabase/supabase-flutter/issues/1907)). ([e7ab358f](https://github.com/supabase/supabase-flutter/commit/e7ab358f8f0c91e86a5f8cb4aa9c53d1c598a3c9))
 - **BREAKING** **FIX**(postgrest): order() no longer forces NULLS LAST by default ([#1912](https://github.com/supabase/supabase-flutter/issues/1912)). ([3632d11a](https://github.com/supabase/supabase-flutter/commit/3632d11a6a09715fc6199e5378822a2844231886))
 - **BREAKING** **FEAT**(postgrest): require a filter or all() on typed update() and delete() ([#1913](https://github.com/supabase/supabase-flutter/issues/1913)). ([4705528d](https://github.com/supabase/supabase-flutter/commit/4705528d75c20af6fd919d60ae2c3c990bff8f81))
 - **BREAKING** **FEAT**(supabase): add negated filters and column selection to stream() ([#1909](https://github.com/supabase/supabase-flutter/issues/1909)). ([4411c7fc](https://github.com/supabase/supabase-flutter/commit/4411c7fc9475008a55cdb3a4c9c4cd87a122e446))

#### `supabase` - `v3.0.0-dev.9`

 - **REFACTOR**: define shared HTTP header names in supabase_common ([#1917](https://github.com/supabase/supabase-flutter/issues/1917)). ([625d7c7c](https://github.com/supabase/supabase-flutter/commit/625d7c7c15c4c8ceb670e5ff7e9c5d18b42daa4f))
 - **FIX**(supabase): sort null values in an ordered stream the way the database does ([#1918](https://github.com/supabase/supabase-flutter/issues/1918)). ([64dc4ec2](https://github.com/supabase/supabase-flutter/commit/64dc4ec2693d8f135c4ea509a355bfe2c53a2aef))
 - **FIX**(supabase): replace an already streamed row on a realtime insert ([#1908](https://github.com/supabase/supabase-flutter/issues/1908)). ([1eefe0ee](https://github.com/supabase/supabase-flutter/commit/1eefe0ee2b22c883fb26ac21cb5bbe38d7df2493))
 - **BREAKING** **FIX**(postgrest): order() no longer forces NULLS LAST by default ([#1912](https://github.com/supabase/supabase-flutter/issues/1912)). ([3632d11a](https://github.com/supabase/supabase-flutter/commit/3632d11a6a09715fc6199e5378822a2844231886))
 - **BREAKING** **FEAT**(supabase): add negated filters and column selection to stream() ([#1909](https://github.com/supabase/supabase-flutter/issues/1909)). ([4411c7fc](https://github.com/supabase/supabase-flutter/commit/4411c7fc9475008a55cdb3a4c9c4cd87a122e446))

#### `supabase_auth` - `v3.0.0-dev.8`

 - **REFACTOR**: define shared HTTP header names in supabase_common ([#1917](https://github.com/supabase/supabase-flutter/issues/1917)). ([625d7c7c](https://github.com/supabase/supabase-flutter/commit/625d7c7c15c4c8ceb670e5ff7e9c5d18b42daa4f))
 - **FIX**(auth): refreshing a different invalid token signs out the current session ([#1922](https://github.com/supabase/supabase-flutter/issues/1922)). ([a10906f9](https://github.com/supabase/supabase-flutter/commit/a10906f9d657dbcbdc7c13f2be71262b615fd27b))
 - **FIX**(auth): decode OAuth clients that omit redirect_uris or grant_types ([#1923](https://github.com/supabase/supabase-flutter/issues/1923)). ([56d8a450](https://github.com/supabase/supabase-flutter/commit/56d8a4506ce7ff4d464578a12e3b3848ca8c8f38))
 - **BREAKING** **FIX**(auth): verify ES256 tokens in getClaims ([#1916](https://github.com/supabase/supabase-flutter/issues/1916)). ([9f235afb](https://github.com/supabase/supabase-flutter/commit/9f235afba7f664ee10fe9f5e5e622b1fb43191db))

#### `supabase_realtime` - `v3.0.0-dev.8`

 - **REFACTOR**: define shared HTTP header names in supabase_common ([#1917](https://github.com/supabase/supabase-flutter/issues/1917)). ([625d7c7c](https://github.com/supabase/supabase-flutter/commit/625d7c7c15c4c8ceb670e5ff7e9c5d18b42daa4f))
 - **BREAKING** **FEAT**(supabase): add negated filters and column selection to stream() ([#1909](https://github.com/supabase/supabase-flutter/issues/1909)). ([4411c7fc](https://github.com/supabase/supabase-flutter/commit/4411c7fc9475008a55cdb3a4c9c4cd87a122e446))

#### `supabase_storage` - `v3.0.0-dev.7`

 - **REFACTOR**: define shared HTTP header names in supabase_common ([#1917](https://github.com/supabase/supabase-flutter/issues/1917)). ([625d7c7c](https://github.com/supabase/supabase-flutter/commit/625d7c7c15c4c8ceb670e5ff7e9c5d18b42daa4f))
 - **BREAKING** **FEAT**(storage): upload the raw file body and stream files from disk ([#1911](https://github.com/supabase/supabase-flutter/issues/1911)). ([e1d18f8c](https://github.com/supabase/supabase-flutter/commit/e1d18f8c57ae19d4849862bb20d23e925bb459d4))

#### `iceberg` - `v0.1.5`

 - **REFACTOR**: define shared HTTP header names in supabase_common ([#1917](https://github.com/supabase/supabase-flutter/issues/1917)). ([625d7c7c](https://github.com/supabase/supabase-flutter/commit/625d7c7c15c4c8ceb670e5ff7e9c5d18b42daa4f))

#### `supabase_common` - `v3.0.0-dev.6`

 - **REFACTOR**: define shared HTTP header names in supabase_common ([#1917](https://github.com/supabase/supabase-flutter/issues/1917)). ([625d7c7c](https://github.com/supabase/supabase-flutter/commit/625d7c7c15c4c8ceb670e5ff7e9c5d18b42daa4f))

#### `supabase_flutter` - `v3.0.0-dev.9`

 - **REFACTOR**: define shared HTTP header names in supabase_common ([#1917](https://github.com/supabase/supabase-flutter/issues/1917)). ([625d7c7c](https://github.com/supabase/supabase-flutter/commit/625d7c7c15c4c8ceb670e5ff7e9c5d18b42daa4f))

#### `supabase_functions` - `v3.0.0-dev.7`

 - **REFACTOR**: define shared HTTP header names in supabase_common ([#1917](https://github.com/supabase/supabase-flutter/issues/1917)). ([625d7c7c](https://github.com/supabase/supabase-flutter/commit/625d7c7c15c4c8ceb670e5ff7e9c5d18b42daa4f))

#### `supabase_typegen` - `v0.5.1`

 - **FIX**(typegen): suffix a member named like a generated type ([#1921](https://github.com/supabase/supabase-flutter/issues/1921)). ([cf5624fa](https://github.com/supabase/supabase-flutter/commit/cf5624faff47f50546ce00348afb24cebc6b81ec))
 - **FIX**(typegen): suffix a schema object named function so the generated code compiles ([#1920](https://github.com/supabase/supabase-flutter/issues/1920)). ([9d27de5c](https://github.com/supabase/supabase-flutter/commit/9d27de5c725cbc5ff102bf5f18c274f76dbb0603))
 - **FIX**(typegen): generate a decoder for an enum named without ASCII letters ([#1919](https://github.com/supabase/supabase-flutter/issues/1919)). ([cf0256d9](https://github.com/supabase/supabase-flutter/commit/cf0256d908a935775fc6681a95159d2c31ebb5e1))
 - **FIX**(typegen): suffix members named like a core type so the generated code compiles ([#1914](https://github.com/supabase/supabase-flutter/issues/1914)). ([c885dd74](https://github.com/supabase/supabase-flutter/commit/c885dd7476f057f9444c4f7151f93da214252792))
 - **FEAT**(postgrest): add computed fields and computed relationships to the typed table surface ([#1905](https://github.com/supabase/supabase-flutter/issues/1905)). ([69e46365](https://github.com/supabase/supabase-flutter/commit/69e4636557617f2ea6c85fba1e69fc0f56b5ec76))
 - **FEAT**(supabase_typegen): default the generated import to the Supabase package the project depends on ([#1904](https://github.com/supabase/supabase-flutter/issues/1904)). ([a5c20985](https://github.com/supabase/supabase-flutter/commit/a5c20985d30c8d4ae138c5f4f8d77c68505bb489))


## 2026-09-30

### Changes

---

Packages with breaking changes:

 - [`postgrest` - `v3.0.0-dev.8`](#postgrest---v300-dev8)
 - [`supabase` - `v3.0.0-dev.8`](#supabase---v300-dev8)
 - [`supabase_flutter` - `v3.0.0-dev.8`](#supabase_flutter---v300-dev8)
 - [`supabase_typegen` - `v0.5.0`](#supabase_typegen---v050)

Packages with other changes:

 - [`supabase_auth` - `v3.0.0-dev.7`](#supabase_auth---v300-dev7)
 - [`supabase_common` - `v3.0.0-dev.5`](#supabase_common---v300-dev5)
 - [`supabase_functions` - `v3.0.0-dev.6`](#supabase_functions---v300-dev6)
 - [`supabase_storage` - `v3.0.0-dev.6`](#supabase_storage---v300-dev6)
 - [`supabase_test` - `v0.4.2`](#supabase_test---v042)
 - [`iceberg` - `v0.1.4`](#iceberg---v014)
 - [`supabase_realtime` - `v3.0.0-dev.7`](#supabase_realtime---v300-dev7)
 - [`supabase_flutter_web_auth` - `v0.1.6`](#supabase_flutter_web_auth---v016)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_test` - `v0.4.2`
 - `iceberg` - `v0.1.4`
 - `supabase_realtime` - `v3.0.0-dev.7`
 - `supabase_flutter_web_auth` - `v0.1.6`

---

#### `postgrest` - `v3.0.0-dev.8`

 - **FIX**(postgrest): keep a client-level Prefer header on writes ([#1886](https://github.com/supabase/supabase-flutter/issues/1886)). ([7b2027ae](https://github.com/supabase/supabase-flutter/commit/7b2027ae519311e6176ad327c1d9431d3514ce28))
 - **FEAT**(postgrest): type the embedded rows of a relation ([#1891](https://github.com/supabase/supabase-flutter/issues/1891)). ([0281f352](https://github.com/supabase/supabase-flutter/commit/0281f3527490df26bf6ae28a5a09566a129e57c9))
 - **FEAT**(postgrest): select several columns of an embed ([#1890](https://github.com/supabase/supabase-flutter/issues/1890)). ([8741aae6](https://github.com/supabase/supabase-flutter/commit/8741aae62b54ecef919729cc92a2f5a561966e7a))
 - **FEAT**(supabase): surface the server request id on exceptions ([#1885](https://github.com/supabase/supabase-flutter/issues/1885)). ([e28a6ad3](https://github.com/supabase/supabase-flutter/commit/e28a6ad3db192a186e427724d1b50a8ffdaa51bc))
 - **BREAKING** **FEAT**(postgrest): type a partial select as a partial row instead of the full row ([#1897](https://github.com/supabase/supabase-flutter/issues/1897)). ([9378ac89](https://github.com/supabase/supabase-flutter/commit/9378ac891afb573f80992cea00dfb0efd73f583e))

#### `supabase` - `v3.0.0-dev.8`

 - **FIX**(supabase): drop trace headers when a redirect leaves the Supabase hosts ([#1895](https://github.com/supabase/supabase-flutter/issues/1895)). ([d9c0827d](https://github.com/supabase/supabase-flutter/commit/d9c0827dd94dff11ad8eaca108bd523fa1b4ce3a))
 - **DOCS**(supabase_flutter): document request ids and trace propagation ([#1887](https://github.com/supabase/supabase-flutter/issues/1887)). ([818479e7](https://github.com/supabase/supabase-flutter/commit/818479e7b8ed43039db710bd2c0b13279d238f0e))
 - **BREAKING** **REFACTOR**(supabase): require a traceContextProvider in TracePropagationOptions ([#1882](https://github.com/supabase/supabase-flutter/issues/1882)). ([d69f644d](https://github.com/supabase/supabase-flutter/commit/d69f644d47912e4d4e2be0bc5f374ed050d91d5e))
 - **BREAKING** **FEAT**(postgrest): type a partial select as a partial row instead of the full row ([#1897](https://github.com/supabase/supabase-flutter/issues/1897)). ([9378ac89](https://github.com/supabase/supabase-flutter/commit/9378ac891afb573f80992cea00dfb0efd73f583e))

#### `supabase_flutter` - `v3.0.0-dev.8`

 - **FIX**(supabase): drop trace headers when a redirect leaves the Supabase hosts ([#1895](https://github.com/supabase/supabase-flutter/issues/1895)). ([d9c0827d](https://github.com/supabase/supabase-flutter/commit/d9c0827dd94dff11ad8eaca108bd523fa1b4ce3a))
 - **FIX**(supabase_flutter): don't throw on deep links with malformed percent-encoding ([#1898](https://github.com/supabase/supabase-flutter/issues/1898)). ([ed23dea2](https://github.com/supabase/supabase-flutter/commit/ed23dea254172fecd1ee142b58ce334bfa64b899))
 - **FEAT**(supabase_flutter): add RealtimeLifecycleOptions to delay or skip the realtime disconnect on pause ([#1899](https://github.com/supabase/supabase-flutter/issues/1899)). ([52dcd2f4](https://github.com/supabase/supabase-flutter/commit/52dcd2f464db90b6a72b4583b1e6a599d65c8eb0))
 - **DOCS**(supabase_flutter): document request ids and trace propagation ([#1887](https://github.com/supabase/supabase-flutter/issues/1887)). ([818479e7](https://github.com/supabase/supabase-flutter/commit/818479e7b8ed43039db710bd2c0b13279d238f0e))
 - **BREAKING** **REFACTOR**(supabase): require a traceContextProvider in TracePropagationOptions ([#1882](https://github.com/supabase/supabase-flutter/issues/1882)). ([d69f644d](https://github.com/supabase/supabase-flutter/commit/d69f644d47912e4d4e2be0bc5f374ed050d91d5e))

#### `supabase_typegen` - `v0.5.0`

 - **FIX**(typegen): keep the document order of foreign keys when partitioning relationships ([#1894](https://github.com/supabase/supabase-flutter/issues/1894)). ([e1f4a83b](https://github.com/supabase/supabase-flutter/commit/e1f4a83b58e742067b831ffe0e496ae96ca02c69))
 - **FIX**(typegen): suffix a schema object named ArgumentError so the generated enums compile ([#1893](https://github.com/supabase/supabase-flutter/issues/1893)). ([03783d9e](https://github.com/supabase/supabase-flutter/commit/03783d9e203a4915a57cc6ea161e5fbef636372b))
 - **FIX**(supabase_typegen): order the view copies of a foreign key deterministically ([#1883](https://github.com/supabase/supabase-flutter/issues/1883)). ([6975f620](https://github.com/supabase/supabase-flutter/commit/6975f6205ae69b8c26e083a900dd5ae026f8d057))
 - **FEAT**(postgrest): type the embedded rows of a relation ([#1891](https://github.com/supabase/supabase-flutter/issues/1891)). ([0281f352](https://github.com/supabase/supabase-flutter/commit/0281f3527490df26bf6ae28a5a09566a129e57c9))
 - **BREAKING** **FEAT**(postgrest): type a partial select as a partial row instead of the full row ([#1897](https://github.com/supabase/supabase-flutter/issues/1897)). ([9378ac89](https://github.com/supabase/supabase-flutter/commit/9378ac891afb573f80992cea00dfb0efd73f583e))

#### `supabase_auth` - `v3.0.0-dev.7`

 - **FIX**(supabase): drop trace headers when a redirect leaves the Supabase hosts ([#1895](https://github.com/supabase/supabase-flutter/issues/1895)). ([d9c0827d](https://github.com/supabase/supabase-flutter/commit/d9c0827dd94dff11ad8eaca108bd523fa1b4ce3a))
 - **FIX**(supabase_flutter): don't throw on deep links with malformed percent-encoding ([#1898](https://github.com/supabase/supabase-flutter/issues/1898)). ([ed23dea2](https://github.com/supabase/supabase-flutter/commit/ed23dea254172fecd1ee142b58ce334bfa64b899))
 - **FEAT**(supabase): surface the server request id on exceptions ([#1885](https://github.com/supabase/supabase-flutter/issues/1885)). ([e28a6ad3](https://github.com/supabase/supabase-flutter/commit/e28a6ad3db192a186e427724d1b50a8ffdaa51bc))

#### `supabase_common` - `v3.0.0-dev.5`

 - **FEAT**(supabase): surface the server request id on exceptions ([#1885](https://github.com/supabase/supabase-flutter/issues/1885)). ([e28a6ad3](https://github.com/supabase/supabase-flutter/commit/e28a6ad3db192a186e427724d1b50a8ffdaa51bc))

#### `supabase_functions` - `v3.0.0-dev.6`

 - **FIX**(functions): decode response bodies that are not valid UTF-8 instead of throwing ([#1892](https://github.com/supabase/supabase-flutter/issues/1892)). ([56950108](https://github.com/supabase/supabase-flutter/commit/5695010858d22d57962e1e3bee434bf2a3ec14e1))
 - **FEAT**(supabase): surface the server request id on exceptions ([#1885](https://github.com/supabase/supabase-flutter/issues/1885)). ([e28a6ad3](https://github.com/supabase/supabase-flutter/commit/e28a6ad3db192a186e427724d1b50a8ffdaa51bc))

#### `supabase_storage` - `v3.0.0-dev.6`

 - **FEAT**(supabase): surface the server request id on exceptions ([#1885](https://github.com/supabase/supabase-flutter/issues/1885)). ([e28a6ad3](https://github.com/supabase/supabase-flutter/commit/e28a6ad3db192a186e427724d1b50a8ffdaa51bc))


## 2026-09-24

### Changes

---

Packages with breaking changes:

 - [`postgrest` - `v3.0.0-dev.7`](#postgrest---v300-dev7)
 - [`supabase_typegen` - `v0.4.0`](#supabase_typegen---v040)

Packages with other changes:

 - [`supabase` - `v3.0.0-dev.7`](#supabase---v300-dev7)
 - [`supabase_flutter` - `v3.0.0-dev.7`](#supabase_flutter---v300-dev7)
 - [`supabase_test` - `v0.4.1`](#supabase_test---v041)
 - [`supabase_flutter_web_auth` - `v0.1.5`](#supabase_flutter_web_auth---v015)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_flutter` - `v3.0.0-dev.7`
 - `supabase_test` - `v0.4.1`
 - `supabase_flutter_web_auth` - `v0.1.5`

---

#### `postgrest` - `v3.0.0-dev.7`

 - **FIX**(postgrest): escape reserved characters in quantified pattern lists ([#1869](https://github.com/supabase/supabase-flutter/issues/1869)). ([8871b84b](https://github.com/supabase/supabase-flutter/commit/8871b84bff342083be1cc788c303f56577e8da2f))
 - **BREAKING** **FEAT**(typegen): map date, time and interval columns to PostgrestDate, PostgrestTime and PostgrestInterval ([#1875](https://github.com/supabase/supabase-flutter/issues/1875)). ([443190b2](https://github.com/supabase/supabase-flutter/commit/443190b2a0332d09e2eea2cf591d00e89646a1dc))
 - **BREAKING** **FEAT**(typegen): map pgvector columns to List<double> instead of Object? ([#1873](https://github.com/supabase/supabase-flutter/issues/1873)). ([74a957fd](https://github.com/supabase/supabase-flutter/commit/74a957fdf04968a0e7f9bbc43bdeb9f1b5dbca8a))

#### `supabase_typegen` - `v0.4.0`

 - **FIX**(supabase_typegen): format generated code for language version 3.8 ([#1874](https://github.com/supabase/supabase-flutter/issues/1874)). ([787b43f9](https://github.com/supabase/supabase-flutter/commit/787b43f911720fecad70964fb1c491ec09e26ace))
 - **BREAKING** **FEAT**(typegen): convert array elements the way their scalar columns are converted ([#1876](https://github.com/supabase/supabase-flutter/issues/1876)). ([727b82cc](https://github.com/supabase/supabase-flutter/commit/727b82ccc9e03a04b168080ffb30e5ad46c318fe))
 - **BREAKING** **FEAT**(typegen): map date, time and interval columns to PostgrestDate, PostgrestTime and PostgrestInterval ([#1875](https://github.com/supabase/supabase-flutter/issues/1875)). ([443190b2](https://github.com/supabase/supabase-flutter/commit/443190b2a0332d09e2eea2cf591d00e89646a1dc))
 - **BREAKING** **FEAT**(typegen): map pgvector columns to List<double> instead of Object? ([#1873](https://github.com/supabase/supabase-flutter/issues/1873)). ([74a957fd](https://github.com/supabase/supabase-flutter/commit/74a957fdf04968a0e7f9bbc43bdeb9f1b5dbca8a))

#### `supabase` - `v3.0.0-dev.7`

 - **FIX**(supabase): keep traceparent on unsampled traces ([#1870](https://github.com/supabase/supabase-flutter/issues/1870)). ([dde7a7df](https://github.com/supabase/supabase-flutter/commit/dde7a7dfaff3456c36a48957a6ebb807148e05ff))
 - **FEAT**(supabase): warn when trace propagation attaches no headers ([#1872](https://github.com/supabase/supabase-flutter/issues/1872)). ([05ea0d97](https://github.com/supabase/supabase-flutter/commit/05ea0d9728ab2e9b4ffb47a82f5766d0a7e74d18))
 - **FEAT**(supabase): add TraceContext.fromCarrier and TraceContext.w3c ([#1871](https://github.com/supabase/supabase-flutter/issues/1871)). ([9faf7d82](https://github.com/supabase/supabase-flutter/commit/9faf7d82c1fdefa2392d9c3270364823f7ef2262))


## 2026-09-21

### Changes

---

Packages with breaking changes:

 - [`postgrest` - `v3.0.0-dev.6`](#postgrest---v300-dev6)
 - [`supabase` - `v3.0.0-dev.6`](#supabase---v300-dev6)
 - [`supabase_auth` - `v3.0.0-dev.6`](#supabase_auth---v300-dev6)
 - [`supabase_common` - `v3.0.0-dev.4`](#supabase_common---v300-dev4)
 - [`supabase_flutter` - `v3.0.0-dev.6`](#supabase_flutter---v300-dev6)
 - [`supabase_test` - `v0.4.0`](#supabase_test---v040)
 - [`supabase_typegen` - `v0.3.0`](#supabase_typegen---v030)

Packages with other changes:

 - [`supabase_functions` - `v3.0.0-dev.5`](#supabase_functions---v300-dev5)
 - [`supabase_realtime` - `v3.0.0-dev.6`](#supabase_realtime---v300-dev6)
 - [`supabase_storage` - `v3.0.0-dev.5`](#supabase_storage---v300-dev5)
 - [`iceberg` - `v0.1.3`](#iceberg---v013)
 - [`supabase_flutter_web_auth` - `v0.1.4`](#supabase_flutter_web_auth---v014)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `iceberg` - `v0.1.3`
 - `supabase_flutter_web_auth` - `v0.1.4`

---

#### `postgrest` - `v3.0.0-dev.6`

 - **REFACTOR**: prune redundant comments that restate the code below them ([#1852](https://github.com/supabase/supabase-flutter/issues/1852)). ([465b18ea](https://github.com/supabase/supabase-flutter/commit/465b18ea11bd6128e548cb9a55c35757feb6f041))
 - **BREAKING** **FIX**(typegen): map bytea columns to Uint8List instead of String ([#1866](https://github.com/supabase/supabase-flutter/issues/1866)). ([2bb3ff02](https://github.com/supabase/supabase-flutter/commit/2bb3ff027968c4a590182876da03822a4104a375))
 - **BREAKING** **FIX**(postgrest): disallow filters chained after insert() and upsert() ([#1865](https://github.com/supabase/supabase-flutter/issues/1865)). ([86621a3f](https://github.com/supabase/supabase-flutter/commit/86621a3f76f84f01a9bb718667ee6e9b75093470))
 - **BREAKING** **FEAT**(postgrest): execute typed table builders through a PostgrestTableExecutor and add SupabaseClientPlugin ([#1857](https://github.com/supabase/supabase-flutter/issues/1857)). ([3ecb09b1](https://github.com/supabase/supabase-flutter/commit/3ecb09b1ad2013277282b5f0c694f2272132a355))
 - **BREAKING** **FEAT**(typegen): generate types for every exposed schema and route typed tables to their schema ([#1861](https://github.com/supabase/supabase-flutter/issues/1861)). ([6f9e716b](https://github.com/supabase/supabase-flutter/commit/6f9e716b9a55d8bf64ccad1829ee77bdbfc87caa))
 - **BREAKING** **FEAT**(postgrest): carry primary keys and relation columns on PostgrestTable and emit them from typegen ([#1859](https://github.com/supabase/supabase-flutter/issues/1859)). ([04ce54cf](https://github.com/supabase/supabase-flutter/commit/04ce54cfb96f64d69e1670522f2ef68183a7feb9))

#### `supabase` - `v3.0.0-dev.6`

 - **BREAKING** **FEAT**(postgrest): execute typed table builders through a PostgrestTableExecutor and add SupabaseClientPlugin ([#1857](https://github.com/supabase/supabase-flutter/issues/1857)). ([3ecb09b1](https://github.com/supabase/supabase-flutter/commit/3ecb09b1ad2013277282b5f0c694f2272132a355))
 - **BREAKING** **FEAT**(typegen): generate types for every exposed schema and route typed tables to their schema ([#1861](https://github.com/supabase/supabase-flutter/issues/1861)). ([6f9e716b](https://github.com/supabase/supabase-flutter/commit/6f9e716b9a55d8bf64ccad1829ee77bdbfc87caa))
 - **BREAKING** **FEAT**(postgrest): carry primary keys and relation columns on PostgrestTable and emit them from typegen ([#1859](https://github.com/supabase/supabase-flutter/issues/1859)). ([04ce54cf](https://github.com/supabase/supabase-flutter/commit/04ce54cfb96f64d69e1670522f2ef68183a7feb9))
 - **BREAKING** **FEAT**(supabase): keep idle connections open for 60 seconds by default ([#1855](https://github.com/supabase/supabase-flutter/issues/1855)). ([db7f5cc9](https://github.com/supabase/supabase-flutter/commit/db7f5cc954fed323da10ec13030f8d5c26581fe8))

#### `supabase_auth` - `v3.0.0-dev.6`

 - **REFACTOR**: prune redundant comments that restate the code below them ([#1852](https://github.com/supabase/supabase-flutter/issues/1852)). ([465b18ea](https://github.com/supabase/supabase-flutter/commit/465b18ea11bd6128e548cb9a55c35757feb6f041))
 - **FIX**(auth): report a malformed expires_in as an AuthException ([#1863](https://github.com/supabase/supabase-flutter/issues/1863)). ([530afa43](https://github.com/supabase/supabase-flutter/commit/530afa438499ad2dfef23f34a0b5e1129498d871))
 - **FIX**(auth): list OAuth clients when the project has none ([#1860](https://github.com/supabase/supabase-flutter/issues/1860)). ([0955f37d](https://github.com/supabase/supabase-flutter/commit/0955f37d00c9789452ac51a263a57bfd405cbe1d))
 - **FEAT**(auth): expose logoUri on the admin OAuth client types ([#1856](https://github.com/supabase/supabase-flutter/issues/1856)). ([85046a44](https://github.com/supabase/supabase-flutter/commit/85046a4456f52fade2d5ad42a731f6b27d6d6df0))
 - **BREAKING** **FIX**(auth): parse OAuth clients without a name ([#1854](https://github.com/supabase/supabase-flutter/issues/1854)). ([8d7754c0](https://github.com/supabase/supabase-flutter/commit/8d7754c0a66a8e6f9a2e38a5bf37eda8a3b6c227))

#### `supabase_common` - `v3.0.0-dev.4`

 - **BREAKING** **FEAT**(supabase): keep idle connections open for 60 seconds by default ([#1855](https://github.com/supabase/supabase-flutter/issues/1855)). ([db7f5cc9](https://github.com/supabase/supabase-flutter/commit/db7f5cc954fed323da10ec13030f8d5c26581fe8))

#### `supabase_flutter` - `v3.0.0-dev.6`

 - **REFACTOR**: prune redundant comments that restate the code below them ([#1852](https://github.com/supabase/supabase-flutter/issues/1852)). ([465b18ea](https://github.com/supabase/supabase-flutter/commit/465b18ea11bd6128e548cb9a55c35757feb6f041))
 - **BREAKING** **FEAT**(postgrest): execute typed table builders through a PostgrestTableExecutor and add SupabaseClientPlugin ([#1857](https://github.com/supabase/supabase-flutter/issues/1857)). ([3ecb09b1](https://github.com/supabase/supabase-flutter/commit/3ecb09b1ad2013277282b5f0c694f2272132a355))
 - **BREAKING** **FEAT**(supabase): keep idle connections open for 60 seconds by default ([#1855](https://github.com/supabase/supabase-flutter/issues/1855)). ([db7f5cc9](https://github.com/supabase/supabase-flutter/commit/db7f5cc954fed323da10ec13030f8d5c26581fe8))

#### `supabase_test` - `v0.4.0`

 - **BREAKING** **FEAT**(postgrest): execute typed table builders through a PostgrestTableExecutor and add SupabaseClientPlugin ([#1857](https://github.com/supabase/supabase-flutter/issues/1857)). ([3ecb09b1](https://github.com/supabase/supabase-flutter/commit/3ecb09b1ad2013277282b5f0c694f2272132a355))
 - **BREAKING** **FEAT**(postgrest): carry primary keys and relation columns on PostgrestTable and emit them from typegen ([#1859](https://github.com/supabase/supabase-flutter/issues/1859)). ([04ce54cf](https://github.com/supabase/supabase-flutter/commit/04ce54cfb96f64d69e1670522f2ef68183a7feb9))

#### `supabase_typegen` - `v0.3.0`

 - **FIX**(supabase_typegen): look up the configuration from an explicit directory ([#1867](https://github.com/supabase/supabase-flutter/issues/1867)). ([d0cee6c0](https://github.com/supabase/supabase-flutter/commit/d0cee6c0878ea43170982e6a505f7a422feac5f7))
 - **BREAKING** **FIX**(typegen): map bytea columns to Uint8List instead of String ([#1866](https://github.com/supabase/supabase-flutter/issues/1866)). ([2bb3ff02](https://github.com/supabase/supabase-flutter/commit/2bb3ff027968c4a590182876da03822a4104a375))
 - **BREAKING** **FEAT**(typegen): generate types for every exposed schema and route typed tables to their schema ([#1861](https://github.com/supabase/supabase-flutter/issues/1861)). ([6f9e716b](https://github.com/supabase/supabase-flutter/commit/6f9e716b9a55d8bf64ccad1829ee77bdbfc87caa))
 - **BREAKING** **FEAT**(postgrest): carry primary keys and relation columns on PostgrestTable and emit them from typegen ([#1859](https://github.com/supabase/supabase-flutter/issues/1859)). ([04ce54cf](https://github.com/supabase/supabase-flutter/commit/04ce54cfb96f64d69e1670522f2ef68183a7feb9))

#### `supabase_functions` - `v3.0.0-dev.5`

 - **REFACTOR**: prune redundant comments that restate the code below them ([#1852](https://github.com/supabase/supabase-flutter/issues/1852)). ([465b18ea](https://github.com/supabase/supabase-flutter/commit/465b18ea11bd6128e548cb9a55c35757feb6f041))

#### `supabase_realtime` - `v3.0.0-dev.6`

 - **REFACTOR**: prune redundant comments that restate the code below them ([#1852](https://github.com/supabase/supabase-flutter/issues/1852)). ([465b18ea](https://github.com/supabase/supabase-flutter/commit/465b18ea11bd6128e548cb9a55c35757feb6f041))

#### `supabase_storage` - `v3.0.0-dev.5`

 - **REFACTOR**: prune redundant comments that restate the code below them ([#1852](https://github.com/supabase/supabase-flutter/issues/1852)). ([465b18ea](https://github.com/supabase/supabase-flutter/commit/465b18ea11bd6128e548cb9a55c35757feb6f041))


## 2026-09-17

### Changes

---

Packages with breaking changes:

 - [`postgrest` - `v3.0.0-dev.5`](#postgrest---v300-dev5)
 - [`supabase` - `v3.0.0-dev.5`](#supabase---v300-dev5)
 - [`supabase_auth` - `v3.0.0-dev.5`](#supabase_auth---v300-dev5)
 - [`supabase_flutter` - `v3.0.0-dev.5`](#supabase_flutter---v300-dev5)
 - [`supabase_realtime` - `v3.0.0-dev.5`](#supabase_realtime---v300-dev5)
 - [`supabase_test` - `v0.3.0`](#supabase_test---v030)
 - [`supabase_typegen` - `v0.2.0`](#supabase_typegen---v020)

Packages with other changes:

 - [`supabase_flutter_web_auth` - `v0.1.3`](#supabase_flutter_web_auth---v013)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_flutter_web_auth` - `v0.1.3`

---

#### `postgrest` - `v3.0.0-dev.5`

 - **FIX**(postgrest): build the typed transform builder with the row converter ([#1850](https://github.com/supabase/supabase-flutter/issues/1850)). ([b9dee7bf](https://github.com/supabase/supabase-flutter/commit/b9dee7bfdae57826aaa5b6e003af527baab0042b))
 - **FEAT**(postgrest): add csv, explain, head, dryRun, stripNulls, maxAffected and geojson to the typed transform builder ([#1848](https://github.com/supabase/supabase-flutter/issues/1848)). ([85fd4534](https://github.com/supabase/supabase-flutter/commit/85fd453407695f5841d18f6530f9c8060d9aee32))
 - **BREAKING** **FEAT**(postgrest): only accept the table's Insert and Update types on the typed builder ([#1849](https://github.com/supabase/supabase-flutter/issues/1849)). ([333cc5c3](https://github.com/supabase/supabase-flutter/commit/333cc5c3df57c76a40530437f8415b7621b761bd))

#### `supabase` - `v3.0.0-dev.5`

 - **BREAKING** **FEAT**(postgrest): only accept the table's Insert and Update types on the typed builder ([#1849](https://github.com/supabase/supabase-flutter/issues/1849)). ([333cc5c3](https://github.com/supabase/supabase-flutter/commit/333cc5c3df57c76a40530437f8415b7621b761bd))

#### `supabase_auth` - `v3.0.0-dev.5`

 - **FIX**(auth): parse OAuth authorization details for users without an email ([#1844](https://github.com/supabase/supabase-flutter/issues/1844)). ([a3a75590](https://github.com/supabase/supabase-flutter/commit/a3a755908f35b2b52bfd05560960ebc596807891))
 - **BREAKING** **REFACTOR**(auth): make AuthState a sealed class with per-event payloads ([#1846](https://github.com/supabase/supabase-flutter/issues/1846)). ([66bc828d](https://github.com/supabase/supabase-flutter/commit/66bc828dae8d134cc97c0f04ef64b6b24eac4722))
 - **BREAKING** **REFACTOR**(auth): return Session from the auth methods that always issue one ([#1845](https://github.com/supabase/supabase-flutter/issues/1845)). ([b63898ea](https://github.com/supabase/supabase-flutter/commit/b63898ead6223941da0f7bb4b7437092c59377d7))
 - **BREAKING** **REFACTOR**: type the user metadata and realtime connection parameters ([#1843](https://github.com/supabase/supabase-flutter/issues/1843)). ([3afb0dfc](https://github.com/supabase/supabase-flutter/commit/3afb0dfc5e1c197fb6bf51e750f997537f9358eb))

#### `supabase_flutter` - `v3.0.0-dev.5`

 - **BREAKING** **REFACTOR**(auth): make AuthState a sealed class with per-event payloads ([#1846](https://github.com/supabase/supabase-flutter/issues/1846)). ([66bc828d](https://github.com/supabase/supabase-flutter/commit/66bc828dae8d134cc97c0f04ef64b6b24eac4722))
 - **BREAKING** **REFACTOR**(auth): return Session from the auth methods that always issue one ([#1845](https://github.com/supabase/supabase-flutter/issues/1845)). ([b63898ea](https://github.com/supabase/supabase-flutter/commit/b63898ead6223941da0f7bb4b7437092c59377d7))

#### `supabase_realtime` - `v3.0.0-dev.5`

 - **BREAKING** **REFACTOR**: type the user metadata and realtime connection parameters ([#1843](https://github.com/supabase/supabase-flutter/issues/1843)). ([3afb0dfc](https://github.com/supabase/supabase-flutter/commit/3afb0dfc5e1c197fb6bf51e750f997537f9358eb))

#### `supabase_test` - `v0.3.0`

 - **BREAKING** **REFACTOR**(auth): return Session from the auth methods that always issue one ([#1845](https://github.com/supabase/supabase-flutter/issues/1845)). ([b63898ea](https://github.com/supabase/supabase-flutter/commit/b63898ead6223941da0f7bb4b7437092c59377d7))
 - **BREAKING** **FEAT**(postgrest): only accept the table's Insert and Update types on the typed builder ([#1849](https://github.com/supabase/supabase-flutter/issues/1849)). ([333cc5c3](https://github.com/supabase/supabase-flutter/commit/333cc5c3df57c76a40530437f8415b7621b761bd))

#### `supabase_typegen` - `v0.2.0`

 - **BREAKING** **FEAT**(postgrest): only accept the table's Insert and Update types on the typed builder ([#1849](https://github.com/supabase/supabase-flutter/issues/1849)). ([333cc5c3](https://github.com/supabase/supabase-flutter/commit/333cc5c3df57c76a40530437f8415b7621b761bd))


## 2026-09-15

### Changes

---

Packages with breaking changes:

 - [`supabase_common` - `v3.0.0-dev.3`](#supabase_common---v300-dev3)
 - [`supabase_storage` - `v3.0.0-dev.4`](#supabase_storage---v300-dev4)

Packages with other changes:

 - [`postgrest` - `v3.0.0-dev.4`](#postgrest---v300-dev4)
 - [`supabase_flutter` - `v3.0.0-dev.4`](#supabase_flutter---v300-dev4)
 - [`supabase_test` - `v0.2.1`](#supabase_test---v021)
 - [`supabase_typegen` - `v0.1.4`](#supabase_typegen---v014)
 - [`supabase` - `v3.0.0-dev.4`](#supabase---v300-dev4)
 - [`supabase_functions` - `v3.0.0-dev.4`](#supabase_functions---v300-dev4)
 - [`iceberg` - `v0.1.2`](#iceberg---v012)
 - [`supabase_auth` - `v3.0.0-dev.4`](#supabase_auth---v300-dev4)
 - [`supabase_realtime` - `v3.0.0-dev.4`](#supabase_realtime---v300-dev4)
 - [`supabase_flutter_web_auth` - `v0.1.2`](#supabase_flutter_web_auth---v012)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v3.0.0-dev.4`
 - `supabase_functions` - `v3.0.0-dev.4`
 - `iceberg` - `v0.1.2`
 - `supabase_auth` - `v3.0.0-dev.4`
 - `supabase_realtime` - `v3.0.0-dev.4`
 - `supabase_flutter_web_auth` - `v0.1.2`

---

#### `supabase_common` - `v3.0.0-dev.3`

 - **BREAKING** **FEAT**(storage): abort in-flight uploads and downloads via abortSignal ([#1831](https://github.com/supabase/supabase-flutter/issues/1831)). ([3c9d92e3](https://github.com/supabase/supabase-flutter/commit/3c9d92e31b29f16eca51b7bb1e1528436367c3eb))

#### `supabase_storage` - `v3.0.0-dev.4`

 - **FIX**(storage): require a hostname label boundary before rewriting to the storage host ([#1838](https://github.com/supabase/supabase-flutter/issues/1838)). ([8ecbc4b2](https://github.com/supabase/supabase-flutter/commit/8ecbc4b2b6ee9376d3508d92b5428111d2705a89))
 - **FEAT**(storage): add file versioning and bucket lifecycle policies ([#1834](https://github.com/supabase/supabase-flutter/issues/1834)). ([564576ad](https://github.com/supabase/supabase-flutter/commit/564576adb75ada73b2f68573a0dfa82b5a91c3f1))
 - **BREAKING** **FEAT**(storage): abort in-flight uploads and downloads via abortSignal ([#1831](https://github.com/supabase/supabase-flutter/issues/1831)). ([3c9d92e3](https://github.com/supabase/supabase-flutter/commit/3c9d92e31b29f16eca51b7bb1e1528436367c3eb))

#### `postgrest` - `v3.0.0-dev.4`

 - **REFACTOR**(postgrest): build the typed builders on PostgrestBuilder<T> ([#1836](https://github.com/supabase/supabase-flutter/issues/1836)). ([08616c76](https://github.com/supabase/supabase-flutter/commit/08616c76197317ea187ea811746838114a3d95f6))

#### `supabase_flutter` - `v3.0.0-dev.4`

 - **FEAT**(supabase_flutter): Android Restore Credentials on top of passkeys ([#1824](https://github.com/supabase/supabase-flutter/issues/1824)). ([68293591](https://github.com/supabase/supabase-flutter/commit/68293591cfdbbf52d8333302a05f40bff69274ca))

#### `supabase_test` - `v0.2.1`

 - **FEAT**(storage): add file versioning and bucket lifecycle policies ([#1834](https://github.com/supabase/supabase-flutter/issues/1834)). ([564576ad](https://github.com/supabase/supabase-flutter/commit/564576adb75ada73b2f68573a0dfa82b5a91c3f1))

#### `supabase_typegen` - `v0.1.4`

 - **FEAT**(supabase_typegen): introspect the database through the Supabase CLI ([#1837](https://github.com/supabase/supabase-flutter/issues/1837)). ([78d0f7aa](https://github.com/supabase/supabase-flutter/commit/78d0f7aae4e35799883bd8a4219b6b2e86d166fc))


## 2026-09-11

### Changes

---

Packages with breaking changes:

 - [`postgrest` - `v3.0.0-dev.3`](#postgrest---v300-dev3)
 - [`supabase` - `v3.0.0-dev.3`](#supabase---v300-dev3)
 - [`supabase_auth` - `v3.0.0-dev.3`](#supabase_auth---v300-dev3)
 - [`supabase_common` - `v3.0.0-dev.2`](#supabase_common---v300-dev2)
 - [`supabase_flutter` - `v3.0.0-dev.3`](#supabase_flutter---v300-dev3)
 - [`supabase_test` - `v0.2.0`](#supabase_test---v020)

Packages with other changes:

 - [`iceberg` - `v0.1.1`](#iceberg---v011)
 - [`supabase_flutter_web_auth` - `v0.1.1`](#supabase_flutter_web_auth---v011)
 - [`supabase_functions` - `v3.0.0-dev.3`](#supabase_functions---v300-dev3)
 - [`supabase_realtime` - `v3.0.0-dev.3`](#supabase_realtime---v300-dev3)
 - [`supabase_storage` - `v3.0.0-dev.3`](#supabase_storage---v300-dev3)
 - [`supabase_typegen` - `v0.1.3`](#supabase_typegen---v013)

---

#### `postgrest` - `v3.0.0-dev.3`

 - **REFACTOR**(postgrest): remove the TableColumn filter surface ([#1796](https://github.com/supabase/supabase-flutter/issues/1796)). ([c065b446](https://github.com/supabase/supabase-flutter/commit/c065b446690cce75dd72359acbdf1e94b917ac56))
 - **REFACTOR**: rename supabase_testing to supabase_test ([#1812](https://github.com/supabase/supabase-flutter/issues/1812)). ([1e15663d](https://github.com/supabase/supabase-flutter/commit/1e15663dbe8c673866f2e23191e185297dd4ae01))
 - **FEAT**(postgrest): add typed ranges to the column-expression surface ([#1808](https://github.com/supabase/supabase-flutter/issues/1808)). ([5ad78b9e](https://github.com/supabase/supabase-flutter/commit/5ad78b9e42afd618b0a67e0bdc0c3f2f203f8df6))
 - **FEAT**(postgrest): add embedded relations to the column namespace ([#1799](https://github.com/supabase/supabase-flutter/issues/1799)). ([fc2e77cc](https://github.com/supabase/supabase-flutter/commit/fc2e77cc8b7525cf921ae3e0d9d2539d6f142d2a))
 - **FEAT**(postgrest): add aggregate functions as select-only expressions ([#1798](https://github.com/supabase/supabase-flutter/issues/1798)). ([4fb306e3](https://github.com/supabase/supabase-flutter/commit/4fb306e3188d6fdb6a776d4534936ca841a37a9e))
 - **FEAT**(postgrest): add casts and JSON paths as column expressions ([#1797](https://github.com/supabase/supabase-flutter/issues/1797)). ([da48c368](https://github.com/supabase/supabase-flutter/commit/da48c368bf02c4fa1373da0ea16d67d99d59c238))
 - **FEAT**(postgrest): route where, order and select through column expressions ([#1795](https://github.com/supabase/supabase-flutter/issues/1795)). ([2c350e5d](https://github.com/supabase/supabase-flutter/commit/2c350e5d29cdfc31370f56850d1a61f8ef10316e))
 - **FEAT**(postgrest): add the remaining filter operators ([#1794](https://github.com/supabase/supabase-flutter/issues/1794)). ([78ddf55f](https://github.com/supabase/supabase-flutter/commit/78ddf55fe5c0ecfff64714a43665d90249d53fcf))
 - **FEAT**(postgrest): add column expressions and the filter tree ([#1793](https://github.com/supabase/supabase-flutter/issues/1793)). ([93be263b](https://github.com/supabase/supabase-flutter/commit/93be263b80461987579e852db74ecb9fbd0aa88a))
 - **BREAKING** **REFACTOR**(postgrest): collapse the builder generics and wrapper types ([#1826](https://github.com/supabase/supabase-flutter/issues/1826)). ([81168d7f](https://github.com/supabase/supabase-flutter/commit/81168d7fc6c1e763df2ec0b979536b96d3ed17d1))

#### `supabase` - `v3.0.0-dev.3`

 - **REFACTOR**(postgrest): remove the TableColumn filter surface ([#1796](https://github.com/supabase/supabase-flutter/issues/1796)). ([c065b446](https://github.com/supabase/supabase-flutter/commit/c065b446690cce75dd72359acbdf1e94b917ac56))
 - **REFACTOR**: rename supabase_testing to supabase_test ([#1812](https://github.com/supabase/supabase-flutter/issues/1812)). ([1e15663d](https://github.com/supabase/supabase-flutter/commit/1e15663dbe8c673866f2e23191e185297dd4ae01))
 - **FEAT**(supabase_flutter): pluggable OAuth launcher + opt-in supabase_flutter_web_auth ([#1807](https://github.com/supabase/supabase-flutter/issues/1807)). ([cdee3646](https://github.com/supabase/supabase-flutter/commit/cdee3646fc6c72f98816274270b977f04cb12c05))
 - **FEAT**(postgrest): add casts and JSON paths as column expressions ([#1797](https://github.com/supabase/supabase-flutter/issues/1797)). ([da48c368](https://github.com/supabase/supabase-flutter/commit/da48c368bf02c4fa1373da0ea16d67d99d59c238))
 - **FEAT**(postgrest): route where, order and select through column expressions ([#1795](https://github.com/supabase/supabase-flutter/issues/1795)). ([2c350e5d](https://github.com/supabase/supabase-flutter/commit/2c350e5d29cdfc31370f56850d1a61f8ef10316e))
 - **BREAKING** **FIX**(auth): only open the broadcast channel when the session is persisted ([#1804](https://github.com/supabase/supabase-flutter/issues/1804)). ([f7b993a8](https://github.com/supabase/supabase-flutter/commit/f7b993a827deb98ab0356f0eef45eba4b7c8b345))
 - **BREAKING** **FEAT**(auth): let AuthClient own session persistence through one storage ([#1805](https://github.com/supabase/supabase-flutter/issues/1805)). ([a587f5af](https://github.com/supabase/supabase-flutter/commit/a587f5afbeee19ae069722b6b6a39b6c22dfb2c5))

#### `supabase_auth` - `v3.0.0-dev.3`

 - **REFACTOR**: rename supabase_testing to supabase_test ([#1812](https://github.com/supabase/supabase-flutter/issues/1812)). ([1e15663d](https://github.com/supabase/supabase-flutter/commit/1e15663dbe8c673866f2e23191e185297dd4ae01))
 - **FEAT**(supabase_flutter): pluggable OAuth launcher + opt-in supabase_flutter_web_auth ([#1807](https://github.com/supabase/supabase-flutter/issues/1807)). ([cdee3646](https://github.com/supabase/supabase-flutter/commit/cdee3646fc6c72f98816274270b977f04cb12c05))
 - **FEAT**(auth): add MFA recovery codes API ([#1800](https://github.com/supabase/supabase-flutter/issues/1800)). ([44252904](https://github.com/supabase/supabase-flutter/commit/4425290426f28ba4cbb1e1d54b8d24e8fb02bcc0))
 - **BREAKING** **FIX**(auth): only open the broadcast channel when the session is persisted ([#1804](https://github.com/supabase/supabase-flutter/issues/1804)). ([f7b993a8](https://github.com/supabase/supabase-flutter/commit/f7b993a827deb98ab0356f0eef45eba4b7c8b345))
 - **BREAKING** **FEAT**(auth): let AuthClient own session persistence through one storage ([#1805](https://github.com/supabase/supabase-flutter/issues/1805)). ([a587f5af](https://github.com/supabase/supabase-flutter/commit/a587f5afbeee19ae069722b6b6a39b6c22dfb2c5))

#### `supabase_common` - `v3.0.0-dev.2`

 - **DOCS**(supabase_common): enable public_member_api_docs ([#1770](https://github.com/supabase/supabase-flutter/issues/1770)). ([f0cda0f0](https://github.com/supabase/supabase-flutter/commit/f0cda0f0278a65c30d741d45b6c26bfc90d81a4c))
 - **BREAKING** **FEAT**(auth): let AuthClient own session persistence through one storage ([#1805](https://github.com/supabase/supabase-flutter/issues/1805)). ([a587f5af](https://github.com/supabase/supabase-flutter/commit/a587f5afbeee19ae069722b6b6a39b6c22dfb2c5))

#### `supabase_flutter` - `v3.0.0-dev.3`

 - **REFACTOR**: rename supabase_testing to supabase_test ([#1812](https://github.com/supabase/supabase-flutter/issues/1812)). ([1e15663d](https://github.com/supabase/supabase-flutter/commit/1e15663dbe8c673866f2e23191e185297dd4ae01))
 - **FEAT**(supabase_flutter): pluggable OAuth launcher + opt-in supabase_flutter_web_auth ([#1807](https://github.com/supabase/supabase-flutter/issues/1807)). ([cdee3646](https://github.com/supabase/supabase-flutter/commit/cdee3646fc6c72f98816274270b977f04cb12c05))
 - **FEAT**(supabase_flutter): test initialization helper for widget tests ([#1819](https://github.com/supabase/supabase-flutter/issues/1819)). ([4136f0e4](https://github.com/supabase/supabase-flutter/commit/4136f0e4f765e2ec98fe13e7c8ebe5603407814d))
 - **BREAKING** **FIX**(auth): only open the broadcast channel when the session is persisted ([#1804](https://github.com/supabase/supabase-flutter/issues/1804)). ([f7b993a8](https://github.com/supabase/supabase-flutter/commit/f7b993a827deb98ab0356f0eef45eba4b7c8b345))
 - **BREAKING** **FEAT**(auth): let AuthClient own session persistence through one storage ([#1805](https://github.com/supabase/supabase-flutter/issues/1805)). ([a587f5af](https://github.com/supabase/supabase-flutter/commit/a587f5afbeee19ae069722b6b6a39b6c22dfb2c5))

#### `supabase_test` - `v0.2.0`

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

#### `iceberg` - `v0.1.1`

 - **REFACTOR**: rename supabase_testing to supabase_test ([#1812](https://github.com/supabase/supabase-flutter/issues/1812)). ([1e15663d](https://github.com/supabase/supabase-flutter/commit/1e15663dbe8c673866f2e23191e185297dd4ae01))

#### `supabase_flutter_web_auth` - `v0.1.1`

 - **FEAT**(supabase_flutter): pluggable OAuth launcher + opt-in supabase_flutter_web_auth ([#1807](https://github.com/supabase/supabase-flutter/issues/1807)). ([cdee3646](https://github.com/supabase/supabase-flutter/commit/cdee3646fc6c72f98816274270b977f04cb12c05))

#### `supabase_functions` - `v3.0.0-dev.3`

 - **REFACTOR**: rename supabase_testing to supabase_test ([#1812](https://github.com/supabase/supabase-flutter/issues/1812)). ([1e15663d](https://github.com/supabase/supabase-flutter/commit/1e15663dbe8c673866f2e23191e185297dd4ae01))

#### `supabase_realtime` - `v3.0.0-dev.3`

 - **REFACTOR**: rename supabase_testing to supabase_test ([#1812](https://github.com/supabase/supabase-flutter/issues/1812)). ([1e15663d](https://github.com/supabase/supabase-flutter/commit/1e15663dbe8c673866f2e23191e185297dd4ae01))
 - **FIX**(realtime): cancel the pending timeout when a push is resent ([#1822](https://github.com/supabase/supabase-flutter/issues/1822)). ([a0d181de](https://github.com/supabase/supabase-flutter/commit/a0d181debd838c08418cee658d978ceb22afa90b))

#### `supabase_storage` - `v3.0.0-dev.3`

 - **REFACTOR**: rename supabase_testing to supabase_test ([#1812](https://github.com/supabase/supabase-flutter/issues/1812)). ([1e15663d](https://github.com/supabase/supabase-flutter/commit/1e15663dbe8c673866f2e23191e185297dd4ae01))

#### `supabase_typegen` - `v0.1.3`

 - **FEAT**(supabase_typegen): emit relation members from foreign key metadata ([#1809](https://github.com/supabase/supabase-flutter/issues/1809)). ([9efd2d19](https://github.com/supabase/supabase-flutter/commit/9efd2d194012868cb85017f89a0b0a465fd81826))
 - **FEAT**(postgrest): add typed ranges to the column-expression surface ([#1808](https://github.com/supabase/supabase-flutter/issues/1808)). ([5ad78b9e](https://github.com/supabase/supabase-flutter/commit/5ad78b9e42afd618b0a67e0bdc0c3f2f203f8df6))
 - **FEAT**(postgrest): route where, order and select through column expressions ([#1795](https://github.com/supabase/supabase-flutter/issues/1795)). ([2c350e5d](https://github.com/supabase/supabase-flutter/commit/2c350e5d29cdfc31370f56850d1a61f8ef10316e))


## 2026-09-01

### Changes

---

Packages with breaking changes:

 - [`supabase` - `v3.0.0-dev.2`](#supabase---v300-dev2)
 - [`supabase_auth` - `v3.0.0-dev.2`](#supabase_auth---v300-dev2)
 - [`supabase_functions` - `v3.0.0-dev.2`](#supabase_functions---v300-dev2)
 - [`supabase_realtime` - `v3.0.0-dev.2`](#supabase_realtime---v300-dev2)
 - [`supabase_storage` - `v3.0.0-dev.2`](#supabase_storage---v300-dev2)
 - [`yet_another_json_isolate` - `v3.0.0-dev.2`](#yet_another_json_isolate---v300-dev2)

Packages with other changes:

 - [`postgrest` - `v3.0.0-dev.2`](#postgrest---v300-dev2)
 - [`supabase_flutter` - `v3.0.0-dev.2`](#supabase_flutter---v300-dev2)
 - [`supabase_lints` - `v0.1.2`](#supabase_lints---v012)
 - [`supabase_testing` - `v0.1.1`](#supabase_testing---v011)
 - [`supabase_typegen` - `v0.1.2`](#supabase_typegen---v012)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_testing` - `v0.1.1`

---

#### `supabase` - `v3.0.0-dev.2`

 - **FEAT**: add typed table access with PostgrestTable and TableColumn ([#1634](https://github.com/supabase/supabase-flutter/issues/1634)). ([f0b9366d](https://github.com/supabase/supabase-flutter/commit/f0b9366da552f1f8edcc8f9e9345176e7188af43))
 - **DOCS**(supabase): enable public_member_api_docs ([#1773](https://github.com/supabase/supabase-flutter/issues/1773)). ([64a2b600](https://github.com/supabase/supabase-flutter/commit/64a2b600f827cbe73e2258c4a7524d7947d3666b))
 - **BREAKING** **REFACTOR**(realtime): make RealtimeClient internal mutable fields private ([#1758](https://github.com/supabase/supabase-flutter/issues/1758)). ([e38f3a83](https://github.com/supabase/supabase-flutter/commit/e38f3a83d3955ec55ed551eb137c00a6c269ff78))
 - **BREAKING** **FIX**: return unmodifiable header views with controlled replacement ([#1764](https://github.com/supabase/supabase-flutter/issues/1764)). ([8343a9a8](https://github.com/supabase/supabase-flutter/commit/8343a9a8163610ea7bd4b157b6176f7a149512e8))

#### `supabase_auth` - `v3.0.0-dev.2`

 - **FIX**(auth): guard startAutoRefresh against use after dispose ([#1760](https://github.com/supabase/supabase-flutter/issues/1760)). ([f0a61e8e](https://github.com/supabase/supabase-flutter/commit/f0a61e8e7c2984da004db90d010a32ab449ce94d))
 - **DOCS**(gotrue): enable public_member_api_docs ([#1775](https://github.com/supabase/supabase-flutter/issues/1775)). ([8e3e1ec4](https://github.com/supabase/supabase-flutter/commit/8e3e1ec470c260c06dc48d8c72becf74dcb82a87))
 - **BREAKING** **REFACTOR**(auth): make Session.expiresAt read-only and auth DTO fields final ([#1766](https://github.com/supabase/supabase-flutter/issues/1766)). ([c17be896](https://github.com/supabase/supabase-flutter/commit/c17be8961ffe5ceb6c138f167cbcaad17bab4702))
 - **BREAKING** **FIX**: return unmodifiable header views with controlled replacement ([#1764](https://github.com/supabase/supabase-flutter/issues/1764)). ([8343a9a8](https://github.com/supabase/supabase-flutter/commit/8343a9a8163610ea7bd4b157b6176f7a149512e8))

#### `supabase_functions` - `v3.0.0-dev.2`

 - **DOCS**(functions_client): enable public_member_api_docs ([#1769](https://github.com/supabase/supabase-flutter/issues/1769)). ([f05bec95](https://github.com/supabase/supabase-flutter/commit/f05bec954279a4827aae70ad0459f91d4516c6d0))
 - **BREAKING** **FIX**: return unmodifiable header views with controlled replacement ([#1764](https://github.com/supabase/supabase-flutter/issues/1764)). ([8343a9a8](https://github.com/supabase/supabase-flutter/commit/8343a9a8163610ea7bd4b157b6176f7a149512e8))

#### `supabase_realtime` - `v3.0.0-dev.2`

 - **FIX**(realtime): parse Postgres array literals instead of splitting on commas ([#1781](https://github.com/supabase/supabase-flutter/issues/1781)). ([89925f1d](https://github.com/supabase/supabase-flutter/commit/89925f1d5712f3dc8142f5833937663e4c794530))
 - **FIX**(realtime): surface access-token provider errors on connect instead of logging and continuing ([#1759](https://github.com/supabase/supabase-flutter/issues/1759)). ([bb4b58cf](https://github.com/supabase/supabase-flutter/commit/bb4b58cfafecb748218a0a8c6be83fd1e883d588))
 - **FEAT**: add supabase_typegen package generating typed table definitions ([#1635](https://github.com/supabase/supabase-flutter/issues/1635)). ([6cfea7b1](https://github.com/supabase/supabase-flutter/commit/6cfea7b1cf4d4d7101f5971e4659fb1888e58506))
 - **DOCS**(realtime_client): enable public_member_api_docs ([#1771](https://github.com/supabase/supabase-flutter/issues/1771)). ([effc37d5](https://github.com/supabase/supabase-flutter/commit/effc37d524ae7b9fa793b325c4179dc18966000c))
 - **BREAKING** **REFACTOR**(realtime): make RealtimeChannel internal mutable fields private with controlled accessors ([#1765](https://github.com/supabase/supabase-flutter/issues/1765)). ([b22038cd](https://github.com/supabase/supabase-flutter/commit/b22038cd05abb73b682fd09869b33d26bb46eec8))
 - **BREAKING** **REFACTOR**(realtime): make RealtimeClient internal mutable fields private ([#1758](https://github.com/supabase/supabase-flutter/issues/1758)). ([e38f3a83](https://github.com/supabase/supabase-flutter/commit/e38f3a83d3955ec55ed551eb137c00a6c269ff78))

#### `supabase_storage` - `v3.0.0-dev.2`

 - **FIX**(storage): normalize object paths consistently across all file operations ([#1761](https://github.com/supabase/supabase-flutter/issues/1761)). ([f58c3d1f](https://github.com/supabase/supabase-flutter/commit/f58c3d1f60fe102cd0d9235505241d1aeccb7075))
 - **DOCS**(storage_client): enable public_member_api_docs ([#1776](https://github.com/supabase/supabase-flutter/issues/1776)). ([6122a170](https://github.com/supabase/supabase-flutter/commit/6122a17070afc64db0c770496cdfb970cf55de17))
 - **BREAKING** **FIX**: return unmodifiable header views with controlled replacement ([#1764](https://github.com/supabase/supabase-flutter/issues/1764)). ([8343a9a8](https://github.com/supabase/supabase-flutter/commit/8343a9a8163610ea7bd4b157b6176f7a149512e8))

#### `yet_another_json_isolate` - `v3.0.0-dev.2`

 - **REFACTOR**(yet_another_json_isolate): rename conditional import files to idiomatic names ([#1777](https://github.com/supabase/supabase-flutter/issues/1777)). ([bb250795](https://github.com/supabase/supabase-flutter/commit/bb25079503413bf183743180b7a99cafd4572a14))
 - **PERF**(yet_another_json_isolate): process small payloads inline and large ones on short-lived isolates ([#1746](https://github.com/supabase/supabase-flutter/issues/1746)). ([7942c377](https://github.com/supabase/supabase-flutter/commit/7942c37770c5a12b18b27afc66b8595e67fdd22d))
 - **FIX**(supabase_lints): enable lines_longer_than_80_chars and fix all violations ([#1655](https://github.com/supabase/supabase-flutter/issues/1655)). ([a08b6577](https://github.com/supabase/supabase-flutter/commit/a08b6577d002d0c7ae0d484ddd6da802922be37b))
 - **DOCS**(yet_another_json_isolate): enable public_member_api_docs ([#1768](https://github.com/supabase/supabase-flutter/issues/1768)). ([8e736ecf](https://github.com/supabase/supabase-flutter/commit/8e736ecf652bfa2a83d5e76f2e52ace32a8a4b2c))
 - **DOCS**: fix inaccurate dartdoc comments across all packages ([#1659](https://github.com/supabase/supabase-flutter/issues/1659)). ([090ee978](https://github.com/supabase/supabase-flutter/commit/090ee9781ccdc7a749902830697d51251aa9f052))
 - **BREAKING** **REFACTOR**: process JSON through the AsyncJsonCodec interface ([#1751](https://github.com/supabase/supabase-flutter/issues/1751)). ([6969eb38](https://github.com/supabase/supabase-flutter/commit/6969eb3805cc1920f5a44902ae2ce660170c13b3))
 - **BREAKING** **REFACTOR**: remove analyzer ignores by fixing the underlying code ([#1675](https://github.com/supabase/supabase-flutter/issues/1675)). ([9f367d77](https://github.com/supabase/supabase-flutter/commit/9f367d77f8f1e1723a985885db0de45123dce6f4))
 - **BREAKING** **REFACTOR**: remove all deprecated APIs and dead public surface for v3 ([#1661](https://github.com/supabase/supabase-flutter/issues/1661)). ([1ffa0deb](https://github.com/supabase/supabase-flutter/commit/1ffa0deba0371585c7a4ac93795cf199a58e2353))
 - **BREAKING** **FIX**: release retained resources on dispose ([#1668](https://github.com/supabase/supabase-flutter/issues/1668)). ([d21d8c03](https://github.com/supabase/supabase-flutter/commit/d21d8c03dd2ebbad5713f28157e2c9445e13c7e0))

#### `postgrest` - `v3.0.0-dev.2`

 - **FIX**(postgrest): enforce maybeSingle() client-side for all request methods ([#1779](https://github.com/supabase/supabase-flutter/issues/1779)). ([c360849d](https://github.com/supabase/supabase-flutter/commit/c360849d3790fc7597416e3168e5ad03fc8ec807))
 - **FEAT**: add typed table access with PostgrestTable and TableColumn ([#1634](https://github.com/supabase/supabase-flutter/issues/1634)). ([f0b9366d](https://github.com/supabase/supabase-flutter/commit/f0b9366da552f1f8edcc8f9e9345176e7188af43))
 - **FEAT**(postgrest): add an isUnknown filter method ([#1788](https://github.com/supabase/supabase-flutter/issues/1788)). ([448de1cd](https://github.com/supabase/supabase-flutter/commit/448de1cd32dadf0a8f4bbad57d1ded0aca2cd117))
 - **FEAT**(postgrest): add a notInFilter filter method ([#1762](https://github.com/supabase/supabase-flutter/issues/1762)). ([9965ecb4](https://github.com/supabase/supabase-flutter/commit/9965ecb43bd0a8befd9a5ce1a824db8c70d37020))
 - **DOCS**(postgrest): enable public_member_api_docs ([#1772](https://github.com/supabase/supabase-flutter/issues/1772)). ([41ed7da3](https://github.com/supabase/supabase-flutter/commit/41ed7da32ec02c300b373ee065fc2798631cbd79))

#### `supabase_flutter` - `v3.0.0-dev.2`

 - **FIX**(auth): guard startAutoRefresh against use after dispose ([#1760](https://github.com/supabase/supabase-flutter/issues/1760)). ([f0a61e8e](https://github.com/supabase/supabase-flutter/commit/f0a61e8e7c2984da004db90d010a32ab449ce94d))
 - **DOCS**(supabase_flutter): enable public_member_api_docs ([#1774](https://github.com/supabase/supabase-flutter/issues/1774)). ([b88bd761](https://github.com/supabase/supabase-flutter/commit/b88bd7613cda2e443e1c0da565b66533779348db))

#### `supabase_lints` - `v0.1.2`

 - **FIX**(supabase_lints): enable lines_longer_than_80_chars and fix all violations ([#1655](https://github.com/supabase/supabase-flutter/issues/1655)). ([a08b6577](https://github.com/supabase/supabase-flutter/commit/a08b6577d002d0c7ae0d484ddd6da802922be37b))

#### `supabase_typegen` - `v0.1.2`

 - **FEAT**: add supabase_typegen package generating typed table definitions ([#1635](https://github.com/supabase/supabase-flutter/issues/1635)). ([6cfea7b1](https://github.com/supabase/supabase-flutter/commit/6cfea7b1cf4d4d7101f5971e4659fb1888e58506))


## 2026-08-21

### Changes

---

Packages with breaking changes:

 - [`supabase_common` - `v3.0.0-dev.1`](#supabase_common---v300-dev1)
 - [`postgrest` - `v3.0.0-dev.1`](#postgrest---v300-dev1)
 - [`supabase_auth` - `v3.0.0-dev.1`](#supabase_auth---v300-dev1)
 - [`supabase_functions` - `v3.0.0-dev.1`](#supabase_functions---v300-dev1)
 - [`supabase_realtime` - `v3.0.0-dev.1`](#supabase_realtime---v300-dev1)
 - [`supabase_storage` - `v3.0.0-dev.1`](#supabase_storage---v300-dev1)
 - [`supabase` - `v3.0.0-dev.1`](#supabase---v300-dev1)
 - [`supabase_flutter` - `v3.0.0-dev.1`](#supabase_flutter---v300-dev1)

Packages with other changes:

 - [`iceberg` - `v0.1.0`](#iceberg---v010)

---

#### `supabase_common` - `v3.0.0-dev.1`

 - **REFACTOR**: share the test helpers through supabase_common ([#1745](https://github.com/supabase/supabase-flutter/issues/1745)). ([bcb41fa4](https://github.com/supabase/supabase-flutter/commit/bcb41fa4d9ef840c0380e641d3e45968084090c8))
 - **REFACTOR**: share the auth callback parameters and secure random helpers ([#1744](https://github.com/supabase/supabase-flutter/issues/1744)). ([66ac4901](https://github.com/supabase/supabase-flutter/commit/66ac4901c684b83faae96e13ac560d7efdac158e))
 - **REFACTOR**: share the HTTP request pieces between the fetch layers ([#1647](https://github.com/supabase/supabase-flutter/issues/1647)). ([a2a9eeaa](https://github.com/supabase/supabase-flutter/commit/a2a9eeaac4f8cc5d98199945283245b697e07a19))
 - **FIX**(supabase_lints): enable lines_longer_than_80_chars and fix all violations ([#1655](https://github.com/supabase/supabase-flutter/issues/1655)). ([a08b6577](https://github.com/supabase/supabase-flutter/commit/a08b6577d002d0c7ae0d484ddd6da802922be37b))
 - **FIX**(supabase_common): accept uppercase and mixed-case UUIDs in validation ([#1656](https://github.com/supabase/supabase-flutter/issues/1656)). ([691690cf](https://github.com/supabase/supabase-flutter/commit/691690cfc748456794216028e92dd7075c263055))
 - **FEAT**: introduce the supabase_testing package ([#1747](https://github.com/supabase/supabase-flutter/issues/1747)). ([5a3aa9b4](https://github.com/supabase/supabase-flutter/commit/5a3aa9b4265385e3d747ca70ad499102fa388ee9))
 - **FEAT**: resolve an access token per request on the standalone clients ([#1742](https://github.com/supabase/supabase-flutter/issues/1742)). ([dd61782a](https://github.com/supabase/supabase-flutter/commit/dd61782a35f1a99af95f5457b5a3393b3d7939b9))
 - **FEAT**(storage): expose the service error code on StorageException ([#1657](https://github.com/supabase/supabase-flutter/issues/1657)). ([4f9cabfe](https://github.com/supabase/supabase-flutter/commit/4f9cabfe94bec8800721f1153ed6c40f659157ec))
 - **DOCS**: fix inaccurate dartdoc comments across all packages ([#1659](https://github.com/supabase/supabase-flutter/issues/1659)). ([090ee978](https://github.com/supabase/supabase-flutter/commit/090ee9781ccdc7a749902830697d51251aa9f052))
 - **BREAKING** **REFACTOR**(storage): share one SortDirection enum across the packages ([#1752](https://github.com/supabase/supabase-flutter/issues/1752)). ([38396ed5](https://github.com/supabase/supabase-flutter/commit/38396ed5a40d04f24096a816bfead0d57f440394))
 - **BREAKING** **REFACTOR**: rework logging to emit only through the supabase logger hierarchy ([#1741](https://github.com/supabase/supabase-flutter/issues/1741)). ([d1642c80](https://github.com/supabase/supabase-flutter/commit/d1642c80c60d93cf3bf7919b0cef775470275ed9))
 - **BREAKING** **REFACTOR**: share one retry configuration across the clients ([#1738](https://github.com/supabase/supabase-flutter/issues/1738)). ([3b2a4855](https://github.com/supabase/supabase-flutter/commit/3b2a4855a5d2e83af17d3cd280189c6a89170741))
 - **BREAKING** **REFACTOR**: spell out abbreviations in the public API ([#1712](https://github.com/supabase/supabase-flutter/issues/1712)). ([29286f43](https://github.com/supabase/supabase-flutter/commit/29286f4309a74da769ed7aad569daacba6dee7ae))
 - **BREAKING** **REFACTOR**: share one exponential backoff calculation ([#1646](https://github.com/supabase/supabase-flutter/issues/1646)). ([8bc93f5d](https://github.com/supabase/supabase-flutter/commit/8bc93f5d8ccd72351dc1789e30a4aa9c8e8de1fa))
 - **BREAKING** **REFACTOR**: split every service exception into a client and an api base ([#1644](https://github.com/supabase/supabase-flutter/issues/1644)). ([0202c332](https://github.com/supabase/supabase-flutter/commit/0202c33249828dc96a778af5fd72520ca5234a46))
 - **BREAKING** **REFACTOR**: share a single HttpMethod enum across the packages ([#1678](https://github.com/supabase/supabase-flutter/issues/1678)). ([23d55c37](https://github.com/supabase/supabase-flutter/commit/23d55c376fe8e2aa0ff4083f2ff39488fe827979))
 - **BREAKING** **FIX**(supabase_flutter): persist the session with SharedPreferencesAsync ([#1680](https://github.com/supabase/supabase-flutter/issues/1680)). ([41500b73](https://github.com/supabase/supabase-flutter/commit/41500b73e207cc812c2d42e4e4f4a79127e0502b))
 - **BREAKING** **FEAT**: rename the storage_client package to supabase_storage ([#1715](https://github.com/supabase/supabase-flutter/issues/1715)). ([6b0388f2](https://github.com/supabase/supabase-flutter/commit/6b0388f209c87dc57ee7281d211fff241e13ec6a))
 - **BREAKING** **FEAT**: rename the realtime_client package to supabase_realtime ([#1714](https://github.com/supabase/supabase-flutter/issues/1714)). ([d37bed56](https://github.com/supabase/supabase-flutter/commit/d37bed567711c8ed68590a002bb3f1a45432abcb))
 - **BREAKING** **FEAT**: rename the functions_client package to supabase_functions ([#1713](https://github.com/supabase/supabase-flutter/issues/1713)). ([eb4f3773](https://github.com/supabase/supabase-flutter/commit/eb4f3773e74dd62be5a768433d0a2497d643f110))
 - **BREAKING** **FEAT**: rename the gotrue package to supabase_auth ([#1697](https://github.com/supabase/supabase-flutter/issues/1697)). ([563b502e](https://github.com/supabase/supabase-flutter/commit/563b502ee64d161defddeceaaacc43615f39b75c))
 - **BREAKING** **FEAT**: use DateTime for all timestamp fields ([#1663](https://github.com/supabase/supabase-flutter/issues/1663)). ([bad3af8f](https://github.com/supabase/supabase-flutter/commit/bad3af8f88735caac5334b6d0a6e21fa02a220fb))

#### `postgrest` - `v3.0.0-dev.1`

 - **REFACTOR**: share the test helpers through supabase_common ([#1745](https://github.com/supabase/supabase-flutter/issues/1745)). ([bcb41fa4](https://github.com/supabase/supabase-flutter/commit/bcb41fa4d9ef840c0380e641d3e45968084090c8))
 - **REFACTOR**: share the auth callback parameters and secure random helpers ([#1744](https://github.com/supabase/supabase-flutter/issues/1744)). ([66ac4901](https://github.com/supabase/supabase-flutter/commit/66ac4901c684b83faae96e13ac560d7efdac158e))
 - **REFACTOR**: share the HTTP request pieces between the fetch layers ([#1647](https://github.com/supabase/supabase-flutter/issues/1647)). ([a2a9eeaa](https://github.com/supabase/supabase-flutter/commit/a2a9eeaac4f8cc5d98199945283245b697e07a19))
 - **PERF**(yet_another_json_isolate): process small payloads inline and large ones on short-lived isolates ([#1746](https://github.com/supabase/supabase-flutter/issues/1746)). ([7942c377](https://github.com/supabase/supabase-flutter/commit/7942c37770c5a12b18b27afc66b8595e67fdd22d))
 - **FIX**(supabase_lints): enable lines_longer_than_80_chars and fix all violations ([#1655](https://github.com/supabase/supabase-flutter/issues/1655)). ([a08b6577](https://github.com/supabase/supabase-flutter/commit/a08b6577d002d0c7ae0d484ddd6da802922be37b))
 - **FEAT**: introduce the supabase_testing package ([#1747](https://github.com/supabase/supabase-flutter/issues/1747)). ([5a3aa9b4](https://github.com/supabase/supabase-flutter/commit/5a3aa9b4265385e3d747ca70ad499102fa388ee9))
 - **FEAT**: resolve an access token per request on the standalone clients ([#1742](https://github.com/supabase/supabase-flutter/issues/1742)). ([dd61782a](https://github.com/supabase/supabase-flutter/commit/dd61782a35f1a99af95f5457b5a3393b3d7939b9))
 - **DOCS**: fix inaccurate dartdoc comments across all packages ([#1659](https://github.com/supabase/supabase-flutter/issues/1659)). ([090ee978](https://github.com/supabase/supabase-flutter/commit/090ee9781ccdc7a749902830697d51251aa9f052))
 - **BREAKING** **REFACTOR**: process JSON through the AsyncJsonCodec interface ([#1751](https://github.com/supabase/supabase-flutter/issues/1751)). ([6969eb38](https://github.com/supabase/supabase-flutter/commit/6969eb3805cc1920f5a44902ae2ce660170c13b3))
 - **BREAKING** **REFACTOR**(postgrest): make the rest client and builders stateless ([#1748](https://github.com/supabase/supabase-flutter/issues/1748)). ([4efb8ce4](https://github.com/supabase/supabase-flutter/commit/4efb8ce4fcff225d7b601af1a5b351da530cb34d))
 - **BREAKING** **REFACTOR**: rework logging to emit only through the supabase logger hierarchy ([#1741](https://github.com/supabase/supabase-flutter/issues/1741)). ([d1642c80](https://github.com/supabase/supabase-flutter/commit/d1642c80c60d93cf3bf7919b0cef775470275ed9))
 - **BREAKING** **REFACTOR**: remove the dead setAccessToken mutators ([#1739](https://github.com/supabase/supabase-flutter/issues/1739)). ([ced47232](https://github.com/supabase/supabase-flutter/commit/ced47232edead42ce57d27b76227723817ef2367))
 - **BREAKING** **REFACTOR**: share one retry configuration across the clients ([#1738](https://github.com/supabase/supabase-flutter/issues/1738)). ([3b2a4855](https://github.com/supabase/supabase-flutter/commit/3b2a4855a5d2e83af17d3cd280189c6a89170741))
 - **BREAKING** **REFACTOR**(postgrest): fix the retried status codes to 503 and 520 ([#1737](https://github.com/supabase/supabase-flutter/issues/1737)). ([17487ff5](https://github.com/supabase/supabase-flutter/commit/17487ff5ecc4ca5df74f08d48cdb0bfac767fe8f))
 - **BREAKING** **REFACTOR**(postgrest): expose retry configuration as PostgrestRetryOptions ([#1731](https://github.com/supabase/supabase-flutter/issues/1731)). ([7c0cfe53](https://github.com/supabase/supabase-flutter/commit/7c0cfe53ca9366f703d52dd4a78105475439e4b8))
 - **BREAKING** **REFACTOR**: spell out abbreviations in the public API ([#1712](https://github.com/supabase/supabase-flutter/issues/1712)). ([29286f43](https://github.com/supabase/supabase-flutter/commit/29286f4309a74da769ed7aad569daacba6dee7ae))
 - **BREAKING** **REFACTOR**: share one exponential backoff calculation ([#1646](https://github.com/supabase/supabase-flutter/issues/1646)). ([8bc93f5d](https://github.com/supabase/supabase-flutter/commit/8bc93f5d8ccd72351dc1789e30a4aa9c8e8de1fa))
 - **BREAKING** **REFACTOR**: split every service exception into a client and an api base ([#1644](https://github.com/supabase/supabase-flutter/issues/1644)). ([0202c332](https://github.com/supabase/supabase-flutter/commit/0202c33249828dc96a778af5fd72520ca5234a46))
 - **BREAKING** **REFACTOR**: share a single HttpMethod enum across the packages ([#1678](https://github.com/supabase/supabase-flutter/issues/1678)). ([23d55c37](https://github.com/supabase/supabase-flutter/commit/23d55c376fe8e2aa0ff4083f2ff39488fe827979))
 - **BREAKING** **REFACTOR**: remove analyzer ignores by fixing the underlying code ([#1675](https://github.com/supabase/supabase-flutter/issues/1675)). ([9f367d77](https://github.com/supabase/supabase-flutter/commit/9f367d77f8f1e1723a985885db0de45123dce6f4))
 - **BREAKING** **REFACTOR**: remove all deprecated APIs and dead public surface for v3 ([#1661](https://github.com/supabase/supabase-flutter/issues/1661)). ([1ffa0deb](https://github.com/supabase/supabase-flutter/commit/1ffa0deba0371585c7a4ac93795cf199a58e2353))
 - **BREAKING** **FIX**: make order() default to ascending ([#1658](https://github.com/supabase/supabase-flutter/issues/1658)). ([e06f2302](https://github.com/supabase/supabase-flutter/commit/e06f23025949dc2e8b1d4b3528619181ef8edde0))

#### `supabase_auth` - `v3.0.0-dev.1`

 - **REFACTOR**: share the test helpers through supabase_common ([#1745](https://github.com/supabase/supabase-flutter/issues/1745)). ([bcb41fa4](https://github.com/supabase/supabase-flutter/commit/bcb41fa4d9ef840c0380e641d3e45968084090c8))
 - **REFACTOR**: share the auth callback parameters and secure random helpers ([#1744](https://github.com/supabase/supabase-flutter/issues/1744)). ([66ac4901](https://github.com/supabase/supabase-flutter/commit/66ac4901c684b83faae96e13ac560d7efdac158e))
 - **FIX**(auth): fail with an AuthException when a redirect response has no url ([#1728](https://github.com/supabase/supabase-flutter/issues/1728)). ([1a4801f2](https://github.com/supabase/supabase-flutter/commit/1a4801f2d6a5c2d3e80ad590e5dac7589d4db57f))
 - **FIX**(auth): parse expires_in as num in Session.fromJson ([#1716](https://github.com/supabase/supabase-flutter/issues/1716)). ([a0be8277](https://github.com/supabase/supabase-flutter/commit/a0be82772523d1906cfceb34a5392b77d29ae17e))
 - **FEAT**: introduce the supabase_testing package ([#1747](https://github.com/supabase/supabase-flutter/issues/1747)). ([5a3aa9b4](https://github.com/supabase/supabase-flutter/commit/5a3aa9b4265385e3d747ca70ad499102fa388ee9))
 - **FEAT**(auth): store PKCE verifiers per flow to survive overlapping flows ([#1662](https://github.com/supabase/supabase-flutter/issues/1662)). ([61bbbc5e](https://github.com/supabase/supabase-flutter/commit/61bbbc5e2fbd0e01a1efbcd4d0257286a6060934))
 - **BREAKING** **REFACTOR**: rework logging to emit only through the supabase logger hierarchy ([#1741](https://github.com/supabase/supabase-flutter/issues/1741)). ([d1642c80](https://github.com/supabase/supabase-flutter/commit/d1642c80c60d93cf3bf7919b0cef775470275ed9))
 - **BREAKING** **REFACTOR**: share one retry configuration across the clients ([#1738](https://github.com/supabase/supabase-flutter/issues/1738)). ([3b2a4855](https://github.com/supabase/supabase-flutter/commit/3b2a4855a5d2e83af17d3cd280189c6a89170741))
 - **BREAKING** **REFACTOR**(postgrest): expose retry configuration as PostgrestRetryOptions ([#1731](https://github.com/supabase/supabase-flutter/issues/1731)). ([7c0cfe53](https://github.com/supabase/supabase-flutter/commit/7c0cfe53ca9366f703d52dd4a78105475439e4b8))
 - **BREAKING** **REFACTOR**(auth): return a Uri from OAuthResponse.url instead of a String ([#1729](https://github.com/supabase/supabase-flutter/issues/1729)). ([c8a66f10](https://github.com/supabase/supabase-flutter/commit/c8a66f100c9e1e1c899829cddc63aa7f1d230e93))
 - **BREAKING** **REFACTOR**: spell out abbreviations in the public API ([#1712](https://github.com/supabase/supabase-flutter/issues/1712)). ([29286f43](https://github.com/supabase/supabase-flutter/commit/29286f4309a74da769ed7aad569daacba6dee7ae))
 - **BREAKING** **FIX**(gotrue): assert asyncStorage is provided for PKCE flow in the constructor ([#1489](https://github.com/supabase/supabase-flutter/issues/1489)). ([30729cc9](https://github.com/supabase/supabase-flutter/commit/30729cc9edcc3366504382dc5d7ba2dbe1e43251))
 - **BREAKING** **FIX**(auth): return Uri from getSSOSignInUrl instead of String ([#1722](https://github.com/supabase/supabase-flutter/issues/1722)). ([9aa2e767](https://github.com/supabase/supabase-flutter/commit/9aa2e76788f74b7a890c9a0e2f45e3f4ca44424b))
 - **BREAKING** **FEAT**: rename the gotrue package to supabase_auth ([#1697](https://github.com/supabase/supabase-flutter/issues/1697)). ([563b502e](https://github.com/supabase/supabase-flutter/commit/563b502ee64d161defddeceaaacc43615f39b75c))
 - **BREAKING** **CHORE**: give each package's Constants class a package-specific name ([#1677](https://github.com/supabase/supabase-flutter/issues/1677)). ([40f6d89c](https://github.com/supabase/supabase-flutter/commit/40f6d89c7fad32e49f028b2644914807fd731b70))

#### `supabase_functions` - `v3.0.0-dev.1`

 - **REFACTOR**: share the test helpers through supabase_common ([#1745](https://github.com/supabase/supabase-flutter/issues/1745)). ([bcb41fa4](https://github.com/supabase/supabase-flutter/commit/bcb41fa4d9ef840c0380e641d3e45968084090c8))
 - **PERF**(yet_another_json_isolate): process small payloads inline and large ones on short-lived isolates ([#1746](https://github.com/supabase/supabase-flutter/issues/1746)). ([7942c377](https://github.com/supabase/supabase-flutter/commit/7942c37770c5a12b18b27afc66b8595e67fdd22d))
 - **FEAT**: introduce the supabase_testing package ([#1747](https://github.com/supabase/supabase-flutter/issues/1747)). ([5a3aa9b4](https://github.com/supabase/supabase-flutter/commit/5a3aa9b4265385e3d747ca70ad499102fa388ee9))
 - **FEAT**: resolve an access token per request on the standalone clients ([#1742](https://github.com/supabase/supabase-flutter/issues/1742)). ([dd61782a](https://github.com/supabase/supabase-flutter/commit/dd61782a35f1a99af95f5457b5a3393b3d7939b9))
 - **BREAKING** **REFACTOR**: process JSON through the AsyncJsonCodec interface ([#1751](https://github.com/supabase/supabase-flutter/issues/1751)). ([6969eb38](https://github.com/supabase/supabase-flutter/commit/6969eb3805cc1920f5a44902ae2ce660170c13b3))
 - **BREAKING** **REFACTOR**: rework logging to emit only through the supabase logger hierarchy ([#1741](https://github.com/supabase/supabase-flutter/issues/1741)). ([d1642c80](https://github.com/supabase/supabase-flutter/commit/d1642c80c60d93cf3bf7919b0cef775470275ed9))
 - **BREAKING** **REFACTOR**: remove the dead setAccessToken mutators ([#1739](https://github.com/supabase/supabase-flutter/issues/1739)). ([ced47232](https://github.com/supabase/supabase-flutter/commit/ced47232edead42ce57d27b76227723817ef2367))
 - **BREAKING** **FEAT**(functions): make FunctionException a sealed class ([#1723](https://github.com/supabase/supabase-flutter/issues/1723)). ([cb128aaa](https://github.com/supabase/supabase-flutter/commit/cb128aaa2885397fa13c94dbac60a1bc6a3a8de4))
 - **BREAKING** **FEAT**: rename the functions_client package to supabase_functions ([#1713](https://github.com/supabase/supabase-flutter/issues/1713)). ([eb4f3773](https://github.com/supabase/supabase-flutter/commit/eb4f3773e74dd62be5a768433d0a2497d643f110))
 - **BREAKING** **CHORE**: give each package's Constants class a package-specific name ([#1677](https://github.com/supabase/supabase-flutter/issues/1677)). ([40f6d89c](https://github.com/supabase/supabase-flutter/commit/40f6d89c7fad32e49f028b2644914807fd731b70))

#### `supabase_realtime` - `v3.0.0-dev.1`

 - **REFACTOR**: share the test helpers through supabase_common ([#1745](https://github.com/supabase/supabase-flutter/issues/1745)). ([bcb41fa4](https://github.com/supabase/supabase-flutter/commit/bcb41fa4d9ef840c0380e641d3e45968084090c8))
 - **FEAT**: introduce the supabase_testing package ([#1747](https://github.com/supabase/supabase-flutter/issues/1747)). ([5a3aa9b4](https://github.com/supabase/supabase-flutter/commit/5a3aa9b4265385e3d747ca70ad499102fa388ee9))
 - **BREAKING** **REFACTOR**: rework logging to emit only through the supabase logger hierarchy ([#1741](https://github.com/supabase/supabase-flutter/issues/1741)). ([d1642c80](https://github.com/supabase/supabase-flutter/commit/d1642c80c60d93cf3bf7919b0cef775470275ed9))
 - **BREAKING** **REFACTOR**(realtime): replace listener callbacks with streams ([#1706](https://github.com/supabase/supabase-flutter/issues/1706)). ([07345bf9](https://github.com/supabase/supabase-flutter/commit/07345bf9568a0ba495f1e34cb6ba542eddecc7e9))
 - **BREAKING** **FEAT**(realtime): support asynchronous encode/decode codecs ([#1684](https://github.com/supabase/supabase-flutter/issues/1684)). ([5c496198](https://github.com/supabase/supabase-flutter/commit/5c496198fb0cfb874f2a036b02862834bc739572))
 - **BREAKING** **FEAT**: rename the realtime_client package to supabase_realtime ([#1714](https://github.com/supabase/supabase-flutter/issues/1714)). ([d37bed56](https://github.com/supabase/supabase-flutter/commit/d37bed567711c8ed68590a002bb3f1a45432abcb))
 - **BREAKING** **CHORE**: give each package's Constants class a package-specific name ([#1677](https://github.com/supabase/supabase-flutter/issues/1677)). ([40f6d89c](https://github.com/supabase/supabase-flutter/commit/40f6d89c7fad32e49f028b2644914807fd731b70))

#### `supabase_storage` - `v3.0.0-dev.1`

 - **REFACTOR**: share the test helpers through supabase_common ([#1745](https://github.com/supabase/supabase-flutter/issues/1745)). ([bcb41fa4](https://github.com/supabase/supabase-flutter/commit/bcb41fa4d9ef840c0380e641d3e45968084090c8))
 - **FEAT**: introduce the supabase_testing package ([#1747](https://github.com/supabase/supabase-flutter/issues/1747)). ([5a3aa9b4](https://github.com/supabase/supabase-flutter/commit/5a3aa9b4265385e3d747ca70ad499102fa388ee9))
 - **FEAT**: resolve an access token per request on the standalone clients ([#1742](https://github.com/supabase/supabase-flutter/issues/1742)). ([dd61782a](https://github.com/supabase/supabase-flutter/commit/dd61782a35f1a99af95f5457b5a3393b3d7939b9))
 - **BREAKING** **REFACTOR**(storage): share one SortDirection enum across the packages ([#1752](https://github.com/supabase/supabase-flutter/issues/1752)). ([38396ed5](https://github.com/supabase/supabase-flutter/commit/38396ed5a40d04f24096a816bfead0d57f440394))
 - **BREAKING** **REFACTOR**: rework logging to emit only through the supabase logger hierarchy ([#1741](https://github.com/supabase/supabase-flutter/issues/1741)). ([d1642c80](https://github.com/supabase/supabase-flutter/commit/d1642c80c60d93cf3bf7919b0cef775470275ed9))
 - **BREAKING** **REFACTOR**: remove the dead setAccessToken mutators ([#1739](https://github.com/supabase/supabase-flutter/issues/1739)). ([ced47232](https://github.com/supabase/supabase-flutter/commit/ced47232edead42ce57d27b76227723817ef2367))
 - **BREAKING** **REFACTOR**: share one retry configuration across the clients ([#1738](https://github.com/supabase/supabase-flutter/issues/1738)). ([3b2a4855](https://github.com/supabase/supabase-flutter/commit/3b2a4855a5d2e83af17d3cd280189c6a89170741))
 - **BREAKING** **REFACTOR**(storage): move the Iceberg catalog into its own package ([#1711](https://github.com/supabase/supabase-flutter/issues/1711)). ([26fc503d](https://github.com/supabase/supabase-flutter/commit/26fc503d8a452f2ce6292c55bcee1f32784fb52d))
 - **BREAKING** **FEAT**(storage): return the file id from upload and update methods ([#1730](https://github.com/supabase/supabase-flutter/issues/1730)). ([39ccfca3](https://github.com/supabase/supabase-flutter/commit/39ccfca363d03898ecfcb8f7ee2fd3eca92b671d))
 - **BREAKING** **FEAT**: rename the storage_client package to supabase_storage ([#1715](https://github.com/supabase/supabase-flutter/issues/1715)). ([6b0388f2](https://github.com/supabase/supabase-flutter/commit/6b0388f209c87dc57ee7281d211fff241e13ec6a))
 - **BREAKING** **CHORE**: give each package's Constants class a package-specific name ([#1677](https://github.com/supabase/supabase-flutter/issues/1677)). ([40f6d89c](https://github.com/supabase/supabase-flutter/commit/40f6d89c7fad32e49f028b2644914807fd731b70))

#### `supabase` - `v3.0.0-dev.1`

 - **REFACTOR**: share the test helpers through supabase_common ([#1745](https://github.com/supabase/supabase-flutter/issues/1745)). ([bcb41fa4](https://github.com/supabase/supabase-flutter/commit/bcb41fa4d9ef840c0380e641d3e45968084090c8))
 - **PERF**(yet_another_json_isolate): process small payloads inline and large ones on short-lived isolates ([#1746](https://github.com/supabase/supabase-flutter/issues/1746)). ([7942c377](https://github.com/supabase/supabase-flutter/commit/7942c37770c5a12b18b27afc66b8595e67fdd22d))
 - **FIX**(supabase_lints): enable lines_longer_than_80_chars and fix all violations ([#1655](https://github.com/supabase/supabase-flutter/issues/1655)). ([a08b6577](https://github.com/supabase/supabase-flutter/commit/a08b6577d002d0c7ae0d484ddd6da802922be37b))
 - **FEAT**: introduce the supabase_testing package ([#1747](https://github.com/supabase/supabase-flutter/issues/1747)). ([5a3aa9b4](https://github.com/supabase/supabase-flutter/commit/5a3aa9b4265385e3d747ca70ad499102fa388ee9))
 - **FEAT**(auth): store PKCE verifiers per flow to survive overlapping flows ([#1662](https://github.com/supabase/supabase-flutter/issues/1662)). ([61bbbc5e](https://github.com/supabase/supabase-flutter/commit/61bbbc5e2fbd0e01a1efbcd4d0257286a6060934))
 - **DOCS**: fix inaccurate dartdoc comments across all packages ([#1659](https://github.com/supabase/supabase-flutter/issues/1659)). ([090ee978](https://github.com/supabase/supabase-flutter/commit/090ee9781ccdc7a749902830697d51251aa9f052))
 - **BREAKING** **REFACTOR**: process JSON through the AsyncJsonCodec interface ([#1751](https://github.com/supabase/supabase-flutter/issues/1751)). ([6969eb38](https://github.com/supabase/supabase-flutter/commit/6969eb3805cc1920f5a44902ae2ce660170c13b3))
 - **BREAKING** **REFACTOR**(postgrest): make the rest client and builders stateless ([#1748](https://github.com/supabase/supabase-flutter/issues/1748)). ([4efb8ce4](https://github.com/supabase/supabase-flutter/commit/4efb8ce4fcff225d7b601af1a5b351da530cb34d))
 - **BREAKING** **REFACTOR**: rework logging to emit only through the supabase logger hierarchy ([#1741](https://github.com/supabase/supabase-flutter/issues/1741)). ([d1642c80](https://github.com/supabase/supabase-flutter/commit/d1642c80c60d93cf3bf7919b0cef775470275ed9))
 - **BREAKING** **REFACTOR**: remove the dead setAccessToken mutators ([#1739](https://github.com/supabase/supabase-flutter/issues/1739)). ([ced47232](https://github.com/supabase/supabase-flutter/commit/ced47232edead42ce57d27b76227723817ef2367))
 - **BREAKING** **REFACTOR**: share one retry configuration across the clients ([#1738](https://github.com/supabase/supabase-flutter/issues/1738)). ([3b2a4855](https://github.com/supabase/supabase-flutter/commit/3b2a4855a5d2e83af17d3cd280189c6a89170741))
 - **BREAKING** **REFACTOR**(postgrest): fix the retried status codes to 503 and 520 ([#1737](https://github.com/supabase/supabase-flutter/issues/1737)). ([17487ff5](https://github.com/supabase/supabase-flutter/commit/17487ff5ecc4ca5df74f08d48cdb0bfac767fe8f))
 - **BREAKING** **REFACTOR**(postgrest): expose retry configuration as PostgrestRetryOptions ([#1731](https://github.com/supabase/supabase-flutter/issues/1731)). ([7c0cfe53](https://github.com/supabase/supabase-flutter/commit/7c0cfe53ca9366f703d52dd4a78105475439e4b8))
 - **BREAKING** **REFACTOR**(realtime): replace listener callbacks with streams ([#1706](https://github.com/supabase/supabase-flutter/issues/1706)). ([07345bf9](https://github.com/supabase/supabase-flutter/commit/07345bf9568a0ba495f1e34cb6ba542eddecc7e9))
 - **BREAKING** **REFACTOR**: spell out abbreviations in the public API ([#1712](https://github.com/supabase/supabase-flutter/issues/1712)). ([29286f43](https://github.com/supabase/supabase-flutter/commit/29286f4309a74da769ed7aad569daacba6dee7ae))
 - **BREAKING** **REFACTOR**: share a single HttpMethod enum across the packages ([#1678](https://github.com/supabase/supabase-flutter/issues/1678)). ([23d55c37](https://github.com/supabase/supabase-flutter/commit/23d55c376fe8e2aa0ff4083f2ff39488fe827979))
 - **BREAKING** **REFACTOR**: remove all deprecated APIs and dead public surface for v3 ([#1661](https://github.com/supabase/supabase-flutter/issues/1661)). ([1ffa0deb](https://github.com/supabase/supabase-flutter/commit/1ffa0deba0371585c7a4ac93795cf199a58e2353))
 - **BREAKING** **FIX**(gotrue): assert asyncStorage is provided for PKCE flow in the constructor ([#1489](https://github.com/supabase/supabase-flutter/issues/1489)). ([30729cc9](https://github.com/supabase/supabase-flutter/commit/30729cc9edcc3366504382dc5d7ba2dbe1e43251))
 - **BREAKING** **FIX**: make order() default to ascending ([#1658](https://github.com/supabase/supabase-flutter/issues/1658)). ([e06f2302](https://github.com/supabase/supabase-flutter/commit/e06f23025949dc2e8b1d4b3528619181ef8edde0))
 - **BREAKING** **FEAT**(realtime): support asynchronous encode/decode codecs ([#1684](https://github.com/supabase/supabase-flutter/issues/1684)). ([5c496198](https://github.com/supabase/supabase-flutter/commit/5c496198fb0cfb874f2a036b02862834bc739572))
 - **BREAKING** **FEAT**: rename the storage_client package to supabase_storage ([#1715](https://github.com/supabase/supabase-flutter/issues/1715)). ([6b0388f2](https://github.com/supabase/supabase-flutter/commit/6b0388f209c87dc57ee7281d211fff241e13ec6a))
 - **BREAKING** **FEAT**: rename the realtime_client package to supabase_realtime ([#1714](https://github.com/supabase/supabase-flutter/issues/1714)). ([d37bed56](https://github.com/supabase/supabase-flutter/commit/d37bed567711c8ed68590a002bb3f1a45432abcb))
 - **BREAKING** **FEAT**: rename the functions_client package to supabase_functions ([#1713](https://github.com/supabase/supabase-flutter/issues/1713)). ([eb4f3773](https://github.com/supabase/supabase-flutter/commit/eb4f3773e74dd62be5a768433d0a2497d643f110))
 - **BREAKING** **FEAT**: rename the gotrue package to supabase_auth ([#1697](https://github.com/supabase/supabase-flutter/issues/1697)). ([563b502e](https://github.com/supabase/supabase-flutter/commit/563b502ee64d161defddeceaaacc43615f39b75c))
 - **BREAKING** **CHORE**: give each package's Constants class a package-specific name ([#1677](https://github.com/supabase/supabase-flutter/issues/1677)). ([40f6d89c](https://github.com/supabase/supabase-flutter/commit/40f6d89c7fad32e49f028b2644914807fd731b70))

#### `supabase_flutter` - `v3.0.0-dev.1`

 - **REFACTOR**: share the test helpers through supabase_common ([#1745](https://github.com/supabase/supabase-flutter/issues/1745)). ([bcb41fa4](https://github.com/supabase/supabase-flutter/commit/bcb41fa4d9ef840c0380e641d3e45968084090c8))
 - **REFACTOR**: share the auth callback parameters and secure random helpers ([#1744](https://github.com/supabase/supabase-flutter/issues/1744)). ([66ac4901](https://github.com/supabase/supabase-flutter/commit/66ac4901c684b83faae96e13ac560d7efdac158e))
 - **FIX**(supabase_lints): enable lines_longer_than_80_chars and fix all violations ([#1655](https://github.com/supabase/supabase-flutter/issues/1655)). ([a08b6577](https://github.com/supabase/supabase-flutter/commit/a08b6577d002d0c7ae0d484ddd6da802922be37b))
 - **FEAT**: introduce the supabase_testing package ([#1747](https://github.com/supabase/supabase-flutter/issues/1747)). ([5a3aa9b4](https://github.com/supabase/supabase-flutter/commit/5a3aa9b4265385e3d747ca70ad499102fa388ee9))
 - **FEAT**(auth): store PKCE verifiers per flow to survive overlapping flows ([#1662](https://github.com/supabase/supabase-flutter/issues/1662)). ([61bbbc5e](https://github.com/supabase/supabase-flutter/commit/61bbbc5e2fbd0e01a1efbcd4d0257286a6060934))
 - **DOCS**: fix inaccurate dartdoc comments across all packages ([#1659](https://github.com/supabase/supabase-flutter/issues/1659)). ([090ee978](https://github.com/supabase/supabase-flutter/commit/090ee9781ccdc7a749902830697d51251aa9f052))
 - **DOCS**: add a v2 to v3 migration guide ([#1660](https://github.com/supabase/supabase-flutter/issues/1660)). ([aa1c1497](https://github.com/supabase/supabase-flutter/commit/aa1c14978c765ff8a0bce3a42e3fe9ca083eab32))
 - **BREAKING** **REFACTOR**: process JSON through the AsyncJsonCodec interface ([#1751](https://github.com/supabase/supabase-flutter/issues/1751)). ([6969eb38](https://github.com/supabase/supabase-flutter/commit/6969eb3805cc1920f5a44902ae2ce660170c13b3))
 - **BREAKING** **REFACTOR**: rework logging to emit only through the supabase logger hierarchy ([#1741](https://github.com/supabase/supabase-flutter/issues/1741)). ([d1642c80](https://github.com/supabase/supabase-flutter/commit/d1642c80c60d93cf3bf7919b0cef775470275ed9))
 - **BREAKING** **REFACTOR**: share one retry configuration across the clients ([#1738](https://github.com/supabase/supabase-flutter/issues/1738)). ([3b2a4855](https://github.com/supabase/supabase-flutter/commit/3b2a4855a5d2e83af17d3cd280189c6a89170741))
 - **BREAKING** **REFACTOR**(realtime): replace listener callbacks with streams ([#1706](https://github.com/supabase/supabase-flutter/issues/1706)). ([07345bf9](https://github.com/supabase/supabase-flutter/commit/07345bf9568a0ba495f1e34cb6ba542eddecc7e9))
 - **BREAKING** **REFACTOR**(auth): return a Uri from OAuthResponse.url instead of a String ([#1729](https://github.com/supabase/supabase-flutter/issues/1729)). ([c8a66f10](https://github.com/supabase/supabase-flutter/commit/c8a66f100c9e1e1c899829cddc63aa7f1d230e93))
 - **BREAKING** **REFACTOR**: spell out abbreviations in the public API ([#1712](https://github.com/supabase/supabase-flutter/issues/1712)). ([29286f43](https://github.com/supabase/supabase-flutter/commit/29286f4309a74da769ed7aad569daacba6dee7ae))
 - **BREAKING** **REFACTOR**: split every service exception into a client and an api base ([#1644](https://github.com/supabase/supabase-flutter/issues/1644)). ([0202c332](https://github.com/supabase/supabase-flutter/commit/0202c33249828dc96a778af5fd72520ca5234a46))
 - **BREAKING** **REFACTOR**: remove analyzer ignores by fixing the underlying code ([#1675](https://github.com/supabase/supabase-flutter/issues/1675)). ([9f367d77](https://github.com/supabase/supabase-flutter/commit/9f367d77f8f1e1723a985885db0de45123dce6f4))
 - **BREAKING** **REFACTOR**: remove all deprecated APIs and dead public surface for v3 ([#1661](https://github.com/supabase/supabase-flutter/issues/1661)). ([1ffa0deb](https://github.com/supabase/supabase-flutter/commit/1ffa0deba0371585c7a4ac93795cf199a58e2353))
 - **BREAKING** **REFACTOR**(realtime): clean up connection naming on RealtimeClient ([#1404](https://github.com/supabase/supabase-flutter/issues/1404)). ([4344c346](https://github.com/supabase/supabase-flutter/commit/4344c346164f731ff394cf8384bebac21f743a94))
 - **BREAKING** **FIX**(auth): return Uri from getSSOSignInUrl instead of String ([#1722](https://github.com/supabase/supabase-flutter/issues/1722)). ([9aa2e767](https://github.com/supabase/supabase-flutter/commit/9aa2e76788f74b7a890c9a0e2f45e3f4ca44424b))
 - **BREAKING** **FIX**(supabase_flutter): persist the session with SharedPreferencesAsync ([#1680](https://github.com/supabase/supabase-flutter/issues/1680)). ([41500b73](https://github.com/supabase/supabase-flutter/commit/41500b73e207cc812c2d42e4e4f4a79127e0502b))
 - **BREAKING** **FIX**: release retained resources on dispose ([#1668](https://github.com/supabase/supabase-flutter/issues/1668)). ([d21d8c03](https://github.com/supabase/supabase-flutter/commit/d21d8c03dd2ebbad5713f28157e2c9445e13c7e0))
 - **BREAKING** **FIX**(gotrue): emit userUpdated instead of signedIn when an email change is confirmed ([#1664](https://github.com/supabase/supabase-flutter/issues/1664)). ([7a042416](https://github.com/supabase/supabase-flutter/commit/7a042416ce190f22f02d0683ecd1fdc84a29ec5a))
 - **BREAKING** **FEAT**: rename the storage_client package to supabase_storage ([#1715](https://github.com/supabase/supabase-flutter/issues/1715)). ([6b0388f2](https://github.com/supabase/supabase-flutter/commit/6b0388f209c87dc57ee7281d211fff241e13ec6a))
 - **BREAKING** **FEAT**: rename the realtime_client package to supabase_realtime ([#1714](https://github.com/supabase/supabase-flutter/issues/1714)). ([d37bed56](https://github.com/supabase/supabase-flutter/commit/d37bed567711c8ed68590a002bb3f1a45432abcb))
 - **BREAKING** **FEAT**: rename the functions_client package to supabase_functions ([#1713](https://github.com/supabase/supabase-flutter/issues/1713)). ([eb4f3773](https://github.com/supabase/supabase-flutter/commit/eb4f3773e74dd62be5a768433d0a2497d643f110))
 - **BREAKING** **FEAT**: rename the gotrue package to supabase_auth ([#1697](https://github.com/supabase/supabase-flutter/issues/1697)). ([563b502e](https://github.com/supabase/supabase-flutter/commit/563b502ee64d161defddeceaaacc43615f39b75c))
 - **BREAKING** **CHORE**: give each package's Constants class a package-specific name ([#1677](https://github.com/supabase/supabase-flutter/issues/1677)). ([40f6d89c](https://github.com/supabase/supabase-flutter/commit/40f6d89c7fad32e49f028b2644914807fd731b70))

#### `iceberg` - `v0.1.0`

 - **REFACTOR**: share the test helpers through supabase_common ([#1745](https://github.com/supabase/supabase-flutter/issues/1745)). ([bcb41fa4](https://github.com/supabase/supabase-flutter/commit/bcb41fa4d9ef840c0380e641d3e45968084090c8))
 - **REFACTOR**: share the auth callback parameters and secure random helpers ([#1744](https://github.com/supabase/supabase-flutter/issues/1744)). ([66ac4901](https://github.com/supabase/supabase-flutter/commit/66ac4901c684b83faae96e13ac560d7efdac158e))
 - **FEAT**: introduce the supabase_testing package ([#1747](https://github.com/supabase/supabase-flutter/issues/1747)). ([5a3aa9b4](https://github.com/supabase/supabase-flutter/commit/5a3aa9b4265385e3d747ca70ad499102fa388ee9))
 - **BREAKING** **REFACTOR**(storage): share one SortDirection enum across the packages ([#1752](https://github.com/supabase/supabase-flutter/issues/1752)). ([38396ed5](https://github.com/supabase/supabase-flutter/commit/38396ed5a40d04f24096a816bfead0d57f440394))
 - **BREAKING** **REFACTOR**: rework logging to emit only through the supabase logger hierarchy ([#1741](https://github.com/supabase/supabase-flutter/issues/1741)). ([d1642c80](https://github.com/supabase/supabase-flutter/commit/d1642c80c60d93cf3bf7919b0cef775470275ed9))
 - **BREAKING** **REFACTOR**(storage): move the Iceberg catalog into its own package ([#1711](https://github.com/supabase/supabase-flutter/issues/1711)). ([26fc503d](https://github.com/supabase/supabase-flutter/commit/26fc503d8a452f2ce6292c55bcee1f32784fb52d))


## 2026-08-05

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.27.1`](#gotrue---v2271)
 - [`postgrest` - `v2.9.1`](#postgrest---v291)
 - [`realtime_client` - `v2.13.0`](#realtime_client---v2130)
 - [`storage_client` - `v2.8.0`](#storage_client---v280)
 - [`supabase` - `v2.16.0`](#supabase---v2160)
 - [`supabase_common` - `v0.1.2`](#supabase_common---v012)
 - [`supabase_typegen` - `v0.1.1`](#supabase_typegen---v011)
 - [`supabase_flutter` - `v2.17.1`](#supabase_flutter---v2171)
 - [`functions_client` - `v2.7.1`](#functions_client---v271)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_flutter` - `v2.17.1`
 - `functions_client` - `v2.7.1`

---

#### `gotrue` - `v2.27.1`

 - **REFACTOR**(supabase_common): share the local stack test configuration ([#1640](https://github.com/supabase/supabase-flutter/issues/1640)). ([a08f06d3](https://github.com/supabase/supabase-flutter/commit/a08f06d3b746d1fa5e3cd17c3370fe10466cb69b))

#### `postgrest` - `v2.9.1`

 - **REFACTOR**(supabase_common): share the local stack test configuration ([#1640](https://github.com/supabase/supabase-flutter/issues/1640)). ([a08f06d3](https://github.com/supabase/supabase-flutter/commit/a08f06d3b746d1fa5e3cd17c3370fe10466cb69b))
 - **DOCS**(postgrest): document that order() defaults to descending ([#1637](https://github.com/supabase/supabase-flutter/issues/1637)). ([dc93d761](https://github.com/supabase/supabase-flutter/commit/dc93d7618328ba51e897dd2c4dc571668b2eb6b5))

#### `realtime_client` - `v2.13.0`

 - **REFACTOR**(supabase_common): share the local stack test configuration ([#1640](https://github.com/supabase/supabase-flutter/issues/1640)). ([a08f06d3](https://github.com/supabase/supabase-flutter/commit/a08f06d3b746d1fa5e3cd17c3370fe10466cb69b))
 - **FIX**(realtime): forward all caller opts from track() to send() ([#1620](https://github.com/supabase/supabase-flutter/issues/1620)). ([64298be1](https://github.com/supabase/supabase-flutter/commit/64298be14e2294caa08be0d6e121e1c0997e95c3))
 - **FIX**(realtime): UTF-8 encode broadcast header fields in serializer ([#1618](https://github.com/supabase/supabase-flutter/issues/1618)). ([86afeb2c](https://github.com/supabase/supabase-flutter/commit/86afeb2cae7d21350e7d5db750af4d2bbdcb5797))
 - **FIX**(realtime_client): stop throwing internally when converting null cell values ([#1612](https://github.com/supabase/supabase-flutter/issues/1612)). ([42068e47](https://github.com/supabase/supabase-flutter/commit/42068e47191dd9594425cc7a8cf32b4aed37cb55))
 - **FEAT**(realtime): block adding postgres_changes listener after subscribe ([#1617](https://github.com/supabase/supabase-flutter/issues/1617)). ([3592fda3](https://github.com/supabase/supabase-flutter/commit/3592fda32b61668f3b8c225f299bed1c227207c6))

#### `storage_client` - `v2.8.0`

 - **REFACTOR**(supabase_common): share the local stack test configuration ([#1640](https://github.com/supabase/supabase-flutter/issues/1640)). ([a08f06d3](https://github.com/supabase/supabase-flutter/commit/a08f06d3b746d1fa5e3cd17c3370fe10466cb69b))
 - **FEAT**(storage): add purgeCache to invalidate CDN cache for a single object ([#1607](https://github.com/supabase/supabase-flutter/issues/1607)). ([4acd0a01](https://github.com/supabase/supabase-flutter/commit/4acd0a01eadc2671c3f9446f323cab84e943aaeb))

#### `supabase` - `v2.16.0`

 - **REFACTOR**(supabase_common): share the local stack test configuration ([#1640](https://github.com/supabase/supabase-flutter/issues/1640)). ([a08f06d3](https://github.com/supabase/supabase-flutter/commit/a08f06d3b746d1fa5e3cd17c3370fe10466cb69b))
 - **REFACTOR**(supabase): rename stream regex filters and cover stream filters with tests ([#1639](https://github.com/supabase/supabase-flutter/issues/1639)). ([b9c31bb2](https://github.com/supabase/supabase-flutter/commit/b9c31bb24e0f7efb6ec5ea127498dd197680bb8a))
 - **FIX**(functions): never send new-format API key as Bearer; warn on unrecognized sb_ key subtype ([#1615](https://github.com/supabase/supabase-flutter/issues/1615)). ([1e5a379b](https://github.com/supabase/supabase-flutter/commit/1e5a379b0091f62adaf27bb09c3e7c5192aa0150))
 - **FEAT**: support more realtime filters and multiple filters for stream ([#1610](https://github.com/supabase/supabase-flutter/issues/1610)). ([54470639](https://github.com/supabase/supabase-flutter/commit/5447063948f57308848391a8928951b4b1f21ae7))

#### `supabase_common` - `v0.1.2`

 - **REFACTOR**(supabase_common): share the local stack test configuration ([#1640](https://github.com/supabase/supabase-flutter/issues/1640)). ([a08f06d3](https://github.com/supabase/supabase-flutter/commit/a08f06d3b746d1fa5e3cd17c3370fe10466cb69b))

#### `supabase_typegen` - `v0.1.1`

 - **FEAT**(typegen): add supabase_typegen skeleton package ([#1636](https://github.com/supabase/supabase-flutter/issues/1636)). ([91f26da0](https://github.com/supabase/supabase-flutter/commit/91f26da084369e88ad378127632d9326cef863a0))


## 2026-07-15

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`functions_client` - `v2.7.0`](#functions_client---v270)
 - [`gotrue` - `v2.27.0`](#gotrue---v2270)
 - [`postgrest` - `v2.9.0`](#postgrest---v290)
 - [`realtime_client` - `v2.12.0`](#realtime_client---v2120)
 - [`storage_client` - `v2.7.0`](#storage_client---v270)
 - [`supabase` - `v2.15.0`](#supabase---v2150)
 - [`supabase_common` - `v0.1.1`](#supabase_common---v011)
 - [`supabase_flutter` - `v2.17.0`](#supabase_flutter---v2170)
 - [`supabase_lints` - `v0.1.1`](#supabase_lints---v011)

---

#### `functions_client` - `v2.7.0`

 - **REFACTOR**: extract shared code into supabase_common package ([#1573](https://github.com/supabase/supabase-flutter/issues/1573)). ([46601bbb](https://github.com/supabase/supabase-flutter/commit/46601bbb80ca2f52929f8e0c2a6e5456d3e32360))
 - **FEAT**(functions): add request cancellation to invoke via abortSignal ([#1593](https://github.com/supabase/supabase-flutter/issues/1593)). ([b994dabd](https://github.com/supabase/supabase-flutter/commit/b994dabdb23aa43540bef6953d739c48521bb532))
 - **FEAT**(functions): expose FunctionsFetchException/FunctionsRelayException/FunctionsHttpException subtypes ([#1545](https://github.com/supabase/supabase-flutter/issues/1545)). ([2d3a7202](https://github.com/supabase/supabase-flutter/commit/2d3a720215837722e25c51507d6be8c6f8f3edb7))

#### `gotrue` - `v2.27.0`

 - **REFACTOR**: modernize dart syntax across client packages ([#1574](https://github.com/supabase/supabase-flutter/issues/1574)). ([b74fdfee](https://github.com/supabase/supabase-flutter/commit/b74fdfee05c90d40dd3f0676ca86bd92e6013c65))
 - **REFACTOR**: extract shared code into supabase_common package ([#1573](https://github.com/supabase/supabase-flutter/issues/1573)). ([46601bbb](https://github.com/supabase/supabase-flutter/commit/46601bbb80ca2f52929f8e0c2a6e5456d3e32360))
 - **REFACTOR**: drop retry dependency in favor of an in-house helper ([#1571](https://github.com/supabase/supabase-flutter/issues/1571)). ([b81d2121](https://github.com/supabase/supabase-flutter/commit/b81d212159f15bf4d9515acf75430550a715664d))
 - **REFACTOR**(gotrue): drop rxdart dependency ([#1566](https://github.com/supabase/supabase-flutter/issues/1566)). ([3f70d5ed](https://github.com/supabase/supabase-flutter/commit/3f70d5edcea9e000156742a29f2a0ae3fb1d112b))
 - **REFACTOR**(gotrue): derive OAuth client enum values from the snakeCase extension ([#1562](https://github.com/supabase/supabase-flutter/issues/1562)). ([ed50706f](https://github.com/supabase/supabase-flutter/commit/ed50706f0b026a3c30ece0b64f5e9e925a2262ca))
 - **REFACTOR**(gotrue): drop jwt_decode dependency in favor of dart_jsonwebtoken ([#1565](https://github.com/supabase/supabase-flutter/issues/1565)). ([b1157efa](https://github.com/supabase/supabase-flutter/commit/b1157efaed65b8127dae0afbd61043d39f9ea2b0))
 - **REFACTOR**(auth): use OAuthProvider.name and cover custom OIDC providers ([#1555](https://github.com/supabase/supabase-flutter/issues/1555)). ([ebb7564d](https://github.com/supabase/supabase-flutter/commit/ebb7564d7112e208b8d38f0279f949b733afca31))
 - **FEAT**(auth): send PKCE code_challenge in updateUser when changing email ([#1601](https://github.com/supabase/supabase-flutter/issues/1601)). ([59d349e4](https://github.com/supabase/supabase-flutter/commit/59d349e43f873389ed3aec6b87a3f4ae4e85c8df))
 - **FEAT**(auth): support friendlyName and user.name fallback for WebAuthn passkey enrollment ([#1603](https://github.com/supabase/supabase-flutter/issues/1603)). ([558b0346](https://github.com/supabase/supabase-flutter/commit/558b03461441d340b1656606d1086382481611f8))
 - **FEAT**(auth): add signInWithWeb3 for Web3 wallet authentication ([#1590](https://github.com/supabase/supabase-flutter/issues/1590)). ([20a82beb](https://github.com/supabase/supabase-flutter/commit/20a82beb2eed6bc2dca86f14aefe0d58e0796c4f))
 - **FEAT**(postgrest): configurable auto-retry and request timeout ([#1560](https://github.com/supabase/supabase-flutter/issues/1560)). ([59d4b3af](https://github.com/supabase/supabase-flutter/commit/59d4b3af227e15a53208146a2930981526a39599))
 - **FEAT**(auth): add OAuth server listGrants and revokeGrant methods ([#1561](https://github.com/supabase/supabase-flutter/issues/1561)). ([67fed239](https://github.com/supabase/supabase-flutter/commit/67fed239e52e0f02213bee7ae71cb043473efe28))
 - **FEAT**(auth): add async getSession() with on-demand refresh ([#1563](https://github.com/supabase/supabase-flutter/issues/1563)). ([0b1d9b6b](https://github.com/supabase/supabase-flutter/commit/0b1d9b6b61adf9f66ed6716032b1a25f096604ce))
 - **FEAT**(gotrue): add channel parameter to mfa.challenge() ([#1547](https://github.com/supabase/supabase-flutter/issues/1547)). ([3bde140e](https://github.com/supabase/supabase-flutter/commit/3bde140e214f6e2928108ec496eb0e96bb9ac258))
 - **FEAT**(gotrue): add currentPassword to UserAttributes ([#1554](https://github.com/supabase/supabase-flutter/issues/1554)). ([b04c6419](https://github.com/supabase/supabase-flutter/commit/b04c6419785842c9d2af1337206b572adcb367c1))

#### `postgrest` - `v2.9.0`

 - **REFACTOR**: modernize dart syntax across client packages ([#1574](https://github.com/supabase/supabase-flutter/issues/1574)). ([b74fdfee](https://github.com/supabase/supabase-flutter/commit/b74fdfee05c90d40dd3f0676ca86bd92e6013c65))
 - **REFACTOR**: extract shared code into supabase_common package ([#1573](https://github.com/supabase/supabase-flutter/issues/1573)). ([46601bbb](https://github.com/supabase/supabase-flutter/commit/46601bbb80ca2f52929f8e0c2a6e5456d3e32360))
 - **FEAT**(postgrest): configurable auto-retry and request timeout ([#1560](https://github.com/supabase/supabase-flutter/issues/1560)). ([59d4b3af](https://github.com/supabase/supabase-flutter/commit/59d4b3af227e15a53208146a2930981526a39599))
 - **FEAT**(postgrest): abort requests ([#1368](https://github.com/supabase/supabase-flutter/issues/1368)). ([c267e4fa](https://github.com/supabase/supabase-flutter/commit/c267e4fa4128508492ddd35651842abee7b41a7e))
 - **FEAT**(database): add dryRun and stripNulls query modifiers ([#1559](https://github.com/supabase/supabase-flutter/issues/1559)). ([896bc1f7](https://github.com/supabase/supabase-flutter/commit/896bc1f71094fad8e390b47d50d5d424011749b0))

#### `realtime_client` - `v2.12.0`

 - **REFACTOR**: modernize dart syntax across client packages ([#1574](https://github.com/supabase/supabase-flutter/issues/1574)). ([b74fdfee](https://github.com/supabase/supabase-flutter/commit/b74fdfee05c90d40dd3f0676ca86bd92e6013c65))
 - **REFACTOR**: extract shared code into supabase_common package ([#1573](https://github.com/supabase/supabase-flutter/issues/1573)). ([46601bbb](https://github.com/supabase/supabase-flutter/commit/46601bbb80ca2f52929f8e0c2a6e5456d3e32360))
 - **FIX**(realtime_client): faster channel rejoin on web ([#1471](https://github.com/supabase/supabase-flutter/issues/1471)). ([bc06a310](https://github.com/supabase/supabase-flutter/commit/bc06a310cf09bdba87668695b48bc8b8f353c495))
 - **FIX**(realtime): patch channel join payloads with access token before flushing ([#1553](https://github.com/supabase/supabase-flutter/issues/1553)). ([e5de0c07](https://github.com/supabase/supabase-flutter/commit/e5de0c075a36129e75462d15b61d0da571e99bc9))
 - **FEAT**(realtime): defer socket disconnect when channels become empty ([#1589](https://github.com/supabase/supabase-flutter/issues/1589)). ([0055d1dc](https://github.com/supabase/supabase-flutter/commit/0055d1dcb6f9a0d2727d908bc68077af707327d0))

#### `storage_client` - `v2.7.0`

 - **REFACTOR**: modernize dart syntax across client packages ([#1574](https://github.com/supabase/supabase-flutter/issues/1574)). ([b74fdfee](https://github.com/supabase/supabase-flutter/commit/b74fdfee05c90d40dd3f0676ca86bd92e6013c65))
 - **REFACTOR**: extract shared code into supabase_common package ([#1573](https://github.com/supabase/supabase-flutter/issues/1573)). ([46601bbb](https://github.com/supabase/supabase-flutter/commit/46601bbb80ca2f52929f8e0c2a6e5456d3e32360))
 - **REFACTOR**: drop retry dependency in favor of an in-house helper ([#1571](https://github.com/supabase/supabase-flutter/issues/1571)). ([b81d2121](https://github.com/supabase/supabase-flutter/commit/b81d212159f15bf4d9515acf75430550a715664d))
 - **REFACTOR**(storage): drop direct http_parser dependency ([#1570](https://github.com/supabase/supabase-flutter/issues/1570)). ([6dadaefb](https://github.com/supabase/supabase-flutter/commit/6dadaefbf847f254789c1f848b456c21cdd29d3e))
 - **FIX**(storage): guard against empty transform routing through render endpoint ([#1551](https://github.com/supabase/supabase-flutter/issues/1551)). ([3f3e6f6c](https://github.com/supabase/supabase-flutter/commit/3f3e6f6c52dfb6020e4ea63b25a26eef855c50eb))
 - **FIX**(storage): make storage_client WASM-compatible ([#1543](https://github.com/supabase/supabase-flutter/issues/1543)). ([7097b2ce](https://github.com/supabase/supabase-flutter/commit/7097b2ce6fdf206d56bdefb682d3ac5e43c8572d))
 - **FEAT**(storage): add analytics (Iceberg) bucket CRUD ([#1588](https://github.com/supabase/supabase-flutter/issues/1588)). ([e3eeb9e6](https://github.com/supabase/supabase-flutter/commit/e3eeb9e6b89465a2f76ef243b42be7a14cbcf174))
 - **FEAT**(storage): add vector buckets support ([#1585](https://github.com/supabase/supabase-flutter/issues/1585)). ([4f7fcc63](https://github.com/supabase/supabase-flutter/commit/4f7fcc63ad9b5d2d4b73e41d37e1ca145440e826))
 - **FEAT**(storage): add downloadStream for streaming file downloads ([#1580](https://github.com/supabase/supabase-flutter/issues/1580)). ([8b839a10](https://github.com/supabase/supabase-flutter/commit/8b839a1028e591d7125e15b66164aa56e4d441e9))
 - **FEAT**(storage): add listPaginated for cursor-based file listing ([#1579](https://github.com/supabase/supabase-flutter/issues/1579)). ([a6428c64](https://github.com/supabase/supabase-flutter/commit/a6428c6481c0b9d8d7a5b91d9e2c5424ed3f5c25))
 - **FEAT**(storage): add cacheNonce parameter for cache invalidation ([#1578](https://github.com/supabase/supabase-flutter/issues/1578)). ([a9ff8086](https://github.com/supabase/supabase-flutter/commit/a9ff808653f16457f6caa8938610292888d65e17))
 - **FEAT**(storage): support filter/sort/pagination options on listBuckets() ([#1557](https://github.com/supabase/supabase-flutter/issues/1557)). ([b72739e2](https://github.com/supabase/supabase-flutter/commit/b72739e231e964a867499c36c08910ef04aa78f9))

#### `supabase` - `v2.15.0`

 - **REFACTOR**(supabase): convert private stream-builder holders to records ([#1575](https://github.com/supabase/supabase-flutter/issues/1575)). ([58c2dad4](https://github.com/supabase/supabase-flutter/commit/58c2dad4968d6be36c92ffaa983127827ac97c73))
 - **REFACTOR**: modernize dart syntax across client packages ([#1574](https://github.com/supabase/supabase-flutter/issues/1574)). ([b74fdfee](https://github.com/supabase/supabase-flutter/commit/b74fdfee05c90d40dd3f0676ca86bd92e6013c65))
 - **REFACTOR**: extract shared code into supabase_common package ([#1573](https://github.com/supabase/supabase-flutter/issues/1573)). ([46601bbb](https://github.com/supabase/supabase-flutter/commit/46601bbb80ca2f52929f8e0c2a6e5456d3e32360))
 - **REFACTOR**(supabase): drop rxdart dependency ([#1569](https://github.com/supabase/supabase-flutter/issues/1569)). ([51dcf0f4](https://github.com/supabase/supabase-flutter/commit/51dcf0f45439f1133a7a97f5ae9929ed3b39076e))
 - **FIX**(supabase_common): align platform stats casing with other SDKs ([#1596](https://github.com/supabase/supabase-flutter/issues/1596)). ([97a6fa6e](https://github.com/supabase/supabase-flutter/commit/97a6fa6eb1f7d5f58b693a5e175fbfe4fe7d2c17))
 - **FIX**(realtime_client): faster channel rejoin on web ([#1471](https://github.com/supabase/supabase-flutter/issues/1471)). ([bc06a310](https://github.com/supabase/supabase-flutter/commit/bc06a310cf09bdba87668695b48bc8b8f353c495))
 - **FEAT**(realtime): defer socket disconnect when channels become empty ([#1589](https://github.com/supabase/supabase-flutter/issues/1589)). ([0055d1dc](https://github.com/supabase/supabase-flutter/commit/0055d1dcb6f9a0d2727d908bc68077af707327d0))
 - **FEAT**(postgrest): configurable auto-retry and request timeout ([#1560](https://github.com/supabase/supabase-flutter/issues/1560)). ([59d4b3af](https://github.com/supabase/supabase-flutter/commit/59d4b3af227e15a53208146a2930981526a39599))
 - **FEAT**(client): add opt-in trace context propagation headers ([#1564](https://github.com/supabase/supabase-flutter/issues/1564)). ([85780e60](https://github.com/supabase/supabase-flutter/commit/85780e607a00904870fe7f68dbd45ee5797256b6))
 - **FEAT**(auth): add async getSession() with on-demand refresh ([#1563](https://github.com/supabase/supabase-flutter/issues/1563)). ([0b1d9b6b](https://github.com/supabase/supabase-flutter/commit/0b1d9b6b61adf9f66ed6716032b1a25f096604ce))

#### `supabase_common` - `v0.1.1`

 - **REFACTOR**: extract shared code into supabase_common package ([#1573](https://github.com/supabase/supabase-flutter/issues/1573)). ([46601bbb](https://github.com/supabase/supabase-flutter/commit/46601bbb80ca2f52929f8e0c2a6e5456d3e32360))
 - **FIX**(supabase_common): align platform stats casing with other SDKs ([#1596](https://github.com/supabase/supabase-flutter/issues/1596)). ([97a6fa6e](https://github.com/supabase/supabase-flutter/commit/97a6fa6eb1f7d5f58b693a5e175fbfe4fe7d2c17))

#### `supabase_flutter` - `v2.17.0`

 - **REFACTOR**: extract shared code into supabase_common package ([#1573](https://github.com/supabase/supabase-flutter/issues/1573)). ([46601bbb](https://github.com/supabase/supabase-flutter/commit/46601bbb80ca2f52929f8e0c2a6e5456d3e32360))
 - **FIX**(realtime_client): faster channel rejoin on web ([#1471](https://github.com/supabase/supabase-flutter/issues/1471)). ([bc06a310](https://github.com/supabase/supabase-flutter/commit/bc06a310cf09bdba87668695b48bc8b8f353c495))
 - **FEAT**(auth): support friendlyName and user.name fallback for WebAuthn passkey enrollment ([#1603](https://github.com/supabase/supabase-flutter/issues/1603)). ([558b0346](https://github.com/supabase/supabase-flutter/commit/558b03461441d340b1656606d1086382481611f8))
 - **FEAT**(client): add opt-in trace context propagation headers ([#1564](https://github.com/supabase/supabase-flutter/issues/1564)). ([85780e60](https://github.com/supabase/supabase-flutter/commit/85780e607a00904870fe7f68dbd45ee5797256b6))
 - **FEAT**(client): add session-URL-detection predicate and persistSession flag ([#1558](https://github.com/supabase/supabase-flutter/issues/1558)). ([c8b02ed0](https://github.com/supabase/supabase-flutter/commit/c8b02ed062d78145671eecc2504875c19377a221))
 - **DOCS**(auth): document getOAuthSignInUrl for URL-without-launch, mark oauth parity implemented ([#1548](https://github.com/supabase/supabase-flutter/issues/1548)). ([1a1c95bf](https://github.com/supabase/supabase-flutter/commit/1a1c95bf178a0af8301d54366ebbf999f911d8f0))

#### `supabase_lints` - `v0.1.1`

 - **REFACTOR**: modernize dart syntax across client packages ([#1574](https://github.com/supabase/supabase-flutter/issues/1574)). ([b74fdfee](https://github.com/supabase/supabase-flutter/commit/b74fdfee05c90d40dd3f0676ca86bd92e6013c65))


## 2026-07-07

### Changes

---

Packages with breaking changes:

 - [`gotrue` - `v2.26.0`](#gotrue---v2260)

Packages with other changes:

 - [`realtime_client` - `v2.11.0`](#realtime_client---v2110)
 - [`supabase` - `v2.14.0`](#supabase---v2140)
 - [`supabase_flutter` - `v2.16.0`](#supabase_flutter---v2160)

---

#### `gotrue` - `v2.26.0`

 - **FIX**(gotrue): OAuth server throws FormatException instead of ArgumentE… ([#1535](https://github.com/supabase/supabase-flutter/issues/1535)). ([da0f6e02](https://github.com/supabase/supabase-flutter/commit/da0f6e0236f52cd8dfb087257dbedd4a9de97533))
 - **FEAT**(gotrue): add custom OAuth providers admin API with custom_claims_allowlist ([#1519](https://github.com/supabase/supabase-flutter/issues/1519)). ([122e5cf2](https://github.com/supabase/supabase-flutter/commit/122e5cf2036877c32ce92f807d5a9077d991a7e7))
 - **BREAKING** **FIX**(gotrue): handle already-consented OAuth authorization responses ([#1536](https://github.com/supabase/supabase-flutter/issues/1536)). ([22d41234](https://github.com/supabase/supabase-flutter/commit/22d412346a748d282b39004771f175e37c504a5a))

#### `realtime_client` - `v2.11.0`

 - **FEAT**(realtime_client): support new postgres changes filter operators, multi-filter, column selection, and replication-ready events ([#1526](https://github.com/supabase/supabase-flutter/issues/1526)). ([1f9d2951](https://github.com/supabase/supabase-flutter/commit/1f9d29516032c1f4bd8416fd7fa36737a335afaf))

#### `supabase` - `v2.14.0`

 - **FEAT**(realtime_client): support new postgres changes filter operators, multi-filter, column selection, and replication-ready events ([#1526](https://github.com/supabase/supabase-flutter/issues/1526)). ([1f9d2951](https://github.com/supabase/supabase-flutter/commit/1f9d29516032c1f4bd8416fd7fa36737a335afaf))

#### `supabase_flutter` - `v2.16.0`

 - **FIX**(supabase_flutter): drop passkeys requireResidentKey workaround, bump dependency ([#1521](https://github.com/supabase/supabase-flutter/issues/1521)). ([7907c6cb](https://github.com/supabase/supabase-flutter/commit/7907c6cbc3dc31500a5cf85a81b97efc04f3006c))
 - **FEAT**(supabase_flutter): default debug logging off under flutter test ([#1530](https://github.com/supabase/supabase-flutter/issues/1530)). ([941ee804](https://github.com/supabase/supabase-flutter/commit/941ee80498f7f6d1351351aca449b8a5bc2655da))


## 2026-07-03

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`functions_client` - `v2.6.4`](#functions_client---v264)
 - [`gotrue` - `v2.25.0`](#gotrue---v2250)
 - [`postgrest` - `v2.8.0`](#postgrest---v280)
 - [`realtime_client` - `v2.10.0`](#realtime_client---v2100)
 - [`storage_client` - `v2.6.0`](#storage_client---v260)
 - [`supabase_flutter` - `v2.15.4`](#supabase_flutter---v2154)
 - [`supabase` - `v2.13.4`](#supabase---v2134)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.13.4`

---

#### `functions_client` - `v2.6.4`

 - **FIX**(functions): don't lose error status on a non-JSON body labeled JSON ([#1507](https://github.com/supabase/supabase-flutter/issues/1507)). ([925b46e1](https://github.com/supabase/supabase-flutter/commit/925b46e118e62884dd65505e7a753e0f51958b4c))

#### `gotrue` - `v2.25.0`

 - **FEAT**(gotrue): add shouldSoftDelete option to admin deleteUser ([#1513](https://github.com/supabase/supabase-flutter/issues/1513)). ([30e9f22f](https://github.com/supabase/supabase-flutter/commit/30e9f22f8572bb8a0d734978b011dc1f8950211c))

#### `postgrest` - `v2.8.0`

 - **FIX**(postgrest): override limit and offset instead of appending duplicates ([#1512](https://github.com/supabase/supabase-flutter/issues/1512)). ([f1c80d60](https://github.com/supabase/supabase-flutter/commit/f1c80d60113dc9a6cd37fd1fdb89b9eda25cf8a2))
 - **FEAT**(postgrest): add format option to explain() ([#1516](https://github.com/supabase/supabase-flutter/issues/1516)). ([e549d390](https://github.com/supabase/supabase-flutter/commit/e549d39021edc624ca422a18321f312cb95f5826))

#### `realtime_client` - `v2.10.0`

 - **FIX**(realtime): preserve nested empty maps in Message.toJson() ([#1518](https://github.com/supabase/supabase-flutter/issues/1518)). ([1777a225](https://github.com/supabase/supabase-flutter/commit/1777a225b0bf150a089abc06fbeb9b14cd6ace8d))
 - **FIX**(realtime): escape quotes and backslashes in `in` filter values ([#1506](https://github.com/supabase/supabase-flutter/issues/1506)). ([30349e22](https://github.com/supabase/supabase-flutter/commit/30349e228f1d6e75610db51d9e081fc47450660c))
 - **FEAT**(realtime): add onHeartbeat stream to RealtimeClient ([#1517](https://github.com/supabase/supabase-flutter/issues/1517)). ([d8c66cb0](https://github.com/supabase/supabase-flutter/commit/d8c66cb035600fed088544be9ed1869fb4a0a0eb))

#### `storage_client` - `v2.6.0`

 - **FEAT**(storage): add download option to signed and public URLs ([#1514](https://github.com/supabase/supabase-flutter/issues/1514)). ([2c0370c1](https://github.com/supabase/supabase-flutter/commit/2c0370c19ac08f6d9e5b09fd2025cbee0f6f3ec2))
 - **FEAT**(storage): add upsert option to createSignedUploadUrl ([#1515](https://github.com/supabase/supabase-flutter/issues/1515)). ([6f6ea5cd](https://github.com/supabase/supabase-flutter/commit/6f6ea5cd947a8b86fc5b7f8356f8e3db2ea08d36))

#### `supabase_flutter` - `v2.15.4`

 - **FIX**(supabase_flutter): preserve hash routes and repeated query keys when clearing auth params ([#1511](https://github.com/supabase/supabase-flutter/issues/1511)). ([4fca4126](https://github.com/supabase/supabase-flutter/commit/4fca4126fe3649f218b296b0e40bb4bc2de87890))


## 2026-07-01

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.24.0`](#gotrue---v2240)
 - [`postgrest` - `v2.7.4`](#postgrest---v274)
 - [`realtime_client` - `v2.9.1`](#realtime_client---v291)
 - [`supabase_flutter` - `v2.15.3`](#supabase_flutter---v2153)
 - [`supabase` - `v2.13.3`](#supabase---v2133)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.13.3`

---

#### `gotrue` - `v2.24.0`

 - **FIX**(gotrue): handle access token without amr claim in getAuthenticatorAssuranceLevel ([#1478](https://github.com/supabase/supabase-flutter/issues/1478)). ([63a91f2e](https://github.com/supabase/supabase-flutter/commit/63a91f2e20e7000898b91ada76678e11687e0fbb))
 - **FIX**(gotrue): allow TOTP MFA enrollment without an issuer ([#1501](https://github.com/supabase/supabase-flutter/issues/1501)). ([3a84e4e5](https://github.com/supabase/supabase-flutter/commit/3a84e4e5f122958e1706bf80ecc6083ad7055ab8))
 - **FEAT**(gotrue): add user-facing OAuth 2.1 server authorization API ([#1499](https://github.com/supabase/supabase-flutter/issues/1499)). ([4f98f493](https://github.com/supabase/supabase-flutter/commit/4f98f493e4848ce03822cb8699db18234a3ec7c7))

#### `postgrest` - `v2.7.4`

 - **FIX**(postgrest): stop seeding Prefer header with an empty string ([#1505](https://github.com/supabase/supabase-flutter/issues/1505)). ([0a37f0d7](https://github.com/supabase/supabase-flutter/commit/0a37f0d746abf690151825a1de9f2c9c50322de7))

#### `realtime_client` - `v2.9.1`

 - **FIX**(realtime): cancel pending reconnect on disconnect after a dropped socket ([#1477](https://github.com/supabase/supabase-flutter/issues/1477)). ([b704932a](https://github.com/supabase/supabase-flutter/commit/b704932ac13a56a01c73cac603aed43e8a8aad3a))

#### `supabase_flutter` - `v2.15.3`

 - **FIX**(supabase_flutter): backfill requireResidentKey when omitted by the server ([#1502](https://github.com/supabase/supabase-flutter/issues/1502)). ([cf382968](https://github.com/supabase/supabase-flutter/commit/cf3829686fdbceb559fe41ad558089b44fcc9af1))


## 2026-06-30

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`functions_client` - `v2.6.3`](#functions_client---v263)
 - [`storage_client` - `v2.5.9`](#storage_client---v259)
 - [`supabase_flutter` - `v2.15.2`](#supabase_flutter---v2152)
 - [`supabase` - `v2.13.2`](#supabase---v2132)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.13.2`

---

#### `functions_client` - `v2.6.3`

 - **FIX**(functions): drain error responses with a streaming content type ([#1480](https://github.com/supabase/supabase-flutter/issues/1480)). ([0eeb4130](https://github.com/supabase/supabase-flutter/commit/0eeb4130a260216415dc81de0e9e1386ca8219d2))

#### `storage_client` - `v2.5.9`

 - **FIX**(storage): percent-encode object paths in request URLs ([#1479](https://github.com/supabase/supabase-flutter/issues/1479)). ([ffe4c256](https://github.com/supabase/supabase-flutter/commit/ffe4c2562cd12aa11969ba4298a7f266caf771c0))

#### `supabase_flutter` - `v2.15.2`

 - **FIX**(supabase_flutter): full web and WASM support ([#1497](https://github.com/supabase/supabase-flutter/issues/1497)). ([2f860f2c](https://github.com/supabase/supabase-flutter/commit/2f860f2cd2c4d45b5b2b695641702b0d543ec4ea))


## 2026-06-29

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`functions_client` - `v2.6.2`](#functions_client---v262)
 - [`gotrue` - `v2.23.0`](#gotrue---v2230)
 - [`postgrest` - `v2.7.3`](#postgrest---v273)
 - [`realtime_client` - `v2.9.0`](#realtime_client---v290)
 - [`storage_client` - `v2.5.8`](#storage_client---v258)
 - [`supabase` - `v2.13.1`](#supabase---v2131)
 - [`supabase_flutter` - `v2.15.1`](#supabase_flutter---v2151)

---

#### `functions_client` - `v2.6.2`

 - **FIX**(functions_client): use case-insensitive check for Content-Type header in invoke() ([#1486](https://github.com/supabase/supabase-flutter/issues/1486)). ([b98536a3](https://github.com/supabase/supabase-flutter/commit/b98536a3183631cd207357c63ef75bd2d3c1ea83))

#### `gotrue` - `v2.23.0`

 - **REFACTOR**(gotrue): extract PKCE code challenge generation into a helper ([#1460](https://github.com/supabase/supabase-flutter/issues/1460)). ([3252ca71](https://github.com/supabase/supabase-flutter/commit/3252ca7151241aa80c291ea7968b6c1fd70c055f))
 - **FIX**(gotrue): copy request header/query maps before mutating them ([#1476](https://github.com/supabase/supabase-flutter/issues/1476)). ([fe8a84d0](https://github.com/supabase/supabase-flutter/commit/fe8a84d08822b8eeef7f3a712061b076aeef1377))
 - **FIX**(auth): recognize error query parameter in auth callback redirects ([#1472](https://github.com/supabase/supabase-flutter/issues/1472)). ([cb7e7e62](https://github.com/supabase/supabase-flutter/commit/cb7e7e62d04d887d888fd3e73ef83a584ae45d77))
 - **FIX**(gotrue): avoid duplicate auth error on recoverSession with invalid refresh token ([#1450](https://github.com/supabase/supabase-flutter/issues/1450)). ([a154852f](https://github.com/supabase/supabase-flutter/commit/a154852f6be369f03298656f4515fad68e0038f8))
 - **FIX**(gotrue): include code challenge in resend with PKCE flow ([#1469](https://github.com/supabase/supabase-flutter/issues/1469)). ([33402e80](https://github.com/supabase/supabase-flutter/commit/33402e80f24cb0d18ad6702bb27db33bbe6e0563))
 - **FIX**(gotrue): don't throw in verifyOTP when secure email/phone change returns no session ([#1448](https://github.com/supabase/supabase-flutter/issues/1448)). ([44300aca](https://github.com/supabase/supabase-flutter/commit/44300acaec47f93d75a04370768222af578456fd))
 - **FIX**: correctness fixes across gotrue, postgrest, storage, supabase and supabase_flutter ([#1445](https://github.com/supabase/supabase-flutter/issues/1445)). ([bf31389d](https://github.com/supabase/supabase-flutter/commit/bf31389d4adb64bad92205015224882ccd75d48a))
 - **FEAT**(gotrue): surface the sign-out reason on the signedOut event ([#1453](https://github.com/supabase/supabase-flutter/issues/1453)). ([a182b204](https://github.com/supabase/supabase-flutter/commit/a182b204f1dc86be5d9f7656649c84d398e16cbd))
 - **DOCS**(gotrue): clarify Session.expiresAt is in seconds ([#1447](https://github.com/supabase/supabase-flutter/issues/1447)). ([9dffae17](https://github.com/supabase/supabase-flutter/commit/9dffae1779e7853ec62aad2cddc23c825ffc36ca))

#### `postgrest` - `v2.7.3`

 - **FIX**(postgrest): escape quotes and backslashes in list filter values ([#1481](https://github.com/supabase/supabase-flutter/issues/1481)). ([66e4d139](https://github.com/supabase/supabase-flutter/commit/66e4d1399ea615abb1d58b468a4943e7c408ef2f))
 - **FIX**(postgrest): return structured error for non-JSON body on 2xx responses ([#1474](https://github.com/supabase/supabase-flutter/issues/1474)). ([2d7c9cf5](https://github.com/supabase/supabase-flutter/commit/2d7c9cf5537f997baf733f0ee32d38303a6f752a))
 - **FIX**: correctness fixes across gotrue, postgrest, storage, supabase and supabase_flutter ([#1445](https://github.com/supabase/supabase-flutter/issues/1445)). ([bf31389d](https://github.com/supabase/supabase-flutter/commit/bf31389d4adb64bad92205015224882ccd75d48a))
 - **FIX**(postgrest): build a valid Prefer header in select() when none is set ([#1433](https://github.com/supabase/supabase-flutter/issues/1433)). ([871d39d5](https://github.com/supabase/supabase-flutter/commit/871d39d5213f776b6360ef65f69cec76a9fbf9a0))

#### `realtime_client` - `v2.9.0`

 - **REFACTOR**(realtime_client): extract broadcast headers and body builders ([#1461](https://github.com/supabase/supabase-flutter/issues/1461)). ([7da70605](https://github.com/supabase/supabase-flutter/commit/7da706059de3af651e5e605acea081125d4b261c))
 - **FIX**(realtime): surface async postgres_changes system error as channelError ([#1470](https://github.com/supabase/supabase-flutter/issues/1470)). ([d1271701](https://github.com/supabase/supabase-flutter/commit/d1271701775c84ee1e197790fb3f735129844fc6))
 - **FIX**(realtime_client): detect dropped connections on iOS via WebSocket ping ([#1451](https://github.com/supabase/supabase-flutter/issues/1451)). ([db754cf0](https://github.com/supabase/supabase-flutter/commit/db754cf06b371f714a6a7f63912b4b8a4185868a))
 - **FIX**(realtime_client): cancel connection stream subscription on disconnect ([#1423](https://github.com/supabase/supabase-flutter/issues/1423)). ([fc9bba60](https://github.com/supabase/supabase-flutter/commit/fc9bba60e680d175fab24ed2f719fb3e525dc194))
 - **FEAT**(realtime): update httpSend to per-event broadcast URL with binary support ([#1467](https://github.com/supabase/supabase-flutter/issues/1467)). ([6f84df00](https://github.com/supabase/supabase-flutter/commit/6f84df0053d523523643cbd7042e7031d0d90925))

#### `storage_client` - `v2.5.8`

 - **REFACTOR**(storage_client): dedupe retry assertion and fetch options ([#1462](https://github.com/supabase/supabase-flutter/issues/1462)). ([ba4363ed](https://github.com/supabase/supabase-flutter/commit/ba4363ed7f55bb91ef7d4eac16118d139a83d4ae))
 - **REFACTOR**: dedupe bucket payload and OAuth launch logic ([#1463](https://github.com/supabase/supabase-flutter/issues/1463)). ([c5f9b247](https://github.com/supabase/supabase-flutter/commit/c5f9b2471c64d65b604802cbda36221cca0a6506))
 - **FIX**(storage): preserve sortBy defaults when list receives a partial sortBy ([#1490](https://github.com/supabase/supabase-flutter/issues/1490)). ([c68a9645](https://github.com/supabase/supabase-flutter/commit/c68a9645e22c9b7f3b148e7156a3c78394ceca96))
 - **FIX**: correctness fixes across gotrue, postgrest, storage, supabase and supabase_flutter ([#1445](https://github.com/supabase/supabase-flutter/issues/1445)). ([bf31389d](https://github.com/supabase/supabase-flutter/commit/bf31389d4adb64bad92205015224882ccd75d48a))

#### `supabase` - `v2.13.1`

 - **REFACTOR**: de-abbreviate cond* platform getters to conditional* ([#1438](https://github.com/supabase/supabase-flutter/issues/1438)). ([9e71a240](https://github.com/supabase/supabase-flutter/commit/9e71a240bc7ed30126b5d90a81697303cb515ef7))
 - **FIX**: correctness fixes across gotrue, postgrest, storage, supabase and supabase_flutter ([#1445](https://github.com/supabase/supabase-flutter/issues/1445)). ([bf31389d](https://github.com/supabase/supabase-flutter/commit/bf31389d4adb64bad92205015224882ccd75d48a))

#### `supabase_flutter` - `v2.15.1`

 - **REFACTOR**: dedupe bucket payload and OAuth launch logic ([#1463](https://github.com/supabase/supabase-flutter/issues/1463)). ([c5f9b247](https://github.com/supabase/supabase-flutter/commit/c5f9b2471c64d65b604802cbda36221cca0a6506))
 - **REFACTOR**: de-abbreviate cond* platform getters to conditional* ([#1438](https://github.com/supabase/supabase-flutter/issues/1438)). ([9e71a240](https://github.com/supabase/supabase-flutter/commit/9e71a240bc7ed30126b5d90a81697303cb515ef7))
 - **FIX**(supabase_flutter): accept PasskeyAuthenticatorInterface instead of depending on passkeys ([#1444](https://github.com/supabase/supabase-flutter/issues/1444)). ([f05d4c6c](https://github.com/supabase/supabase-flutter/commit/f05d4c6c544591905c2dbacf815526733ffabd5a))
 - **FIX**(auth): recognize error query parameter in auth callback redirects ([#1472](https://github.com/supabase/supabase-flutter/issues/1472)). ([cb7e7e62](https://github.com/supabase/supabase-flutter/commit/cb7e7e62d04d887d888fd3e73ef83a584ae45d77))
 - **FIX**(supabase_flutter): clear auth params from web URL after exchange ([#1456](https://github.com/supabase/supabase-flutter/issues/1456)). ([8b1e1b22](https://github.com/supabase/supabase-flutter/commit/8b1e1b22aae6da4366dd8c404de8f3351dcc57a1))
 - **FIX**: correctness fixes across gotrue, postgrest, storage, supabase and supabase_flutter ([#1445](https://github.com/supabase/supabase-flutter/issues/1445)). ([bf31389d](https://github.com/supabase/supabase-flutter/commit/bf31389d4adb64bad92205015224882ccd75d48a))
 - **DOCS**: add Supabase logo to supabase_flutter README so it renders on pub.dev ([#1458](https://github.com/supabase/supabase-flutter/issues/1458)). ([7354d1c8](https://github.com/supabase/supabase-flutter/commit/7354d1c8f06ec376b9a526f1f62f3a6fc21ac8bc))


## 2026-06-16

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`functions_client` - `v2.6.1`](#functions_client---v261)
 - [`gotrue` - `v2.22.0`](#gotrue---v2220)
 - [`postgrest` - `v2.7.2`](#postgrest---v272)
 - [`realtime_client` - `v2.8.0`](#realtime_client---v280)
 - [`storage_client` - `v2.5.7`](#storage_client---v257)
 - [`supabase` - `v2.13.0`](#supabase---v2130)
 - [`supabase_flutter` - `v2.15.0`](#supabase_flutter---v2150)
 - [`yet_another_json_isolate` - `v2.1.1`](#yet_another_json_isolate---v211)

---

#### `functions_client` - `v2.6.1`

 - **FIX**: raise min Dart SDK to 3.4.0 across all packages ([#1409](https://github.com/supabase/supabase-flutter/issues/1409)). ([311f883f](https://github.com/supabase/supabase-flutter/commit/311f883f73406b60a0e95ea05e3444a4bab80c5a))

#### `gotrue` - `v2.22.0`

 - **FIX**(gotrue): support asymmetric JWTs in getClaims ([#1410](https://github.com/supabase/supabase-flutter/issues/1410)). ([cc3137f9](https://github.com/supabase/supabase-flutter/commit/cc3137f98690e96a8b21f56b8db3c33def40e2b0))
 - **FIX**: raise min Dart SDK to 3.4.0 across all packages ([#1409](https://github.com/supabase/supabase-flutter/issues/1409)). ([311f883f](https://github.com/supabase/supabase-flutter/commit/311f883f73406b60a0e95ea05e3444a4bab80c5a))
 - **FIX**(auth): update session on email change links in PKCE flow ([#1395](https://github.com/supabase/supabase-flutter/issues/1395)). ([6b7871d9](https://github.com/supabase/supabase-flutter/commit/6b7871d920836a1751699fe0dfde90d460c4df16))
 - **FIX**(gotrue): prevent stale token refresh from overwriting concurrent session changes ([#1351](https://github.com/supabase/supabase-flutter/issues/1351)). ([368609ab](https://github.com/supabase/supabase-flutter/commit/368609abfd59ca04f9d3df80ebcaeedae89a4bef))
 - **FIX**(auth): avoid reusing a stale refresh token in recoverSession ([#1391](https://github.com/supabase/supabase-flutter/issues/1391)). ([de2adf99](https://github.com/supabase/supabase-flutter/commit/de2adf9980b6981c638f6527f4ddb6c9aff9376b))
 - **FEAT**(gotrue): add passkey (WebAuthn) support ([#1392](https://github.com/supabase/supabase-flutter/issues/1392)). ([3e890b57](https://github.com/supabase/supabase-flutter/commit/3e890b57bdc7c2fd837e8b3c7144fd8b0b1e99f2))

#### `postgrest` - `v2.7.2`

 - **FIX**: raise min Dart SDK to 3.4.0 across all packages ([#1409](https://github.com/supabase/supabase-flutter/issues/1409)). ([311f883f](https://github.com/supabase/supabase-flutter/commit/311f883f73406b60a0e95ea05e3444a4bab80c5a))

#### `realtime_client` - `v2.8.0`

 - **FIX**: raise min Dart SDK to 3.4.0 across all packages ([#1409](https://github.com/supabase/supabase-flutter/issues/1409)). ([311f883f](https://github.com/supabase/supabase-flutter/commit/311f883f73406b60a0e95ea05e3444a4bab80c5a))
 - **FEAT**(realtime): add support for protocol format 2.0.0 ([#1397](https://github.com/supabase/supabase-flutter/issues/1397)). ([c04d5d1a](https://github.com/supabase/supabase-flutter/commit/c04d5d1a5a0a6feedf8bfa082fc708a4472e85eb))

#### `storage_client` - `v2.5.7`

 - **FIX**: raise min Dart SDK to 3.4.0 across all packages ([#1409](https://github.com/supabase/supabase-flutter/issues/1409)). ([311f883f](https://github.com/supabase/supabase-flutter/commit/311f883f73406b60a0e95ea05e3444a4bab80c5a))

#### `supabase` - `v2.13.0`

 - **FIX**: raise min Dart SDK to 3.4.0 across all packages ([#1409](https://github.com/supabase/supabase-flutter/issues/1409)). ([311f883f](https://github.com/supabase/supabase-flutter/commit/311f883f73406b60a0e95ea05e3444a4bab80c5a))
 - **FEAT**(realtime): add support for protocol format 2.0.0 ([#1397](https://github.com/supabase/supabase-flutter/issues/1397)). ([c04d5d1a](https://github.com/supabase/supabase-flutter/commit/c04d5d1a5a0a6feedf8bfa082fc708a4472e85eb))

#### `supabase_flutter` - `v2.15.0`

 - **FIX**: raise min Dart SDK to 3.4.0 across all packages ([#1409](https://github.com/supabase/supabase-flutter/issues/1409)). ([311f883f](https://github.com/supabase/supabase-flutter/commit/311f883f73406b60a0e95ea05e3444a4bab80c5a))
 - **FIX**(auth): update session on email change links in PKCE flow ([#1395](https://github.com/supabase/supabase-flutter/issues/1395)). ([6b7871d9](https://github.com/supabase/supabase-flutter/commit/6b7871d920836a1751699fe0dfde90d460c4df16))
 - **FEAT**(supabase_flutter): add passkey ceremony helpers ([#1408](https://github.com/supabase/supabase-flutter/issues/1408)). ([8c8ec84e](https://github.com/supabase/supabase-flutter/commit/8c8ec84ef61915566a1af6e3227a6e9f9a98a831))

#### `yet_another_json_isolate` - `v2.1.1`

 - **FIX**: raise min Dart SDK to 3.4.0 across all packages ([#1409](https://github.com/supabase/supabase-flutter/issues/1409)). ([311f883f](https://github.com/supabase/supabase-flutter/commit/311f883f73406b60a0e95ea05e3444a4bab80c5a))


## 2026-06-09

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`postgrest` - `v2.7.1`](#postgrest---v271)
 - [`realtime_client` - `v2.7.4`](#realtime_client---v274)
 - [`storage_client` - `v2.5.6`](#storage_client---v256)
 - [`supabase_flutter` - `v2.14.2`](#supabase_flutter---v2142)
 - [`supabase` - `v2.12.2`](#supabase---v2122)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.12.2`

---

#### `postgrest` - `v2.7.1`

 - **FIX**(postgrest): include caller frames in PostgrestException stack traces ([#1387](https://github.com/supabase/supabase-flutter/issues/1387)). ([716121a5](https://github.com/supabase/supabase-flutter/commit/716121a5c749bdf9fb9e07b6103a3f058fc4f79d))

#### `realtime_client` - `v2.7.4`

 - **FIX**(realtime_client): suppress InvalidJWTToken from setAuth in joinPush 'ok' handler ([#1365](https://github.com/supabase/supabase-flutter/issues/1365)). ([2fb3f1cc](https://github.com/supabase/supabase-flutter/commit/2fb3f1cc2ec531826a748524cd86d3096719d3e7))

#### `storage_client` - `v2.5.6`

 - **FIX**(storage): handle null signedURL in createSignedUrls response ([#1385](https://github.com/supabase/supabase-flutter/issues/1385)). ([dd566b3b](https://github.com/supabase/supabase-flutter/commit/dd566b3bc82dac24c50084289867e80e9117cdf3))

#### `supabase_flutter` - `v2.14.2`

 - **DOCS**(supabase_flutter): fix Facebook native login for iOS and Android ([#1386](https://github.com/supabase/supabase-flutter/issues/1386)). ([8cbea828](https://github.com/supabase/supabase-flutter/commit/8cbea8283e38c2a765da715ffa79e045471b1257))
 - **DOCS**: update facebook native login docs ([#1322](https://github.com/supabase/supabase-flutter/issues/1322)). ([213f6277](https://github.com/supabase/supabase-flutter/commit/213f6277869c47ac5667779f3499cc11ba0aea69))


## 2026-06-05

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`storage_client` - `v2.5.5`](#storage_client---v255)
 - [`supabase` - `v2.12.1`](#supabase---v2121)
 - [`supabase_flutter` - `v2.14.1`](#supabase_flutter---v2141)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.12.1`
 - `supabase_flutter` - `v2.14.1`

---

#### `storage_client` - `v2.5.5`

 - **FIX**(storage): use toString() for statusCode to handle non-string types ([#1323](https://github.com/supabase/supabase-flutter/issues/1323)). ([b8583642](https://github.com/supabase/supabase-flutter/commit/b858364271144899f38e033c74437d0f1c52c6b4))


## 2026-06-02

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`storage_client` - `v2.5.4`](#storage_client---v254)
 - [`supabase` - `v2.12.0`](#supabase---v2120)
 - [`supabase_flutter` - `v2.14.0`](#supabase_flutter---v2140)

---

#### `storage_client` - `v2.5.4`

 - **FIX**: mark lastAccessedAt field as deprecated ([#1279](https://github.com/supabase/supabase-flutter/issues/1279)). ([cdf24dbc](https://github.com/supabase/supabase-flutter/commit/cdf24dbc075e263b69d508594b7e7150f18cd6d9))

#### `supabase` - `v2.12.0`

 - **FIX**: make `defaultHeaders` unmodifiable to prevent accidental mutation ([#1370](https://github.com/supabase/supabase-flutter/issues/1370)). ([957d7507](https://github.com/supabase/supabase-flutter/commit/957d7507a93f23ffab5f449a4da85804cb0c0010))
 - **FEAT**: update X-Client-Info to use structured semicolon-delimited metadata ([#1362](https://github.com/supabase/supabase-flutter/issues/1362)). ([71653422](https://github.com/supabase/supabase-flutter/commit/71653422f1ce79ef83ae007eb52b411e09cdf86e))

#### `supabase_flutter` - `v2.14.0`

 - **FIX**: make `defaultHeaders` unmodifiable to prevent accidental mutation ([#1370](https://github.com/supabase/supabase-flutter/issues/1370)). ([957d7507](https://github.com/supabase/supabase-flutter/commit/957d7507a93f23ffab5f449a4da85804cb0c0010))
 - **FEAT**: update X-Client-Info to use structured semicolon-delimited metadata ([#1362](https://github.com/supabase/supabase-flutter/issues/1362)). ([71653422](https://github.com/supabase/supabase-flutter/commit/71653422f1ce79ef83ae007eb52b411e09cdf86e))


## 2026-05-04

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`functions_client` - `v2.6.0`](#functions_client---v260)
 - [`gotrue` - `v2.21.0`](#gotrue---v2210)
 - [`storage_client` - `v2.5.3`](#storage_client---v253)
 - [`supabase` - `v2.11.0`](#supabase---v2110)
 - [`supabase_flutter` - `v2.13.0`](#supabase_flutter---v2130)

---

#### `functions_client` - `v2.6.0`

 - **FIX**(functions_client): use uppercase HTTP method in requests ([#1353](https://github.com/supabase/supabase-flutter/issues/1353)). ([61cc7c03](https://github.com/supabase/supabase-flutter/commit/61cc7c03108a660beafd8cb2ca66a3789f88bb3f))
 - **FEAT**: rename anon key → publishable key, service role key → secret key ([#1360](https://github.com/supabase/supabase-flutter/issues/1360)). ([d4e23707](https://github.com/supabase/supabase-flutter/commit/d4e237077899c49f1c5e1faeeebf17f9a82d3d76))

#### `gotrue` - `v2.21.0`

 - **FEAT**: rename anon key → publishable key, service role key → secret key ([#1360](https://github.com/supabase/supabase-flutter/issues/1360)). ([d4e23707](https://github.com/supabase/supabase-flutter/commit/d4e237077899c49f1c5e1faeeebf17f9a82d3d76))
 - **DOCS**(gotrue): require onError handler in onAuthStateChange ([#1355](https://github.com/supabase/supabase-flutter/issues/1355)). ([74bb1725](https://github.com/supabase/supabase-flutter/commit/74bb1725d3ba61c6d07a7f5fe81f9ebcf0088188))

#### `storage_client` - `v2.5.3`

 - **FIX**(storage): avoid duplicate Content-Type headers and header mutation ([#1359](https://github.com/supabase/supabase-flutter/issues/1359)). ([99d91367](https://github.com/supabase/supabase-flutter/commit/99d913673525cabdcf8c2466e58dcd406ab680e7))

#### `supabase` - `v2.11.0`

 - **FEAT**: rename anon key → publishable key, service role key → secret key ([#1360](https://github.com/supabase/supabase-flutter/issues/1360)). ([d4e23707](https://github.com/supabase/supabase-flutter/commit/d4e237077899c49f1c5e1faeeebf17f9a82d3d76))
 - **FEAT**: optionally configure stream method to use a private channel ([#1357](https://github.com/supabase/supabase-flutter/issues/1357)). ([9d0de9e8](https://github.com/supabase/supabase-flutter/commit/9d0de9e8b691b9e28f79341dbc50c989ab47c150))

#### `supabase_flutter` - `v2.13.0`

 - **FEAT**: rename anon key → publishable key, service role key → secret key ([#1360](https://github.com/supabase/supabase-flutter/issues/1360)). ([d4e23707](https://github.com/supabase/supabase-flutter/commit/d4e237077899c49f1c5e1faeeebf17f9a82d3d76))
 - **DOCS**(gotrue): require onError handler in onAuthStateChange ([#1355](https://github.com/supabase/supabase-flutter/issues/1355)). ([74bb1725](https://github.com/supabase/supabase-flutter/commit/74bb1725d3ba61c6d07a7f5fe81f9ebcf0088188))


## 2026-04-15

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.20.0`](#gotrue---v2200)
 - [`postgrest` - `v2.7.0`](#postgrest---v270)
 - [`realtime_client` - `v2.7.3`](#realtime_client---v273)
 - [`storage_client` - `v2.5.2`](#storage_client---v252)
 - [`supabase` - `v2.10.6`](#supabase---v2106)
 - [`supabase_flutter` - `v2.12.4`](#supabase_flutter---v2124)

---

#### `gotrue` - `v2.20.0`

 - **FIX**(types): improve JSON decoding resilience ([#1301](https://github.com/supabase/supabase-flutter/issues/1301)). ([1523f5d6](https://github.com/supabase/supabase-flutter/commit/1523f5d6dedb2f59af33f9783db84d27369ef10a))
 - **FEAT**(postgrest): add automatic retry for transient failures ([#1338](https://github.com/supabase/supabase-flutter/issues/1338)). ([fb1da8b2](https://github.com/supabase/supabase-flutter/commit/fb1da8b2e82208166fbc597532efe96824d8c14f))
 - **FEAT**(auth): add optional accessToken parameter to setSession() ([#1327](https://github.com/supabase/supabase-flutter/issues/1327)). ([a95d1c01](https://github.com/supabase/supabase-flutter/commit/a95d1c01b036bcc2dc5edc717ea2981cf3296f13))
 - **FEAT**(gotrue): convert OAuthProvider from enum to class for custom provider support ([#1339](https://github.com/supabase/supabase-flutter/issues/1339)). ([8966c6e9](https://github.com/supabase/supabase-flutter/commit/8966c6e91d8f38b234ac4b9f1acc1f1710e55a34))
 - **DOCS**(gotrue): document the _refreshTokenCompleter concurrent-request deduplication pattern ([#1342](https://github.com/supabase/supabase-flutter/issues/1342)). ([fad2bb75](https://github.com/supabase/supabase-flutter/commit/fad2bb75aeecb0b9e81620b4539d668200029800))

#### `postgrest` - `v2.7.0`

 - **FIX**(types): improve JSON decoding resilience ([#1301](https://github.com/supabase/supabase-flutter/issues/1301)). ([1523f5d6](https://github.com/supabase/supabase-flutter/commit/1523f5d6dedb2f59af33f9783db84d27369ef10a))
 - **FIX**(postgrest): replace SCREAMING_SNAKE_CASE HTTP method constants with enum ([#1347](https://github.com/supabase/supabase-flutter/issues/1347)). ([13e8b39e](https://github.com/supabase/supabase-flutter/commit/13e8b39e791c85d532b078bccaaf9027b774e9c0))
 - **FEAT**(postgrest): add automatic retry for transient failures ([#1338](https://github.com/supabase/supabase-flutter/issues/1338)). ([fb1da8b2](https://github.com/supabase/supabase-flutter/commit/fb1da8b2e82208166fbc597532efe96824d8c14f))

#### `realtime_client` - `v2.7.3`

 - **FIX**(types): improve JSON decoding resilience ([#1301](https://github.com/supabase/supabase-flutter/issues/1301)). ([1523f5d6](https://github.com/supabase/supabase-flutter/commit/1523f5d6dedb2f59af33f9783db84d27369ef10a))
 - **FIX**(realtime): prevent null check crash in connect() during rapid lifecycle transitions ([#1321](https://github.com/supabase/supabase-flutter/issues/1321)). ([61f7cd1c](https://github.com/supabase/supabase-flutter/commit/61f7cd1c4e3aa56a06e089459efdded4ea7bb28d))
 - **DOCS**(realtime,supabase_flutter): add class-level dartdoc to RealtimeClient and SupabaseAuth ([#1344](https://github.com/supabase/supabase-flutter/issues/1344)). ([b662dfd5](https://github.com/supabase/supabase-flutter/commit/b662dfd538ecef275cb684545dc51df351c2a269))

#### `storage_client` - `v2.5.2`

 - **FIX**(types): improve JSON decoding resilience ([#1301](https://github.com/supabase/supabase-flutter/issues/1301)). ([1523f5d6](https://github.com/supabase/supabase-flutter/commit/1523f5d6dedb2f59af33f9783db84d27369ef10a))

#### `supabase` - `v2.10.6`

 - **FIX**(realtime): prevent null check crash in connect() during rapid lifecycle transitions ([#1321](https://github.com/supabase/supabase-flutter/issues/1321)). ([61f7cd1c](https://github.com/supabase/supabase-flutter/commit/61f7cd1c4e3aa56a06e089459efdded4ea7bb28d))

#### `supabase_flutter` - `v2.12.4`

 - **FIX**(supabase_flutter): log instead of swallow auth state stream errors ([#1346](https://github.com/supabase/supabase-flutter/issues/1346)). ([77ca5dbe](https://github.com/supabase/supabase-flutter/commit/77ca5dbe96681c72b21be550ee48befcf24f8616))
 - **FIX**(postgrest): replace SCREAMING_SNAKE_CASE HTTP method constants with enum ([#1347](https://github.com/supabase/supabase-flutter/issues/1347)). ([13e8b39e](https://github.com/supabase/supabase-flutter/commit/13e8b39e791c85d532b078bccaaf9027b774e9c0))
 - **FIX**(supabase_flutter): simplify lifecycle reconnection with serial Future chain ([#1340](https://github.com/supabase/supabase-flutter/issues/1340)). ([7121ac2b](https://github.com/supabase/supabase-flutter/commit/7121ac2bcfb0eba5697b22a08eac6c016c933b66))
 - **FIX**(realtime): prevent null check crash in connect() during rapid lifecycle transitions ([#1321](https://github.com/supabase/supabase-flutter/issues/1321)). ([61f7cd1c](https://github.com/supabase/supabase-flutter/commit/61f7cd1c4e3aa56a06e089459efdded4ea7bb28d))
 - **DOCS**(realtime,supabase_flutter): add class-level dartdoc to RealtimeClient and SupabaseAuth ([#1344](https://github.com/supabase/supabase-flutter/issues/1344)). ([b662dfd5](https://github.com/supabase/supabase-flutter/commit/b662dfd538ecef275cb684545dc51df351c2a269))


## 2026-03-26

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`realtime_client` - `v2.7.2`](#realtime_client---v272)
 - [`supabase` - `v2.10.5`](#supabase---v2105)
 - [`supabase_flutter` - `v2.12.3`](#supabase_flutter---v2123)

---

#### `realtime_client` - `v2.7.2`

 - **FIX**(realtime): prevent null check crash in connect() during rapid lifecycle transitions ([#1321](https://github.com/supabase/supabase-flutter/issues/1321)). ([61f7cd1c](https://github.com/supabase/supabase-flutter/commit/61f7cd1c4e3aa56a06e089459efdded4ea7bb28d))

#### `supabase` - `v2.10.5`

 - **FIX**(realtime): prevent null check crash in connect() during rapid lifecycle transitions ([#1321](https://github.com/supabase/supabase-flutter/issues/1321)). ([61f7cd1c](https://github.com/supabase/supabase-flutter/commit/61f7cd1c4e3aa56a06e089459efdded4ea7bb28d))

#### `supabase_flutter` - `v2.12.3`

 - **FIX**(realtime): prevent null check crash in connect() during rapid lifecycle transitions ([#1321](https://github.com/supabase/supabase-flutter/issues/1321)). ([61f7cd1c](https://github.com/supabase/supabase-flutter/commit/61f7cd1c4e3aa56a06e089459efdded4ea7bb28d))


## 2026-03-25

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`storage_client` - `v2.5.1`](#storage_client---v251)
 - [`supabase` - `v2.10.4`](#supabase---v2104)
 - [`supabase_flutter` - `v2.12.2`](#supabase_flutter---v2122)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_flutter` - `v2.12.2`

---

#### `storage_client` - `v2.5.1`

 - **FIX**(storage): make dedicated storage host opt-in via useNewHostname flag ([#1329](https://github.com/supabase/supabase-flutter/issues/1329)). ([a6640823](https://github.com/supabase/supabase-flutter/commit/a66408231ac3451c7b761425d3609908fa9394bd))

#### `supabase` - `v2.10.4`

 - **FIX**(storage): make dedicated storage host opt-in via useNewHostname flag ([#1329](https://github.com/supabase/supabase-flutter/issues/1329)). ([a6640823](https://github.com/supabase/supabase-flutter/commit/a66408231ac3451c7b761425d3609908fa9394bd))


## 2026-03-24

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.19.0`](#gotrue---v2190)
 - [`realtime_client` - `v2.7.1`](#realtime_client---v271)
 - [`storage_client` - `v2.5.0`](#storage_client---v250)
 - [`supabase` - `v2.10.3`](#supabase---v2103)
 - [`supabase_flutter` - `v2.12.1`](#supabase_flutter---v2121)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.10.3`
 - `supabase_flutter` - `v2.12.1`

---

#### `gotrue` - `v2.19.0`

 - **FIX**(auth): fix getClaims() crash with asymmetric JWTs on first call ([#1300](https://github.com/supabase/supabase-flutter/issues/1300)). ([207ed5f7](https://github.com/supabase/supabase-flutter/commit/207ed5f7b6307fa64121debba2012f9c8e6cd85a))
 - **FIX**(auth): fix verifyOTP parameter validation for OtpType.recovery with tokenHash ([#1295](https://github.com/supabase/supabase-flutter/issues/1295)). ([0719e55b](https://github.com/supabase/supabase-flutter/commit/0719e55b6a98fc63ef6b94fa60e86c0ac1b8d9e3))
 - **FEAT**(auth): add X (OAuth 2.0) provider ([#1290](https://github.com/supabase/supabase-flutter/issues/1290)). ([c2305388](https://github.com/supabase/supabase-flutter/commit/c23053888d0a3fefc17b5ca31b162a94b7827748))

#### `realtime_client` - `v2.7.1`

 - **FIX**(realtime): add explicit type cast to fix web hot restart TypeError ([#1308](https://github.com/supabase/supabase-flutter/issues/1308)). ([bfa480a1](https://github.com/supabase/supabase-flutter/commit/bfa480a1417ffa288ae3ae39bc62cd7e5a90da05))
 - **FIX**: delete toJson parser print ([#1293](https://github.com/supabase/supabase-flutter/issues/1293)). ([0d68e505](https://github.com/supabase/supabase-flutter/commit/0d68e505236894bf2e3528378a0a39ba49efd329))
 - **FIX**(realtime_client): make ref field optional in Message class ([#1284](https://github.com/supabase/supabase-flutter/issues/1284)). ([0b194e4c](https://github.com/supabase/supabase-flutter/commit/0b194e4cf9886e6c52e0bdc6ef2f378edcd35f68))

#### `storage_client` - `v2.5.0`

 - **FEAT**(storage): add setHeader method for custom HTTP headers ([#1313](https://github.com/supabase/supabase-flutter/issues/1313)). ([99231538](https://github.com/supabase/supabase-flutter/commit/9923153836438c35e47482658f3156e997c8be1f))
 - **FEAT**(storage): add queryParams support to download method ([#1291](https://github.com/supabase/supabase-flutter/issues/1291)). ([6f56c193](https://github.com/supabase/supabase-flutter/commit/6f56c193c51d165ec23b4a31de7f2fce632529e8))
 - **FEAT**(storage_client): use dedicated storage host for storage lib (allows >50GB uploads) ([#1285](https://github.com/supabase/supabase-flutter/issues/1285)). ([8e0993c6](https://github.com/supabase/supabase-flutter/commit/8e0993c64cbb7f7aaaa6b989c85a26ac7249f884))


## 2025-12-10

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.18.0`](#gotrue---v2180)
 - [`postgrest` - `v2.6.0`](#postgrest---v260)
 - [`realtime_client` - `v2.7.0`](#realtime_client---v270)
 - [`supabase_flutter` - `v2.12.0`](#supabase_flutter---v2120)
 - [`supabase` - `v2.10.2`](#supabase---v2102)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.10.2`

---

#### `gotrue` - `v2.18.0`

 - **FIX**(gotrue): allow refreshSession with refreshToken when no current session exists ([#1263](https://github.com/supabase/supabase-flutter/issues/1263)). ([1d142c12](https://github.com/supabase/supabase-flutter/commit/1d142c129c2574f3b1cd39d2d3c118031acaa631))
 - **FEAT**(oauth): add updateClient method to admin OAuth API ([#1262](https://github.com/supabase/supabase-flutter/issues/1262)). ([36d73343](https://github.com/supabase/supabase-flutter/commit/36d73343e8adf68a0b141dc62ad369488ed4f9e6))
 - **DOCS**: update signInWithIdToken provider documentation ([#1264](https://github.com/supabase/supabase-flutter/issues/1264)). ([b10d0c88](https://github.com/supabase/supabase-flutter/commit/b10d0c88171d9d257694743d1ad24b7b6a1c190f))

#### `postgrest` - `v2.6.0`

 - **FEAT**(postgrest): add missing PostgREST v12 operators ([#1273](https://github.com/supabase/supabase-flutter/issues/1273)). ([f6270260](https://github.com/supabase/supabase-flutter/commit/f627026038344d6f2fdaa8ff8f7e0c968a8dad1b))

#### `realtime_client` - `v2.7.0`

 - **FEAT**(realtime): add explicit REST API call method for broadcast messages ([#1253](https://github.com/supabase/supabase-flutter/issues/1253)). ([8237ca57](https://github.com/supabase/supabase-flutter/commit/8237ca578efbd69f154bb29176aecc7bd841bb91))

#### `supabase_flutter` - `v2.12.0`

 - **FEAT**(postgrest): add missing PostgREST v12 operators ([#1273](https://github.com/supabase/supabase-flutter/issues/1273)). ([f6270260](https://github.com/supabase/supabase-flutter/commit/f627026038344d6f2fdaa8ff8f7e0c968a8dad1b))
 - **DOCS**: update signInWithIdToken provider documentation ([#1264](https://github.com/supabase/supabase-flutter/issues/1264)). ([b10d0c88](https://github.com/supabase/supabase-flutter/commit/b10d0c88171d9d257694743d1ad24b7b6a1c190f))


## 2025-10-16

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.17.0`](#gotrue---v2170)
 - [`supabase_flutter` - `v2.11.0`](#supabase_flutter---v2110)
 - [`supabase` - `v2.10.1`](#supabase---v2101)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.10.1`

---

#### `gotrue` - `v2.17.0`

 - **FEAT**(gotrue): introduce getClaims method to verify and extract JWT claims ([#1246](https://github.com/supabase/supabase-flutter/issues/1246)). ([615d687f](https://github.com/supabase/supabase-flutter/commit/615d687f012040c89df1f7349ba59fe4026969ff))

#### `supabase_flutter` - `v2.11.0`

 - **FEAT**(gotrue): introduce getClaims method to verify and extract JWT claims ([#1246](https://github.com/supabase/supabase-flutter/issues/1246)). ([615d687f](https://github.com/supabase/supabase-flutter/commit/615d687f012040c89df1f7349ba59fe4026969ff))


## 2025-10-08

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`functions_client` - `v2.5.0`](#functions_client---v250)
 - [`gotrue` - `v2.16.0`](#gotrue---v2160)
 - [`realtime_client` - `v2.6.0`](#realtime_client---v260)
 - [`supabase` - `v2.10.0`](#supabase---v2100)
 - [`supabase_flutter` - `v2.10.3`](#supabase_flutter---v2103)

---

#### `functions_client` - `v2.5.0`

 - **FEAT**: add region as forceFunctionRegion query parameter ([#1243](https://github.com/supabase/supabase-flutter/issues/1243)). ([06c35baf](https://github.com/supabase/supabase-flutter/commit/06c35baf9974e87c06c65f7666165ef3c119d087))

#### `gotrue` - `v2.16.0`

 - **FEAT**(gotrue): add OAuth 2.1 client admin endpoints ([#1244](https://github.com/supabase/supabase-flutter/issues/1244)). ([ebc4c208](https://github.com/supabase/supabase-flutter/commit/ebc4c208578f81a7c78aba31c8d3f3376b8b5f9f))

#### `realtime_client` - `v2.6.0`

 - **FEAT**: add support for broadcast replay configuration ([#1242](https://github.com/supabase/supabase-flutter/issues/1242)). ([334cd2be](https://github.com/supabase/supabase-flutter/commit/334cd2be056ace8216e10e0882bb57771de803fb))

#### `supabase` - `v2.10.0`

 - **FEAT**: add region as forceFunctionRegion query parameter ([#1243](https://github.com/supabase/supabase-flutter/issues/1243)). ([06c35baf](https://github.com/supabase/supabase-flutter/commit/06c35baf9974e87c06c65f7666165ef3c119d087))

#### `supabase_flutter` - `v2.10.3`

 - **DOCS**: update google_sign_in example ([#1240](https://github.com/supabase/supabase-flutter/issues/1240)). ([cad17842](https://github.com/supabase/supabase-flutter/commit/cad1784261bdfa43c2bf6169b6d1e75df8dcfa61))


## 2025-09-29

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`postgrest` - `v2.5.0`](#postgrest---v250)
 - [`realtime_client` - `v2.5.3`](#realtime_client---v253)
 - [`supabase` - `v2.9.2`](#supabase---v292)
 - [`supabase_flutter` - `v2.10.2`](#supabase_flutter---v2102)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.9.2`
 - `supabase_flutter` - `v2.10.2`

---

#### `postgrest` - `v2.5.0`

 - **FIX**(postgrest): URL replacement logic in query builder ([#1228](https://github.com/supabase/supabase-flutter/issues/1228)). ([908976c5](https://github.com/supabase/supabase-flutter/commit/908976c5d16ef1e8bea336f4981d2a2b3af06de1))
 - **FEAT**(postgrest): Implement maxAffected method ([#1226](https://github.com/supabase/supabase-flutter/issues/1226)). ([ae2d12d9](https://github.com/supabase/supabase-flutter/commit/ae2d12d91f234261760578a55c4ef9dc939fc551))

#### `realtime_client` - `v2.5.3`

 - **FIX**(realtime): add presence flag ([#1233](https://github.com/supabase/supabase-flutter/issues/1233)). ([ae121eae](https://github.com/supabase/supabase-flutter/commit/ae121eae661691b8887eecc52eaa8b2ee5832564))


## 2025-09-15

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.15.0`](#gotrue---v2150)
 - [`supabase` - `v2.9.1`](#supabase---v291)
 - [`supabase_flutter` - `v2.10.1`](#supabase_flutter---v2101)

---

#### `gotrue` - `v2.15.0`

 - **FEAT**(gotrue): Implement `linkIdentityWithIdToken` method ([#1206](https://github.com/supabase/supabase-flutter/issues/1206)). ([53a2427a](https://github.com/supabase/supabase-flutter/commit/53a2427ac5204e440935a45d645a485db84fc437))

#### `supabase` - `v2.9.1`

 - **FIX**: Prevent web incompatibility due to import of dart:io ([#1220](https://github.com/supabase/supabase-flutter/issues/1220)). ([3c8d4db6](https://github.com/supabase/supabase-flutter/commit/3c8d4db62aec26835e5d8ff387c4b32c91ce8676))

#### `supabase_flutter` - `v2.10.1`

 - **FIX**: Prevent web incompatibility due to import of dart:io ([#1220](https://github.com/supabase/supabase-flutter/issues/1220)). ([3c8d4db6](https://github.com/supabase/supabase-flutter/commit/3c8d4db62aec26835e5d8ff387c4b32c91ce8676))


## 2025-08-26

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`functions_client` - `v2.4.4`](#functions_client---v244)
 - [`gotrue` - `v2.14.0`](#gotrue---v2140)
 - [`realtime_client` - `v2.5.2`](#realtime_client---v252)
 - [`storage_client` - `v2.4.1`](#storage_client---v241)
 - [`supabase` - `v2.9.0`](#supabase---v290)
 - [`supabase_flutter` - `v2.10.0`](#supabase_flutter---v2100)

---

#### `functions_client` - `v2.4.4`

 - **FIX**(functions_client): Handle binary data request properly and improve test coverage ([#1184](https://github.com/supabase/supabase-flutter/issues/1184)). ([e6c9420e](https://github.com/supabase/supabase-flutter/commit/e6c9420e5c3c310c2aac7f9626727e68e1b7ddf3))

#### `gotrue` - `v2.14.0`

 - **REFACTOR**(gotrue): Remove unused _currentUser field and update currentUser documentation.  ([#1168](https://github.com/supabase/supabase-flutter/issues/1168)). ([88ed5d88](https://github.com/supabase/supabase-flutter/commit/88ed5d88508842465a7085c95c93e5059297e9c1))
 - **FIX**(auth): Validate uuid params in admin methods ([#1171](https://github.com/supabase/supabase-flutter/issues/1171)). ([369dcc24](https://github.com/supabase/supabase-flutter/commit/369dcc24313bfe8fa95ad6eac50041916f88cad3))
 - **FEAT**(gotrue): Remove client-side provider validation for signInWithIdToken ([#1209](https://github.com/supabase/supabase-flutter/issues/1209)). ([e8d40d64](https://github.com/supabase/supabase-flutter/commit/e8d40d649a13fd79034980de808e20801333bc92))
 - **FEAT**(gotrue): Add phone mfa enrollment ([#1188](https://github.com/supabase/supabase-flutter/issues/1188)). ([944afcde](https://github.com/supabase/supabase-flutter/commit/944afcde66e2b52621f5a01c849b62ea37081c66))
 - **DOCS**: Update auth error codes link ([#1215](https://github.com/supabase/supabase-flutter/issues/1215)). ([86330d19](https://github.com/supabase/supabase-flutter/commit/86330d19f82e63f6be944187963446a418b3b703))

#### `realtime_client` - `v2.5.2`

 - **FIX**(supabase_flutter): Safely check if conn is not null to avoid null check operator ([#1178](https://github.com/supabase/supabase-flutter/issues/1178)). ([6a5be512](https://github.com/supabase/supabase-flutter/commit/6a5be5124026d27d48675749d2c5759d8c61a9b3))
 - **FIX**(realtime): Send version when joining channel and remove jwt check ([#1166](https://github.com/supabase/supabase-flutter/issues/1166)). ([9ccd890d](https://github.com/supabase/supabase-flutter/commit/9ccd890d950a1c009fd77320033fc7a87783dbcd))

#### `storage_client` - `v2.4.1`

 - **REFACTOR**: Remove unnecessary parentheses in Bucket.fromJson ([#1201](https://github.com/supabase/supabase-flutter/issues/1201)). ([d729fa46](https://github.com/supabase/supabase-flutter/commit/d729fa46c7a914e2705048b1e490adcc0270143c))
 - **FIX**(storage): Resolve MultipartRequest finalization error in retry mechanism ([#1208](https://github.com/supabase/supabase-flutter/issues/1208)). ([2b818e08](https://github.com/supabase/supabase-flutter/commit/2b818e08e0f946bef21f0e8e9462f8122d3aa997))

#### `supabase` - `v2.9.0`

 - **FIX**: Uri encode platform information ([#1196](https://github.com/supabase/supabase-flutter/issues/1196)). ([7fe6b301](https://github.com/supabase/supabase-flutter/commit/7fe6b301414c1f4258f45bf1bd6d9f65bbe465e2))
 - **FEAT**: Add standard client headers ([#1130](https://github.com/supabase/supabase-flutter/issues/1130)). ([f33c9fe2](https://github.com/supabase/supabase-flutter/commit/f33c9fe2f67fc83d19904a53e0b71e7cec5cee53))

#### `supabase_flutter` - `v2.10.0`

 - **FIX**(supabase_flutter): Safely check if conn is not null to avoid null check operator ([#1178](https://github.com/supabase/supabase-flutter/issues/1178)). ([6a5be512](https://github.com/supabase/supabase-flutter/commit/6a5be5124026d27d48675749d2c5759d8c61a9b3))
 - **FEAT**(supabase_flutter): Make `Supabase.initialize()` idempotent ([#1194](https://github.com/supabase/supabase-flutter/issues/1194)). ([cc058e70](https://github.com/supabase/supabase-flutter/commit/cc058e709850e178641060942be7de3ca643049c))


## 2025-06-10

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`functions_client` - `v2.4.3`](#functions_client---v243)
 - [`gotrue` - `v2.13.0`](#gotrue---v2130)
 - [`realtime_client` - `v2.5.1`](#realtime_client---v251)
 - [`supabase` - `v2.8.0`](#supabase---v280)
 - [`supabase_flutter` - `v2.9.1`](#supabase_flutter---v291)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_flutter` - `v2.9.1`

---

#### `functions_client` - `v2.4.3`

 - **FIX**(functions_client): Handle binary data request properly and improve test coverage ([#1184](https://github.com/supabase/supabase-flutter/issues/1184)). ([e6c9420e](https://github.com/supabase/supabase-flutter/commit/e6c9420e5c3c310c2aac7f9626727e68e1b7ddf3))

#### `gotrue` - `v2.13.0`

 - **REFACTOR**(gotrue): Remove unused _currentUser field and update currentUser documentation.  ([#1168](https://github.com/supabase/supabase-flutter/issues/1168)). ([88ed5d88](https://github.com/supabase/supabase-flutter/commit/88ed5d88508842465a7085c95c93e5059297e9c1))
 - **FIX**(auth): Validate uuid params in admin methods ([#1171](https://github.com/supabase/supabase-flutter/issues/1171)). ([369dcc24](https://github.com/supabase/supabase-flutter/commit/369dcc24313bfe8fa95ad6eac50041916f88cad3))
 - **FEAT**(gotrue): Add phone mfa enrollment ([#1188](https://github.com/supabase/supabase-flutter/issues/1188)). ([944afcde](https://github.com/supabase/supabase-flutter/commit/944afcde66e2b52621f5a01c849b62ea37081c66))

#### `realtime_client` - `v2.5.1`

 - **FIX**(realtime): Send version when joining channel and remove jwt check ([#1166](https://github.com/supabase/supabase-flutter/issues/1166)). ([9ccd890d](https://github.com/supabase/supabase-flutter/commit/9ccd890d950a1c009fd77320033fc7a87783dbcd))

#### `supabase` - `v2.8.0`

 - **FEAT**: Add standard client headers ([#1130](https://github.com/supabase/supabase-flutter/issues/1130)). ([f33c9fe2](https://github.com/supabase/supabase-flutter/commit/f33c9fe2f67fc83d19904a53e0b71e7cec5cee53))


## 2025-04-28

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`functions_client` - `v2.4.2`](#functions_client---v242)
 - [`gotrue` - `v2.12.0`](#gotrue---v2120)
 - [`realtime_client` - `v2.5.0`](#realtime_client---v250)
 - [`storage_client` - `v2.4.0`](#storage_client---v240)
 - [`supabase` - `v2.7.0`](#supabase---v270)
 - [`supabase_flutter` - `v2.9.0`](#supabase_flutter---v290)
 - [`yet_another_json_isolate` - `v2.1.0`](#yet_another_json_isolate---v210)
 - [`postgrest` - `v2.4.2`](#postgrest---v242)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `postgrest` - `v2.4.2`

---

#### `functions_client` - `v2.4.2`

 - **FIX**: FunctionException implements Exception ([#1134](https://github.com/supabase/supabase-flutter/issues/1134)). ([79edb81c](https://github.com/supabase/supabase-flutter/commit/79edb81c478ade80baab32c70740e988a692c85d))

#### `gotrue` - `v2.12.0`

 - **FIX**: Dispose supabase client after flutter web hot-restart ([#1142](https://github.com/supabase/supabase-flutter/issues/1142)). ([ce582e3e](https://github.com/supabase/supabase-flutter/commit/ce582e3ee7e5d9922d5e38554dfe36a97a47d988))
 - **FIX**(gotrue): AuthException .toString method ([#1148](https://github.com/supabase/supabase-flutter/issues/1148)). ([42fdc910](https://github.com/supabase/supabase-flutter/commit/42fdc910e4e71904f99ecaa9b68778c1d8b50a62))
 - **FIX**(gotrue): Handle empty error response ([#1143](https://github.com/supabase/supabase-flutter/issues/1143)). ([591bb82f](https://github.com/supabase/supabase-flutter/commit/591bb82f3fe114b071be82832984c68551c1920d))
 - **FEAT**(gotrue,supabase,supabase_flutter,realtime_client): Use web package to access web APIs ([#1135](https://github.com/supabase/supabase-flutter/issues/1135)). ([dfa71c9a](https://github.com/supabase/supabase-flutter/commit/dfa71c9a308b9c51f037f379196ed6f6a9e78f18))

#### `realtime_client` - `v2.5.0`

 - **FIX**: Dispose supabase client after flutter web hot-restart ([#1142](https://github.com/supabase/supabase-flutter/issues/1142)). ([ce582e3e](https://github.com/supabase/supabase-flutter/commit/ce582e3ee7e5d9922d5e38554dfe36a97a47d988))
 - **FEAT**(gotrue,supabase,supabase_flutter,realtime_client): Use web package to access web APIs ([#1135](https://github.com/supabase/supabase-flutter/issues/1135)). ([dfa71c9a](https://github.com/supabase/supabase-flutter/commit/dfa71c9a308b9c51f037f379196ed6f6a9e78f18))

#### `storage_client` - `v2.4.0`

 - **FEAT**(storage_client): Custom-metadata, exists, info methods ([#1023](https://github.com/supabase/supabase-flutter/issues/1023)). ([4d3f4bf5](https://github.com/supabase/supabase-flutter/commit/4d3f4bf5aee3216e76c063400b80de4aad0d3644))

#### `supabase` - `v2.7.0`

 - **FIX**: Dispose supabase client after flutter web hot-restart ([#1142](https://github.com/supabase/supabase-flutter/issues/1142)). ([ce582e3e](https://github.com/supabase/supabase-flutter/commit/ce582e3ee7e5d9922d5e38554dfe36a97a47d988))
 - **FEAT**(gotrue,supabase,supabase_flutter,realtime_client): Use web package to access web APIs ([#1135](https://github.com/supabase/supabase-flutter/issues/1135)). ([dfa71c9a](https://github.com/supabase/supabase-flutter/commit/dfa71c9a308b9c51f037f379196ed6f6a9e78f18))

#### `supabase_flutter` - `v2.9.0`

 - **FIX**: Dispose supabase client after flutter web hot-restart ([#1142](https://github.com/supabase/supabase-flutter/issues/1142)). ([ce582e3e](https://github.com/supabase/supabase-flutter/commit/ce582e3ee7e5d9922d5e38554dfe36a97a47d988))
 - **FEAT**(gotrue,supabase,supabase_flutter,realtime_client): Use web package to access web APIs ([#1135](https://github.com/supabase/supabase-flutter/issues/1135)). ([dfa71c9a](https://github.com/supabase/supabase-flutter/commit/dfa71c9a308b9c51f037f379196ed6f6a9e78f18))

#### `yet_another_json_isolate` - `v2.1.0`

 - **FEAT**: Add debugName parameter to YAJsonIsolate. ([#1118](https://github.com/supabase/supabase-flutter/issues/1118)). ([23ffc0e9](https://github.com/supabase/supabase-flutter/commit/23ffc0e9e3145adf49f7bb3d85c0cf4191ba9b99))


## 2025-02-24

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`functions_client` - `v2.4.1`](#functions_client---v241)
 - [`realtime_client` - `v2.4.2`](#realtime_client---v242)
 - [`storage_client` - `v2.3.1`](#storage_client---v231)
 - [`supabase` - `v2.6.3`](#supabase---v263)
 - [`supabase_flutter` - `v2.8.4`](#supabase_flutter---v284)

---

#### `functions_client` - `v2.4.1`

 - **DOCS**: Fix typos ([#1108](https://github.com/supabase/supabase-flutter/issues/1108)). ([46b483f8](https://github.com/supabase/supabase-flutter/commit/46b483f83a70fb7785ef3bccca6849fa6b07852c))

#### `realtime_client` - `v2.4.2`

 - **FIX**(realtime): Lower heartbeat interval to 25s ([#1119](https://github.com/supabase/supabase-flutter/issues/1119)). ([f58ed2ce](https://github.com/supabase/supabase-flutter/commit/f58ed2cecc967a116fa675d75c331c752686b7e2))

#### `storage_client` - `v2.3.1`

 - **DOCS**: Fix typos ([#1108](https://github.com/supabase/supabase-flutter/issues/1108)). ([46b483f8](https://github.com/supabase/supabase-flutter/commit/46b483f83a70fb7785ef3bccca6849fa6b07852c))

#### `supabase` - `v2.6.3`

 - **FIX**: Allow null to be returned from accessToken function when the user is not signed in ([#1099](https://github.com/supabase/supabase-flutter/issues/1099)). ([d04d9e63](https://github.com/supabase/supabase-flutter/commit/d04d9e63bcc46c2ee71e311b4c3addb216f0f520))
 - **DOCS**: Fix typos ([#1108](https://github.com/supabase/supabase-flutter/issues/1108)). ([46b483f8](https://github.com/supabase/supabase-flutter/commit/46b483f83a70fb7785ef3bccca6849fa6b07852c))

#### `supabase_flutter` - `v2.8.4`

 - **FIX**: Allow null to be returned from accessToken function when the user is not signed in ([#1099](https://github.com/supabase/supabase-flutter/issues/1099)). ([d04d9e63](https://github.com/supabase/supabase-flutter/commit/d04d9e63bcc46c2ee71e311b4c3addb216f0f520))
 - **DOCS**: Fix typos ([#1108](https://github.com/supabase/supabase-flutter/issues/1108)). ([46b483f8](https://github.com/supabase/supabase-flutter/commit/46b483f83a70fb7785ef3bccca6849fa6b07852c))


## 2025-01-01

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`postgrest` - `v2.4.1`](#postgrest---v241)
 - [`supabase` - `v2.6.2`](#supabase---v262)
 - [`supabase_flutter` - `v2.8.3`](#supabase_flutter---v283)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.6.2`
 - `supabase_flutter` - `v2.8.3`

---

#### `postgrest` - `v2.4.1`

 - **DOCS**: Fix typo for RPC docs ([#1105](https://github.com/supabase/supabase-flutter/issues/1105)). ([7c8c8630](https://github.com/supabase/supabase-flutter/commit/7c8c8630257984f429406b0d85a8601881712343))


## 2024-12-17

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.11.1`](#gotrue---v2111)
 - [`realtime_client` - `v2.4.1`](#realtime_client---v241)
 - [`storage_client` - `v2.3.0`](#storage_client---v230)
 - [`supabase` - `v2.6.1`](#supabase---v261)
 - [`supabase_flutter` - `v2.8.2`](#supabase_flutter---v282)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_flutter` - `v2.8.2`

---

#### `gotrue` - `v2.11.1`

 - **FIX**: Ignore email and phone assertions when token hash is being verified ([#1097](https://github.com/supabase/supabase-flutter/issues/1097)). ([c9717861](https://github.com/supabase/supabase-flutter/commit/c97178610e8cd7a65a2f6a926ab559987e786d75))

#### `realtime_client` - `v2.4.1`

 - **FIX**(realtime_client): Prevent sending expired tokens ([#1095](https://github.com/supabase/supabase-flutter/issues/1095)). ([1bb034f0](https://github.com/supabase/supabase-flutter/commit/1bb034f0f82b03d629edc733688c8648cf01e5b9))

#### `storage_client` - `v2.3.0`

- **FEAT**: Support mime 2.0.0 ([#1079](https://github.com/supabase/supabase-flutter/pull/1079)).

#### `supabase` - `v2.6.1`

 - **FIX**(realtime_client): Prevent sending expired tokens ([#1095](https://github.com/supabase/supabase-flutter/issues/1095)). ([1bb034f0](https://github.com/supabase/supabase-flutter/commit/1bb034f0f82b03d629edc733688c8648cf01e5b9))
 - **FIX**(realtime_client): Consolidate realtime subscription for stream ([#1096](https://github.com/supabase/supabase-flutter/issues/1096)). ([4e351155](https://github.com/supabase/supabase-flutter/commit/4e3511551cb0d6da673fa5c4187f7ada2a1f8865))


## 2024-11-17

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.11.0`](#gotrue---v2110)
 - [`postgrest` - `v2.4.0`](#postgrest---v240)
 - [`supabase` - `v2.6.0`](#supabase---v260)
 - [`supabase_flutter` - `v2.8.1`](#supabase_flutter---v281)

---

#### `gotrue` - `v2.11.0`

 - **FIX**: Add equality to user attributes classes ([#1070](https://github.com/supabase/supabase-flutter/issues/1070)). ([7e7bc0ca](https://github.com/supabase/supabase-flutter/commit/7e7bc0cac722c0f3404b3f9320c536454bc51cea))
 - **FIX**: Updated gotrue types.dart to include slackOidc ([#1066](https://github.com/supabase/supabase-flutter/issues/1066)). ([12007b32](https://github.com/supabase/supabase-flutter/commit/12007b3206c15a87c373af46bc5f4a17aa646f62))
 - **FIX**: Send metadata inviteUserByEmail() ([#1061](https://github.com/supabase/supabase-flutter/issues/1061)). ([598540d2](https://github.com/supabase/supabase-flutter/commit/598540d2aac27d64e6be5d4a2e855d928f87fda6))
 - **FEAT**: Add Keycloak Provider on signInWithIdToken ([#1068](https://github.com/supabase/supabase-flutter/issues/1068)). ([be998fda](https://github.com/supabase/supabase-flutter/commit/be998fda6365bcf157dc96e3e4ea7009415045ee))

#### `postgrest` - `v2.4.0`

 - **FEAT**: Read-only access mode rpc ([#1081](https://github.com/supabase/supabase-flutter/issues/1081)). ([d0a04154](https://github.com/supabase/supabase-flutter/commit/d0a04154ff56d40d00e1c9282d8ba859681c7275))

#### `supabase` - `v2.6.0`

 - **FIX**: Support custom access token ([#1073](https://github.com/supabase/supabase-flutter/issues/1073)). ([fc9ad2c9](https://github.com/supabase/supabase-flutter/commit/fc9ad2c94a02921ca8ced4564d9bcd8cde2c2397))
 - **FEAT**: Read-only access mode rpc ([#1081](https://github.com/supabase/supabase-flutter/issues/1081)). ([d0a04154](https://github.com/supabase/supabase-flutter/commit/d0a04154ff56d40d00e1c9282d8ba859681c7275))

#### `supabase_flutter` - `v2.8.1`

 - **FIX**: Support custom access token ([#1073](https://github.com/supabase/supabase-flutter/issues/1073)). ([fc9ad2c9](https://github.com/supabase/supabase-flutter/commit/fc9ad2c94a02921ca8ced4564d9bcd8cde2c2397))


## 2024-10-07

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`functions_client` - `v2.4.0`](#functions_client---v240)
 - [`gotrue` - `v2.10.0`](#gotrue---v2100)
 - [`postgrest` - `v2.3.0`](#postgrest---v230)
 - [`realtime_client` - `v2.4.0`](#realtime_client---v240)
 - [`storage_client` - `v2.2.0`](#storage_client---v220)
 - [`supabase` - `v2.5.0`](#supabase---v250)
 - [`supabase_flutter` - `v2.8.0`](#supabase_flutter---v280)

---

#### `functions_client` - `v2.4.0`

 - **FEAT**: Add logging ([#1042](https://github.com/supabase/supabase-flutter/issues/1042)). ([d1ecabd7](https://github.com/supabase/supabase-flutter/commit/d1ecabd77881a0488d2d4b41ea5ee5abda6c5c35))

#### `gotrue` - `v2.10.0`

 - **FIX**: Rename logger from gotrue to auth ([#1055](https://github.com/supabase/supabase-flutter/issues/1055)). ([eea1ea6c](https://github.com/supabase/supabase-flutter/commit/eea1ea6c4e200e8ffc52d8343c0684c19670e3ed))
 - **FEAT**: Add logging ([#1042](https://github.com/supabase/supabase-flutter/issues/1042)). ([d1ecabd7](https://github.com/supabase/supabase-flutter/commit/d1ecabd77881a0488d2d4b41ea5ee5abda6c5c35))

#### `postgrest` - `v2.3.0`

 - **FEAT**: Add logging ([#1042](https://github.com/supabase/supabase-flutter/issues/1042)). ([d1ecabd7](https://github.com/supabase/supabase-flutter/commit/d1ecabd77881a0488d2d4b41ea5ee5abda6c5c35))

#### `realtime_client` - `v2.4.0`

 - **FEAT**: Add logging ([#1042](https://github.com/supabase/supabase-flutter/issues/1042)). ([d1ecabd7](https://github.com/supabase/supabase-flutter/commit/d1ecabd77881a0488d2d4b41ea5ee5abda6c5c35))

#### `storage_client` - `v2.2.0`

 - **FEAT**: Add logging ([#1042](https://github.com/supabase/supabase-flutter/issues/1042)). ([d1ecabd7](https://github.com/supabase/supabase-flutter/commit/d1ecabd77881a0488d2d4b41ea5ee5abda6c5c35))

#### `supabase` - `v2.5.0`

 - **FEAT**: Add logging ([#1042](https://github.com/supabase/supabase-flutter/issues/1042)). ([d1ecabd7](https://github.com/supabase/supabase-flutter/commit/d1ecabd77881a0488d2d4b41ea5ee5abda6c5c35))

#### `supabase_flutter` - `v2.8.0`

 - **FIX**: Rename logger from gotrue to auth ([#1055](https://github.com/supabase/supabase-flutter/issues/1055)). ([eea1ea6c](https://github.com/supabase/supabase-flutter/commit/eea1ea6c4e200e8ffc52d8343c0684c19670e3ed))
 - **FEAT**: Add logging ([#1042](https://github.com/supabase/supabase-flutter/issues/1042)). ([d1ecabd7](https://github.com/supabase/supabase-flutter/commit/d1ecabd77881a0488d2d4b41ea5ee5abda6c5c35))


## 2024-09-30

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.9.0`](#gotrue---v290)
 - [`postgrest` - `v2.2.0`](#postgrest---v220)
 - [`realtime_client` - `v2.3.0`](#realtime_client---v230)
 - [`storage_client` - `v2.1.0`](#storage_client---v210)
 - [`supabase` - `v2.4.0`](#supabase---v240)
 - [`supabase_flutter` - `v2.7.0`](#supabase_flutter---v270)
 - [`yet_another_json_isolate` - `v2.0.3`](#yet_another_json_isolate---v203)
 - [`functions_client` - `v2.3.3`](#functions_client---v233)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `functions_client` - `v2.3.3`

---

#### `gotrue` - `v2.9.0`

 - **FIX**: Support all mfa auth methods ([#1030](https://github.com/supabase/supabase-flutter/issues/1030)). ([773b7de7](https://github.com/supabase/supabase-flutter/commit/773b7de74461ca3ea857d11b1abdfdf35fb540d4))
 - **FEAT**: Broadcast auth events to other tabs on web ([#1005](https://github.com/supabase/supabase-flutter/issues/1005)). ([8f473f1a](https://github.com/supabase/supabase-flutter/commit/8f473f1a99e0cbb9d570eb3fff0786ed5084351c))

#### `postgrest` - `v2.2.0`

 - **FEAT**: Add setHeader method on postgrest builder ([#1003](https://github.com/supabase/supabase-flutter/issues/1003)). ([efe8e5df](https://github.com/supabase/supabase-flutter/commit/efe8e5df7935b75b580e2ead01b9c08ac7b94c2c))

#### `realtime_client` - `v2.3.0`

 - **FIX**: Better stream and access token management ([#1019](https://github.com/supabase/supabase-flutter/issues/1019)). ([4a8b6416](https://github.com/supabase/supabase-flutter/commit/4a8b641661da4ce9b6ddaea64793df58411809f7))
 - **FEAT**: Added onSystemEvents listener ([#1025](https://github.com/supabase/supabase-flutter/issues/1025)). ([a12b097f](https://github.com/supabase/supabase-flutter/commit/a12b097ff76270d6108e97335a3a6ea0adf0b460))

#### `storage_client` - `v2.1.0`

 - **FEAT**(storage_client): Support copy/move to different bucket ([#1043](https://github.com/supabase/supabase-flutter/issues/1043)). ([e095c14e](https://github.com/supabase/supabase-flutter/commit/e095c14e29e82cceb96220b5d73e67d991909478))

#### `supabase` - `v2.4.0`

 - **FIX**: Better stream and access token management ([#1019](https://github.com/supabase/supabase-flutter/issues/1019)). ([4a8b6416](https://github.com/supabase/supabase-flutter/commit/4a8b641661da4ce9b6ddaea64793df58411809f7))
 - **FEAT**: Broadcast auth events to other tabs on web ([#1005](https://github.com/supabase/supabase-flutter/issues/1005)). ([8f473f1a](https://github.com/supabase/supabase-flutter/commit/8f473f1a99e0cbb9d570eb3fff0786ed5084351c))

#### `supabase_flutter` - `v2.7.0`

 - **FIX**: Better stream and access token management ([#1019](https://github.com/supabase/supabase-flutter/issues/1019)). ([4a8b6416](https://github.com/supabase/supabase-flutter/commit/4a8b641661da4ce9b6ddaea64793df58411809f7))
 - **FIX**: Update example native code ([#1029](https://github.com/supabase/supabase-flutter/issues/1029)). ([588b5000](https://github.com/supabase/supabase-flutter/commit/588b5000d64a5d71b45ed57f70f0ed812dd34619))
 - **FEAT**: Broadcast auth events to other tabs on web ([#1005](https://github.com/supabase/supabase-flutter/issues/1005)). ([8f473f1a](https://github.com/supabase/supabase-flutter/commit/8f473f1a99e0cbb9d570eb3fff0786ed5084351c))

#### `yet_another_json_isolate` - `v2.0.3`

 - **FIX**(yet_another_json_isolate): Conditional export now works correctly with Dart 3.5+ ([#1048](https://github.com/supabase/supabase-flutter/issues/1048)). ([6c80a745](https://github.com/supabase/supabase-flutter/commit/6c80a745cd387250995fa3140aac54169466f5bb))


## 2024-08-13

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`functions_client` - `v2.3.2`](#functions_client---v232)
 - [`gotrue` - `v2.8.4`](#gotrue---v284)
 - [`postgrest` - `v2.1.4`](#postgrest---v214)
 - [`realtime_client` - `v2.2.1`](#realtime_client---v221)
 - [`storage_client` - `v2.0.3`](#storage_client---v203)
 - [`supabase` - `v2.3.0`](#supabase---v230)
 - [`supabase_flutter` - `v2.6.0`](#supabase_flutter---v260)
 - [`yet_another_json_isolate` - `v2.0.2`](#yet_another_json_isolate---v202)

---

#### `functions_client` - `v2.3.2`

 - **FIX**: Upgrade `web_socket_channel` for supporting `web: ^1.0.0` and therefore WASM compilation on web ([#992](https://github.com/supabase/supabase-flutter/issues/992)). ([7da68565](https://github.com/supabase/supabase-flutter/commit/7da68565a7aa578305b099d7af755a7b0bcaca46))

#### `gotrue` - `v2.8.4`

 - **FIX**: Added missing error codes for AuthException ([#995](https://github.com/supabase/supabase-flutter/issues/995)). ([4e0270a0](https://github.com/supabase/supabase-flutter/commit/4e0270a069ecf5aae42031c77200d268519ac99b))
 - **FIX**: Upgrade `web_socket_channel` for supporting `web: ^1.0.0` and therefore WASM compilation on web ([#992](https://github.com/supabase/supabase-flutter/issues/992)). ([7da68565](https://github.com/supabase/supabase-flutter/commit/7da68565a7aa578305b099d7af755a7b0bcaca46))

#### `postgrest` - `v2.1.4`

 - **FIX**: Upgrade `web_socket_channel` for supporting `web: ^1.0.0` and therefore WASM compilation on web ([#992](https://github.com/supabase/supabase-flutter/issues/992)). ([7da68565](https://github.com/supabase/supabase-flutter/commit/7da68565a7aa578305b099d7af755a7b0bcaca46))

#### `realtime_client` - `v2.2.1`

 - **FIX**: Upgrade `web_socket_channel` for supporting `web: ^1.0.0` and therefore WASM compilation on web ([#992](https://github.com/supabase/supabase-flutter/issues/992)). ([7da68565](https://github.com/supabase/supabase-flutter/commit/7da68565a7aa578305b099d7af755a7b0bcaca46))

#### `storage_client` - `v2.0.3`

 - **FIX**: Upgrade `web_socket_channel` for supporting `web: ^1.0.0` and therefore WASM compilation on web ([#992](https://github.com/supabase/supabase-flutter/issues/992)). ([7da68565](https://github.com/supabase/supabase-flutter/commit/7da68565a7aa578305b099d7af755a7b0bcaca46))

#### `supabase` - `v2.3.0`

 - **FIX**: Upgrade `web_socket_channel` for supporting `web: ^1.0.0` and therefore WASM compilation on web ([#992](https://github.com/supabase/supabase-flutter/issues/992)). ([7da68565](https://github.com/supabase/supabase-flutter/commit/7da68565a7aa578305b099d7af755a7b0bcaca46))
 - **FEAT**: Add third-party auth support ([#999](https://github.com/supabase/supabase-flutter/issues/999)). ([c68d44d1](https://github.com/supabase/supabase-flutter/commit/c68d44d10ac4bf8180e5b1833fe0e2bfa2c83515))

#### `supabase_flutter` - `v2.6.0`

 - **FIX**: Upgrade `web_socket_channel` for supporting `web: ^1.0.0` and therefore WASM compilation on web ([#992](https://github.com/supabase/supabase-flutter/issues/992)). ([7da68565](https://github.com/supabase/supabase-flutter/commit/7da68565a7aa578305b099d7af755a7b0bcaca46))
 - **FEAT**: Add third-party auth support ([#999](https://github.com/supabase/supabase-flutter/issues/999)). ([c68d44d1](https://github.com/supabase/supabase-flutter/commit/c68d44d10ac4bf8180e5b1833fe0e2bfa2c83515))

#### `yet_another_json_isolate` - `v2.0.2`

 - **FIX**: Upgrade `web_socket_channel` for supporting `web: ^1.0.0` and therefore WASM compilation on web ([#992](https://github.com/supabase/supabase-flutter/issues/992)). ([7da68565](https://github.com/supabase/supabase-flutter/commit/7da68565a7aa578305b099d7af755a7b0bcaca46))


## 2024-07-26

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`yet_another_json_isolate` - `v2.0.1`](#yet_another_json_isolate---v201)
 - [`postgrest` - `v2.1.3`](#postgrest---v213)
 - [`functions_client` - `v2.3.1`](#functions_client---v231)
 - [`supabase` - `v2.2.7`](#supabase---v227)
 - [`supabase_flutter` - `v2.5.11`](#supabase_flutter---v2511)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `postgrest` - `v2.1.3`
 - `functions_client` - `v2.3.1`
 - `supabase` - `v2.2.7`
 - `supabase_flutter` - `v2.5.11`

---

#### `yet_another_json_isolate` - `v2.0.1`

 - **FIX**: Make sure the package can be built on Flutter web ([#990](https://github.com/supabase/supabase-flutter/issues/990)). ([742b761c](https://github.com/supabase/supabase-flutter/commit/742b761c2c84a8b3d75e7966444f57a0dd5e692e))


## 2024-07-25

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`functions_client` - `v2.3.0`](#functions_client---v230)
 - [`supabase` - `v2.2.6`](#supabase---v226)
 - [`supabase_flutter` - `v2.5.10`](#supabase_flutter---v2510)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.2.6`
 - `supabase_flutter` - `v2.5.10`

---

#### `functions_client` - `v2.3.0`

 - **FIX**(functions_client): Add `toString` to `FunctionException` ([#985](https://github.com/supabase/supabase-flutter/issues/985)). ([e072ff74](https://github.com/supabase/supabase-flutter/commit/e072ff74c71858ea3c9ede3361d2cdf710b22388))
 - **FEAT**: Support MultipartRequest in functions invoke ([#977](https://github.com/supabase/supabase-flutter/issues/977)). ([09698edf](https://github.com/supabase/supabase-flutter/commit/09698edfba348794aee52e28d55903941cc49bcf))


## 2024-07-21

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`supabase` - `v2.2.5`](#supabase---v225)
 - [`supabase_flutter` - `v2.5.9`](#supabase_flutter---v259)

---

#### `supabase` - `v2.2.5`

 - **FIX**: Add error messages for when the session or expiresAt was missing while making API requests.  ([#976](https://github.com/supabase/supabase-flutter/issues/976)). ([a25993cb](https://github.com/supabase/supabase-flutter/commit/a25993cbe5270c862023c23741fa0be048bb4731))

#### `supabase_flutter` - `v2.5.9`

 - **FIX**(gotrue): Ensure a single `initialSession` is emitted. ([#975](https://github.com/supabase/supabase-flutter/issues/975)). ([6323f9fd](https://github.com/supabase/supabase-flutter/commit/6323f9fd40564b36027a1fc48004822baa063e19))


## 2024-07-12

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.8.3`](#gotrue---v283)
 - [`realtime_client` - `v2.2.0`](#realtime_client---v220)
 - [`supabase_flutter` - `v2.5.8`](#supabase_flutter---v258)
 - [`supabase` - `v2.2.4`](#supabase---v224)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.2.4`

---

#### `gotrue` - `v2.8.3`

 - **FIX**: Add error_code from url to AuthException ([#968](https://github.com/supabase/supabase-flutter/issues/968)). ([c741fe9d](https://github.com/supabase/supabase-flutter/commit/c741fe9d7458e7aaadf779a8d8f14636b4aeb136))
 - **FIX**: Add magiclink as authenticaiton method in mfa ([#967](https://github.com/supabase/supabase-flutter/issues/967)). ([4a871773](https://github.com/supabase/supabase-flutter/commit/4a87177389ad834febee20e9159e1ae1eb8be890))

#### `realtime_client` - `v2.2.0`

 - **FEAT**(realtime_client): Add support for authorized realtime channels with broadcast and presence. ([#970](https://github.com/supabase/supabase-flutter/issues/970)). ([8305fef6](https://github.com/supabase/supabase-flutter/commit/8305fef65eecbcca5d7d39ad7fc684d4134a578d))

#### `supabase_flutter` - `v2.5.8`

 - **FIX**: Fix duplicate initial deeplink handling when using AppLinks >= 6.0.0 ([#965](https://github.com/supabase/supabase-flutter/issues/965)). ([74747f0d](https://github.com/supabase/supabase-flutter/commit/74747f0de13187ddb2ebfba06a75d902dd1d98a5))


## 2024-07-02

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.8.2`](#gotrue---v282)
 - [`supabase` - `v2.2.3`](#supabase---v223)
 - [`supabase_flutter` - `v2.5.7`](#supabase_flutter---v257)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.2.3`
 - `supabase_flutter` - `v2.5.7`

---

#### `gotrue` - `v2.8.2`

 - **FIX**: Store actual error in AuthException ([#959](https://github.com/supabase/supabase-flutter/issues/959)). ([aa6c2183](https://github.com/supabase/supabase-flutter/commit/aa6c2183891118f775a013227790fc92e4de8a73))


## 2024-06-17

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.8.1`](#gotrue---v281)
 - [`supabase` - `v2.2.2`](#supabase---v222)
 - [`supabase_flutter` - `v2.5.6`](#supabase_flutter---v256)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.2.2`
 - `supabase_flutter` - `v2.5.6`

---

#### `gotrue` - `v2.8.1`

 - **FIX**: Make token in verifyOtp nullable ([#950](https://github.com/supabase/supabase-flutter/issues/950)). ([0e69c58f](https://github.com/supabase/supabase-flutter/commit/0e69c58fab161c52c6f7a0127b3fb3f73f1995e4))


## 2024-06-11

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.8.0`](#gotrue---v280)
 - [`supabase` - `v2.2.1`](#supabase---v221)
 - [`supabase_flutter` - `v2.5.5`](#supabase_flutter---v255)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.2.1`
 - `supabase_flutter` - `v2.5.5`

---

#### `gotrue` - `v2.8.0`

 - **FIX**(gotrue): Signing in does not remove the session unless the operation succeeds. ([#945](https://github.com/supabase/supabase-flutter/issues/945)). ([b2854c56](https://github.com/supabase/supabase-flutter/commit/b2854c564f0f5e7844302a2f7e63394fa4c6fc34))
 - **FEAT**: Add zoom as a OAuth provider ([#944](https://github.com/supabase/supabase-flutter/issues/944)). ([98718b13](https://github.com/supabase/supabase-flutter/commit/98718b13172b4008547a2e2c6304b04ffb932bdf))


## 2024-05-28

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`storage_client` - `v2.0.2`](#storage_client---v202)
 - [`realtime_client` - `v2.1.0`](#realtime_client---v210)
 - [`supabase` - `v2.2.0`](#supabase---v220)
 - [`supabase_flutter` - `v2.5.4`](#supabase_flutter---v254)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase_flutter` - `v2.5.4`

---

#### `storage_client` - `v2.0.2`

 - **CHORE**: Add some comments on storage symbols ([#938](https://github.com/supabase/supabase-flutter/issues/938)).

#### `realtime_client` - `v2.1.0`

 - **FEAT**: Allow setting `timeout` of `RealtimeClient`. ([#932](https://github.com/supabase/supabase-flutter/issues/932)). ([dba8bae0](https://github.com/supabase/supabase-flutter/commit/dba8bae0c87209c8f900d753a1e15be7557a07dc))

#### `supabase` - `v2.2.0`

 - **FEAT**: Allow setting `timeout` of `RealtimeClient`. ([#932](https://github.com/supabase/supabase-flutter/issues/932)). ([dba8bae0](https://github.com/supabase/supabase-flutter/commit/dba8bae0c87209c8f900d753a1e15be7557a07dc))


## 2024-05-13

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`functions_client` - `v2.2.0`](#functions_client---v220)
 - [`gotrue` - `v2.7.0`](#gotrue---v270)
 - [`postgrest` - `v2.1.2`](#postgrest---v212)
 - [`supabase_flutter` - `v2.5.3`](#supabase_flutter---v253)
 - [`supabase` - `v2.1.3`](#supabase---v213)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.1.3`

---

#### `functions_client` - `v2.2.0`

 - **FEAT**(functions): Invoke function with custom query params ([#926](https://github.com/supabase/supabase-flutter/issues/926)). ([7ded898d](https://github.com/supabase/supabase-flutter/commit/7ded898dee07004cbb20e4d7c209f94a507fad3b))

#### `gotrue` - `v2.7.0`

 - **FEAT**(goture): Allow OAuthProvider.kakao for signInWithIdToken ([#922](https://github.com/supabase/supabase-flutter/issues/922)). ([e21db454](https://github.com/supabase/supabase-flutter/commit/e21db454003bbd960af634a01b9642c46284715e))

#### `postgrest` - `v2.1.2`

 - **FIX**(postgrest): Update parameter type of `isFilter()` to only allow boolean or null ([#920](https://github.com/supabase/supabase-flutter/issues/920)). ([0a3b73e0](https://github.com/supabase/supabase-flutter/commit/0a3b73e02f90ad8d05cf96bf91336a951982b800))
 - **FIX**(postgrest): Update parameter type of `match()` filter so that null values cannot be passed.  ([#919](https://github.com/supabase/supabase-flutter/issues/919)). ([0902124f](https://github.com/supabase/supabase-flutter/commit/0902124f7fa4b0fab07cc4b43a895914514fd04a))

#### `supabase_flutter` - `v2.5.3`

 - **FIX**: Keep compatible with app_links 6.0.0 and 5.0.0 ([#918](https://github.com/supabase/supabase-flutter/issues/918)). ([04a59dca](https://github.com/supabase/supabase-flutter/commit/04a59dcae738cf41e3a7daa293751db444f80f4c))


## 2024-04-29

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`functions_client` - `v2.1.0`](#functions_client---v210)
 - [`gotrue` - `v2.6.1`](#gotrue---v261)
 - [`supabase_flutter` - `v2.5.2`](#supabase_flutter---v252)
 - [`supabase` - `v2.1.2`](#supabase---v212)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.1.2`

---

#### `functions_client` - `v2.1.0`

 - **FEAT**(functions_client): Add SSE support to invoke method ([#905](https://github.com/supabase/supabase-flutter/issues/905)). ([2e052440](https://github.com/supabase/supabase-flutter/commit/2e052440e3889e52cb97cb44a70048713e0b583e))

#### `gotrue` - `v2.6.1`

 - **FIX**: Add newEmail to admin generateLink method ([#904](https://github.com/supabase/supabase-flutter/issues/904)). ([5697e206](https://github.com/supabase/supabase-flutter/commit/5697e2060de1596626026a0f9ffd846435a6967a))
 - **FIX**: Weak password throws `AuthWeakPasswordException`. ([#897](https://github.com/supabase/supabase-flutter/issues/897)). ([4f5b853c](https://github.com/supabase/supabase-flutter/commit/4f5b853cfb72f92bdceb8446397057ec434f1da3))

#### `supabase_flutter` - `v2.5.2`

 - **FIX**: Update app_links dependency to accept v5.0.0 ([#908](https://github.com/supabase/supabase-flutter/issues/908)). ([7e9b9054](https://github.com/supabase/supabase-flutter/commit/7e9b905475c58d77078655e7cd944236f00a07a9))


## 2024-04-15

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`realtime_client` - `v2.0.4`](#realtime_client---v204)
 - [`supabase` - `v2.1.1`](#supabase---v211)
 - [`supabase_flutter` - `v2.5.1`](#supabase_flutter---v251)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.1.1`
 - `supabase_flutter` - `v2.5.1`

---

#### `realtime_client` - `v2.0.4`

 - **FIX**(realtime_client): Accept an error on track when the server returns an error ([#888](https://github.com/supabase/supabase-flutter/issues/888)). ([f829be58](https://github.com/supabase/supabase-flutter/commit/f829be584bab5af51256bbc8c176e95d52008ebe))


## 2024-04-09

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.6.0`](#gotrue---v260)
 - [`realtime_client` - `v2.0.3`](#realtime_client---v203)
 - [`supabase` - `v2.1.0`](#supabase---v210)
 - [`supabase_flutter` - `v2.5.0`](#supabase_flutter---v250)

---

#### `gotrue` - `v2.6.0`

 - **FIX**: Typos in gotrue_client.dart ([#882](https://github.com/supabase/supabase-flutter/issues/882)). ([54a0b979](https://github.com/supabase/supabase-flutter/commit/54a0b979f61a0a161b805c23329964ca626000ce))
 - **FEAT**(gotrue): Add `signInAnonymously()` method ([#883](https://github.com/supabase/supabase-flutter/issues/883)). ([2e636131](https://github.com/supabase/supabase-flutter/commit/2e636131667e6375a24fd08342c62f20eb5ea143))
 - **FEAT**(gotrue,supabase_flutter): New auth token refresh algorithm ([#879](https://github.com/supabase/supabase-flutter/issues/879)). ([99931681](https://github.com/supabase/supabase-flutter/commit/9993168137f2e48279840c6c1b311ac7ac6138a6))

#### `realtime_client` - `v2.0.3`

 - **FIX**: Don't send access token  in rest broadcast ([#881](https://github.com/supabase/supabase-flutter/issues/881)). ([01a10c97](https://github.com/supabase/supabase-flutter/commit/01a10c9708f6a9d4d2d2b0756009aa895c7238f6))

#### `supabase` - `v2.1.0`

 - **FIX**: Don't send access token  in rest broadcast ([#881](https://github.com/supabase/supabase-flutter/issues/881)). ([01a10c97](https://github.com/supabase/supabase-flutter/commit/01a10c9708f6a9d4d2d2b0756009aa895c7238f6))
 - **FEAT**(gotrue,supabase_flutter): New auth token refresh algorithm ([#879](https://github.com/supabase/supabase-flutter/issues/879)). ([99931681](https://github.com/supabase/supabase-flutter/commit/9993168137f2e48279840c6c1b311ac7ac6138a6))

#### `supabase_flutter` - `v2.5.0`

 - **FEAT**(gotrue,supabase_flutter): New auth token refresh algorithm ([#879](https://github.com/supabase/supabase-flutter/issues/879)). ([99931681](https://github.com/supabase/supabase-flutter/commit/9993168137f2e48279840c6c1b311ac7ac6138a6))


## 2024-04-02

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`realtime_client` - `v2.0.2`](#realtime_client---v202)
 - [`supabase_flutter` - `v2.4.0`](#supabase_flutter---v240)
 - [`supabase` - `v2.0.9`](#supabase---v209)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.0.9`

---

#### `realtime_client` - `v2.0.2`

 - **FIX**(realtime_client): Fix issue where `null` `timestamp` type column becomes `"null"` string on realtime ([#855](https://github.com/supabase/supabase-flutter/issues/855)). ([c59bdbbf](https://github.com/supabase/supabase-flutter/commit/c59bdbbf2b098f83d81d189cb36fd822787a880a))

#### `supabase_flutter` - `v2.4.0`

 - **FEAT**: Add `detectSessionInUri` option to optionally disable deep link observer.  ([#848](https://github.com/supabase/supabase-flutter/issues/848)). ([cb9aed80](https://github.com/supabase/supabase-flutter/commit/cb9aed8056a9725f8a3413958530474faef1d5d1))
 - **DOCS**: Fixed imprecision in Custom Local Storage README.md ([#853](https://github.com/supabase/supabase-flutter/issues/853)). ([6655e576](https://github.com/supabase/supabase-flutter/commit/6655e576b96550e91a24eccce3a79c948adf2922))


## 2024-02-19

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.5.1`](#gotrue---v251)
 - [`postgrest` - `v2.1.1`](#postgrest---v211)
 - [`realtime_client` - `v2.0.1`](#realtime_client---v201)
 - [`supabase` - `v2.0.8`](#supabase---v208)
 - [`supabase_flutter` - `v2.3.4`](#supabase_flutter---v234)

---

#### `gotrue` - `v2.5.1`

 - **FIX**: Correct the id value passed to `.unlinkIdentity()` method ([#841](https://github.com/supabase/supabase-flutter/issues/841)). ([0585cdde](https://github.com/supabase/supabase-flutter/commit/0585cdde4eefa61eda4c67e41b8f6f266b891fca))
 - **FIX**(gotrue,supabase_flutter): Throw error when parsing auth URL that contains an error description. ([#839](https://github.com/supabase/supabase-flutter/issues/839)). ([afc4ce51](https://github.com/supabase/supabase-flutter/commit/afc4ce51c14798c2319a0ebebe231895c6ddd8ae))

#### `postgrest` - `v2.1.1`

 - **DOCS**(postgrest): Expand documentation for `contains` and `containedBy` methods ([#824](https://github.com/supabase/supabase-flutter/issues/824)). ([e241e766](https://github.com/supabase/supabase-flutter/commit/e241e7668e4e0bafd6612011fef730f9b99874bc))

#### `realtime_client` - `v2.0.1`

 - **REFACTOR**: Deprecate `eventsPerSecond` on Realtime ([#838](https://github.com/supabase/supabase-flutter/issues/838)). ([42383873](https://github.com/supabase/supabase-flutter/commit/42383873a71bbfbecb971e752806241bfdcaa0c2))

#### `supabase` - `v2.0.8`

 - **REFACTOR**: Deprecate `eventsPerSecond` on Realtime ([#838](https://github.com/supabase/supabase-flutter/issues/838)). ([42383873](https://github.com/supabase/supabase-flutter/commit/42383873a71bbfbecb971e752806241bfdcaa0c2))

#### `supabase_flutter` - `v2.3.4`

 - **FIX**(gotrue,supabase_flutter): Throw error when parsing auth URL that contains an error description. ([#839](https://github.com/supabase/supabase-flutter/issues/839)). ([afc4ce51](https://github.com/supabase/supabase-flutter/commit/afc4ce51c14798c2319a0ebebe231895c6ddd8ae))
 - **FIX**: Correct the class name used for custom storage ([#825](https://github.com/supabase/supabase-flutter/issues/825)). ([a7216626](https://github.com/supabase/supabase-flutter/commit/a72166268facd97f07cf9588415a2f3d31f68c22))


## 2024-02-06

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`supabase_flutter` - `v2.3.3`](#supabase_flutter---v233)

---

#### `supabase_flutter` - `v2.3.3`

 - **REFACTOR**: Remove hive dependency and add instructinos to migration from v1 while persisting the auth state ([#823](https://github.com/supabase/supabase-flutter/issues/823)). ([26885c20](https://github.com/supabase/supabase-flutter/commit/26885c20167fd8f689ed0bd532fbff04f0e8006f))


## 2024-01-31

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.5.0`](#gotrue---v250)
 - [`storage_client` - `v2.0.1`](#storage_client---v201)
 - [`supabase_flutter` - `v2.3.2`](#supabase_flutter---v232)
 - [`supabase` - `v2.0.7`](#supabase---v207)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.0.7`

---

#### `gotrue` - `v2.5.0`

 - **FEAT**: Add token hash to verifyOtp ([#813](https://github.com/supabase/supabase-flutter/issues/813)). ([a789d795](https://github.com/supabase/supabase-flutter/commit/a789d7954f8a66e0e8eaa271b82cd2daf274e6de))

#### `storage_client` - `v2.0.1`

 - **FIX**: Use per client fetch instance ([#818](https://github.com/supabase/supabase-flutter/issues/818)). ([0f3182c4](https://github.com/supabase/supabase-flutter/commit/0f3182c4f34ca5096b6dd747edf6ade0d1ec1c9e))

#### `supabase_flutter` - `v2.3.2`

 - **FIX**: Remove platform check to start deep link observer on every platform including Linux ([#815](https://github.com/supabase/supabase-flutter/issues/815)). ([9b05eeac](https://github.com/supabase/supabase-flutter/commit/9b05eeac559a1f2da6289e1d70b3fa89e262fa3c))


## 2024-01-23

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.4.1`](#gotrue---v241)
 - [`supabase` - `v2.0.6`](#supabase---v206)
 - [`supabase_flutter` - `v2.3.1`](#supabase_flutter---v231)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.0.6`
 - `supabase_flutter` - `v2.3.1`

---

#### `gotrue` - `v2.4.1`

 - **FIX**(gotrue): Set _currentUser when setting initial session ([#806](https://github.com/supabase/supabase-flutter/issues/806)). ([042f3c6d](https://github.com/supabase/supabase-flutter/commit/042f3c6dde7db6f479088ad788a4bbcbba640808))


## 2024-01-19

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.4.0`](#gotrue---v240)
 - [`supabase_flutter` - `v2.3.0`](#supabase_flutter---v230)
 - [`supabase` - `v2.0.5`](#supabase---v205)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.0.5`

---

#### `gotrue` - `v2.4.0`

 - **FEAT**(gotrue,supabase_flutter): Add `signInWithSSO` method ([#798](https://github.com/supabase/supabase-flutter/issues/798)). ([87c16327](https://github.com/supabase/supabase-flutter/commit/87c163279866ac9d44756fd7d5faf01d48860fb0))

#### `supabase_flutter` - `v2.3.0`

 - **FIX**(supabase_flutter): Add timeout to Hive.openBox to fix hanging issue ([#799](https://github.com/supabase/supabase-flutter/issues/799)). ([7fc3ed0b](https://github.com/supabase/supabase-flutter/commit/7fc3ed0bfc14335e3a87b60edc25ba6edbfce6ab))
 - **FEAT**(gotrue,supabase_flutter): Add `signInWithSSO` method ([#798](https://github.com/supabase/supabase-flutter/issues/798)). ([87c16327](https://github.com/supabase/supabase-flutter/commit/87c163279866ac9d44756fd7d5faf01d48860fb0))


## 2024-01-09

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.3.0`](#gotrue---v230)
 - [`supabase_flutter` - `v2.2.0`](#supabase_flutter---v220)
 - [`supabase` - `v2.0.4`](#supabase---v204)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.0.4`

---

#### `gotrue` - `v2.3.0`

 - **FEAT**: Add linkedin_oidc OAuthProvider ([#791](https://github.com/supabase/supabase-flutter/issues/791)). ([09664281](https://github.com/supabase/supabase-flutter/commit/0966428189817d3f4ff3a9101ed2402a4fe2f001))

#### `supabase_flutter` - `v2.2.0`

 - **FEAT**(supabase_flutter): Update app_link to v3.5.0, to add Linux support for deep links ([#792](https://github.com/supabase/supabase-flutter/issues/792)). ([5ad7a674](https://github.com/supabase/supabase-flutter/commit/5ad7a674a22033ac0f792fba8ba3e7fed721190e))


## 2024-01-03

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.2.0`](#gotrue---v220)
 - [`postgrest` - `v2.1.0`](#postgrest---v210)
 - [`supabase_flutter` - `v2.1.0`](#supabase_flutter---v210)
 - [`supabase` - `v2.0.3`](#supabase---v203)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.0.3`

---

#### `gotrue` - `v2.2.0`

 - **FIX**(gotrue): Fix the issue where `verfiyOTP` emits `signIn` instead of `passwordRecovery` auth event. ([#774](https://github.com/supabase/supabase-flutter/issues/774)). ([fc426134](https://github.com/supabase/supabase-flutter/commit/fc426134fff8cb6ab34ea7e7633e29c90cafaa43))
 - **FEAT**(gotrue,supabase_flutter): Add identity linking and unlinking methods. ([#760](https://github.com/supabase/supabase-flutter/issues/760)). ([6c0c922d](https://github.com/supabase/supabase-flutter/commit/6c0c922df6097a6ef5a43b801fbd45900118bd7a))

#### `postgrest` - `v2.1.0`

 - **FIX**: Passing `null` to `not()` filter is now allowed ([#775](https://github.com/supabase/supabase-flutter/issues/775)). ([13f02286](https://github.com/supabase/supabase-flutter/commit/13f02286dc2d6fd1c1a30099bf540c436951f9a4))
 - **FEAT**(postgrest): Add `toJson()` method to `PostgrestException` to allow serialization ([#783](https://github.com/supabase/supabase-flutter/issues/783)). ([28c9819a](https://github.com/supabase/supabase-flutter/commit/28c9819a1af715d2711a896d6f9694a19dc24120))

#### `supabase_flutter` - `v2.1.0`

 - **FIX**: Update Provider to OAuthProvider in readme ([#778](https://github.com/supabase/supabase-flutter/issues/778)). ([0585ee96](https://github.com/supabase/supabase-flutter/commit/0585ee960c7dbd1b232fe84a169daf8b3f37170c))
 - **FEAT**(gotrue,supabase_flutter): Add identity linking and unlinking methods. ([#760](https://github.com/supabase/supabase-flutter/issues/760)). ([6c0c922d](https://github.com/supabase/supabase-flutter/commit/6c0c922df6097a6ef5a43b801fbd45900118bd7a))


## 2023-12-19

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`postgrest` - `v2.0.1`](#postgrest---v201)
 - [`supabase` - `v2.0.2`](#supabase---v202)
 - [`supabase_flutter` - `v2.0.2`](#supabase_flutter---v202)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.0.2`
 - `supabase_flutter` - `v2.0.2`

---

#### `postgrest` - `v2.0.1`

 - **FIX**: enable filtering and tranformation on count with head ([#768](https://github.com/supabase/supabase-flutter/issues/768)). ([d66aaab6](https://github.com/supabase/supabase-flutter/commit/d66aaab66e5b0d437da4f49b6cdc2168dacf5582))


## 2023-12-14

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.1.0`](#gotrue---v210)
 - [`supabase` - `v2.0.1`](#supabase---v201)
 - [`supabase_flutter` - `v2.0.1`](#supabase_flutter---v201)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.0.1`

---

#### `gotrue` - `v2.1.0`

 - **FEAT**: add getUser() method. ([62dcb8c6](https://github.com/supabase/supabase-flutter/commit/62dcb8c6d818e91559699c70befdfbdc63ad2d2f))

#### `supabase_flutter` - `v2.0.1`

 - **FIX**: fix(supabase_flutter): export signInWithOAuth() and generateRawNonce() ([#763](https://github.com/supabase/supabase-flutter/pull/763))

## 2023-12-13

### Changes

---

Packages with breaking changes:

 - [`functions_client` - `v2.0.0`](#functions_client---v200)
 - [`gotrue` - `v2.0.0`](#gotrue---v200)
 - [`postgrest` - `v2.0.0`](#postgrest---v200)
 - [`realtime_client` - `v2.0.0`](#realtime_client---v200)
 - [`storage_client` - `v2.0.0`](#storage_client---v200)
 - [`supabase` - `v2.0.0`](#supabase---v200)
 - [`supabase_flutter` - `v2.0.0`](#supabase_flutter---v200)
 - [`yet_another_json_isolate` - `v2.0.0`](#yet_another_json_isolate---v200)

Packages with other changes:

 - There are no other changes in this release.

Packages graduated to a stable release (see pre-releases prior to the stable version for changelog entries):

 - `functions_client` - `v2.0.0`
 - `gotrue` - `v2.0.0`
 - `postgrest` - `v2.0.0`
 - `realtime_client` - `v2.0.0`
 - `storage_client` - `v2.0.0`
 - `supabase` - `v2.0.0`
 - `supabase_flutter` - `v2.0.0`
 - `yet_another_json_isolate` - `v2.0.0`

---

#### `functions_client` - `v2.0.0`

#### `gotrue` - `v2.0.0`

#### `postgrest` - `v2.0.0`

#### `realtime_client` - `v2.0.0`

#### `storage_client` - `v2.0.0`

#### `supabase` - `v2.0.0`

#### `supabase_flutter` - `v2.0.0`

#### `yet_another_json_isolate` - `v2.0.0`


## 2023-12-05

### Changes

---

Packages with breaking changes:

 - [`realtime_client` - `v2.0.0-dev.3`](#realtime_client---v200-dev3)
 - [`postgrest` - `v2.0.0-dev.2`](#postgrest---v200-dev2)
 - [`supabase` - `v2.0.0-dev.4`](#supabase---v200-dev4)

Packages with other changes:

 - [`gotrue` - `v2.0.0-dev.2`](#gotrue---v200-dev2)
 - [`supabase_flutter` - `v2.0.0-dev.4`](#supabase_flutter---v200-dev4)

---

#### `gotrue` - `v2.0.0-dev.2`

 - **FIX**: PKCE flow not emitting password recovery event ([#744](https://github.com/supabase/supabase-flutter/issues/744)). ([65859bd2](https://github.com/supabase/supabase-flutter/commit/65859bd2676873c685397b4b37d2685bed18b5a1))
 - **FIX**: sign out on already used refresh token ([#740](https://github.com/supabase/supabase-flutter/issues/740)). ([72ffb9ee](https://github.com/supabase/supabase-flutter/commit/72ffb9ee1a1386fb7ab8085b68cd9bc6f6d72c78))
 - **FIX**(gotrue): signing in with pkce flow fires two `signedIn` auth event ([#734](https://github.com/supabase/supabase-flutter/issues/734)). ([6dee1660](https://github.com/supabase/supabase-flutter/commit/6dee1660024afcb926853ec77cd7da685dfa479b))
 - **FEAT**(gotrue): add Figma to  OAuth provider. ([#743](https://github.com/supabase/supabase-flutter/issues/743)). ([f5b72d47](https://github.com/supabase/supabase-flutter/commit/f5b72d47e7af4b62aa99f3e380557ef039b1e2d9))

#### `realtime_client` - `v2.0.0-dev.3`

- **BREAKING** **FEAT**(realtime_client): Introduce type safe realtime methods ([#725](https://github.com/supabase/supabase-flutter/pull/725)).
- **BREAKING** **FEAT**(realtime_client): Provide better typing for realtime presence. ([#747](https://github.com/supabase/supabase-flutter/pull/747)).

#### `supabase` - `v2.0.0-dev.4`

 - **FIX**: realtime ordering on double ([#741](https://github.com/supabase/supabase-flutter/issues/741)). ([f20faef7](https://github.com/supabase/supabase-flutter/commit/f20faef710e4e730590543ccd0a7bafd072be2ff))

#### `supabase_flutter` - `v2.0.0-dev.4`

 - **FIX**: PKCE flow not emitting password recovery event ([#744](https://github.com/supabase/supabase-flutter/issues/744)). ([65859bd2](https://github.com/supabase/supabase-flutter/commit/65859bd2676873c685397b4b37d2685bed18b5a1))
 - **FIX**: update sign in with Apple instruction on readme ([#746](https://github.com/supabase/supabase-flutter/issues/746)). ([a4897d06](https://github.com/supabase/supabase-flutter/commit/a4897d06684d38bb159721f8f308fcbde836095e))
 - **FIX**: use SharedPreferences on web ([#738](https://github.com/supabase/supabase-flutter/issues/738)). ([d0cc2015](https://github.com/supabase/supabase-flutter/commit/d0cc20153f23004f1ef2f821b0e9c6d9189f6b03))
 - **FIX**(supabase_flutter): session migration from hive to sharedPreferences now works properly ([#731](https://github.com/supabase/supabase-flutter/issues/731)). ([c81cf07f](https://github.com/supabase/supabase-flutter/commit/c81cf07f75be13916b8b90ccc1ded20f1ad4aec9))


## 2023-11-23

### Changes

---

Packages with breaking changes:

 - [`realtime_client` - `v2.0.0-dev.2`](#realtime_client---v200-dev2)

Packages with other changes:

 - [`postgrest` - `v2.0.0-dev.1`](#postgrest---v200-dev1)
 - [`supabase` - `v2.0.0-dev.3`](#supabase---v200-dev3)
 - [`supabase_flutter` - `v2.0.0-dev.3`](#supabase_flutter---v200-dev3)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

 - `supabase` - `v2.0.0-dev.3`
 - `supabase_flutter` - `v2.0.0-dev.3`

---

#### `postgrest` - `v2.0.0-dev.1`

 - **FIX**: issue where `.range()` not respecting the offset given. ([#722](https://github.com/supabase/supabase-flutter/issues/722)). ([e3541a46](https://github.com/supabase/supabase-flutter/commit/e3541a46d026e069122634b7a6e84be5b9f1deaf))
 - **FEAT**: adds geojson support for working with the PostGIS extension ([#721](https://github.com/supabase/supabase-flutter/issues/721)). ([60a25153](https://github.com/supabase/supabase-flutter/commit/60a2515391ab0c5abb205888dfa25a1ed744814e))
 - **FEAT**: adds `.explain()` for debugging performance issues on Supabase client generated queries.  ([#719](https://github.com/supabase/supabase-flutter/issues/719)). ([f6e41578](https://github.com/supabase/supabase-flutter/commit/f6e41578895ce31542120bd6c937014e17c4e72d))

#### `realtime_client` - `v2.0.0-dev.2`

- **BREAKING** **REFACTOR**(realtime_client): make channel methods private and add @internal label ([#724](https://github.com/supabase/supabase-flutter/pull/724)).


## 2023-11-13

### Changes

---

- There are no breaking changes in this release.

Packages with other changes:

 - [`gotrue` - `v2.0.0-dev.1`](#gotrue---v200-dev1)
 - [`supabase_flutter` - `v2.0.0-dev.2`](#supabase_flutter---v200-dev2)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase` - `v2.0.0-dev.2`

---

#### `gotrue` - `v2.0.0-dev.1`

 - **FIX**(gotrue): allow empty session response for verifyOtp method ([#680](https://github.com/supabase/supabase-flutter/issues/680)). ([dc6146dc](https://github.com/supabase/supabase-flutter/commit/dc6146dc81e7daa80daacc7e4c4562b033a1b5e8))

#### `supabase_flutter` - `v2.0.0-dev.2`

 - **FIX**(supabase_flutter): The session is not restored when the application is started. ([#702](https://github.com/supabase/supabase-flutter/issues/702)). ([e1cc576c](https://github.com/supabase/supabase-flutter/commit/e1cc576c53d4f7f84f866e98a03222c1e85c5376))

## 2023-11-08

### Changes

---

Packages with breaking changes:

 - There are no breaking changes in this release.

Packages with other changes:

 - [`supabase_flutter` - `v1.10.25`](#supabase_flutter---v11025)

---

#### `supabase_flutter` - `v1.10.25`

 - Update native Google sign-in instructions on README

## 2023-10-30

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`gotrue` - `v1.12.6`](#gotrue---v1126)
- [`supabase` - `v1.11.11`](#supabase---v11111)
- [`supabase_flutter` - `v1.10.24`](#supabase_flutter---v11024)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase` - `v1.11.11`
- `supabase_flutter` - `v1.10.24`

---

#### `gotrue` - `v1.12.6`

- **FIX**(gotrue): allow empty session response for verifyOtp method ([#680](https://github.com/supabase/supabase-flutter/issues/680)). ([dc6146dc](https://github.com/supabase/supabase-flutter/commit/dc6146dc81e7daa80daacc7e4c4562b033a1b5e8))

## 2023-10-23

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`realtime_client` - `v2.0.0-dev.1`](#realtime_client---v200-dev1)
- [`supabase` - `v2.0.0-dev.1`](#supabase---v200-dev1)
- [`supabase_flutter` - `v2.0.0-dev.1`](#supabase_flutter---v200-dev1)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase` - `v2.0.0-dev.1`
- `supabase_flutter` - `v2.0.0-dev.1`

---

#### `realtime_client` - `v2.0.0-dev.1`

- fix: a bug that prevents SupabaseClient to be used in Dart Edge

## 2023-10-23

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`gotrue` - `v1.12.5`](#gotrue---v1125)
- [`postgrest` - `v1.5.2`](#postgrest---v152)
- [`realtime_client` - `v1.4.0`](#realtime_client---v140)
- [`storage_client` - `v1.5.4`](#storage_client---v154)
- [`supabase` - `v1.11.10`](#supabase---v11110)
- [`supabase_flutter` - `v1.10.23`](#supabase_flutter---v11023)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase_flutter` - `v1.10.23`

---

#### `gotrue` - `v1.12.5`

- **FIX**(gotrue): remove import of dart:io from gotrue_client.dart ([#659](https://github.com/supabase/supabase-flutter/issues/659)). ([7280b490](https://github.com/supabase/supabase-flutter/commit/7280b490f10a8de5c69509c5242aff98e348c162))
- **FIX**: compile with webdev ([#653](https://github.com/supabase/supabase-flutter/issues/653)). ([23242287](https://github.com/supabase/supabase-flutter/commit/232422874df7f09fcf76ab5879822741a7272245))
- **FIX**(gotrue,supabase): allow refreshSession after exception ([#633](https://github.com/supabase/supabase-flutter/issues/633)). ([8853155f](https://github.com/supabase/supabase-flutter/commit/8853155fdaaec984818323b35718cb1c4c3ede4c))

#### `postgrest` - `v1.5.2`

- **FIX**: don't try to decode an empty body ([#631](https://github.com/supabase/supabase-flutter/issues/631)). ([ec13c88f](https://github.com/supabase/supabase-flutter/commit/ec13c88f78f116d41c06a8f97e49a13d78b90172))

#### `realtime_client` - `v1.4.0`

- **FIX**: make Supabase client work in Dart Edge again ([#675](https://github.com/supabase/supabase-flutter/issues/675)). ([53530f22](https://github.com/supabase/supabase-flutter/commit/53530f222b1430debf40d0beb95f75f279d1830f))
- **FIX**: Remove error parameter on `_triggerChanError` ([#637](https://github.com/supabase/supabase-flutter/issues/637)). ([c4291c97](https://github.com/supabase/supabase-flutter/commit/c4291c97c87342cbd84795297c046b7ababef5ac))
- **FEAT**: send messages via broadcast endpoint ([#654](https://github.com/supabase/supabase-flutter/issues/654)). ([2ff950d7](https://github.com/supabase/supabase-flutter/commit/2ff950d7b228fd377ba0da2c45f4803d90b3368d))

#### `storage_client` - `v1.5.4`

- **FIX**: compile with webdev ([#653](https://github.com/supabase/supabase-flutter/issues/653)). ([23242287](https://github.com/supabase/supabase-flutter/commit/232422874df7f09fcf76ab5879822741a7272245))

#### `supabase` - `v1.11.10`

- **FIX**: make Supabase client work in Dart Edge again ([#675](https://github.com/supabase/supabase-flutter/issues/675)). ([53530f22](https://github.com/supabase/supabase-flutter/commit/53530f222b1430debf40d0beb95f75f279d1830f))
- **FIX**(gotrue,supabase): allow refreshSession after exception ([#633](https://github.com/supabase/supabase-flutter/issues/633)). ([8853155f](https://github.com/supabase/supabase-flutter/commit/8853155fdaaec984818323b35718cb1c4c3ede4c))

## 2023-10-18

### Changes

---

Packages with breaking changes:

- [`functions_client` - `v2.0.0-dev.0`](#functions_client---v200-dev0)
- [`gotrue` - `v2.0.0-dev.0`](#gotrue---v200-dev0)
- [`postgrest` - `v2.0.0-dev.0`](#postgrest---v200-dev0)
- [`realtime_client` - `v2.0.0-dev.0`](#realtime_client---v200-dev0)
- [`storage_client` - `v2.0.0-dev.0`](#storage_client---v200-dev0)
- [`supabase` - `v2.0.0-dev.0`](#supabase---v200-dev0)
- [`supabase_flutter` - `v2.0.0-dev.0`](#supabase_flutter---v200-dev0)
- [`yet_another_json_isolate` - `v2.0.0-dev.0`](#yet_another_json_isolate---v200-dev0)

Packages with other changes:

- There are no other changes in this release.

---

#### `functions_client` - `v2.0.0-dev.0`

- **FIX**(functions_client): use header for response parsing ([#616](https://github.com/supabase/supabase-flutter/issues/616)). ([e413acbb](https://github.com/supabase/supabase-flutter/commit/e413acbb6fc424ae419c569a47a023c41aa34b45))
- **BREAKING** **REFACTOR**: use Dart 3 ([#598](https://github.com/supabase/supabase-flutter/issues/598)). ([02c4071a](https://github.com/supabase/supabase-flutter/commit/02c4071aaf2792d365792eed18ec65d09af4c247))
- **BREAKING** **FIX**: throw exception on non 2xx status ([#629](https://github.com/supabase/supabase-flutter/issues/629)). ([db5ec824](https://github.com/supabase/supabase-flutter/commit/db5ec824c625f7ba24bceccdb5b0de452ce45dca))
- **BREAKING** **FEAT**: use Object? instead of dynamic ([#606](https://github.com/supabase/supabase-flutter/issues/606)). ([0c6caa00](https://github.com/supabase/supabase-flutter/commit/0c6caa00912bc73fc220110bdd9f3d69aaecb3ac))

#### `gotrue` - `v2.0.0-dev.0`

- **FIX**: token refresh doesn't block on ClientException ([#660](https://github.com/supabase/supabase-flutter/issues/660)). ([a5ef8b71](https://github.com/supabase/supabase-flutter/commit/a5ef8b718edcb2e5e19ba8f99d899a17adaa368b))
- **FIX**(gotrue,supabase): allow refreshSession after exception ([#633](https://github.com/supabase/supabase-flutter/issues/633)). ([8853155f](https://github.com/supabase/supabase-flutter/commit/8853155fdaaec984818323b35718cb1c4c3ede4c))
- **FEAT**(supabase_flutter): use SharedPreferences for access token ([#608](https://github.com/supabase/supabase-flutter/issues/608)). ([9d72a59d](https://github.com/supabase/supabase-flutter/commit/9d72a59d90434fa30dd3fe1b5f2cea42701eef2d))
- **BREAKING** **REFACTOR**: many auth breaking changes ([#636](https://github.com/supabase/supabase-flutter/issues/636)). ([7782a587](https://github.com/supabase/supabase-flutter/commit/7782a58768e2e05b15510566dd171eac75331ac1))
- **BREAKING** **REFACTOR**: use Dart 3 ([#598](https://github.com/supabase/supabase-flutter/issues/598)). ([02c4071a](https://github.com/supabase/supabase-flutter/commit/02c4071aaf2792d365792eed18ec65d09af4c247))

#### `postgrest` - `v2.0.0-dev.0`

- **FIX**: don't try to decode an empty body ([#631](https://github.com/supabase/supabase-flutter/issues/631)). ([ec13c88f](https://github.com/supabase/supabase-flutter/commit/ec13c88f78f116d41c06a8f97e49a13d78b90172))
- **FEAT**(postgrest): immutability ([#600](https://github.com/supabase/supabase-flutter/issues/600)). ([95256697](https://github.com/supabase/supabase-flutter/commit/952566979dfae1e76ff9bac08354a729c0bd9514))
- **DOCS**: update readme to v2 ([#647](https://github.com/supabase/supabase-flutter/issues/647)). ([514cefb4](https://github.com/supabase/supabase-flutter/commit/514cefb40afe65da17de6f54d7884e1a897aa22b))
- **BREAKING** **REFACTOR**: rename is* and in* to isFilter and inFilter ([#646](https://github.com/supabase/supabase-flutter/issues/646)). ([1227394e](https://github.com/supabase/supabase-flutter/commit/1227394ed41913907d10bcafe59e3dbcea62e9e4))
- **BREAKING** **REFACTOR**: many auth breaking changes ([#636](https://github.com/supabase/supabase-flutter/issues/636)). ([7782a587](https://github.com/supabase/supabase-flutter/commit/7782a58768e2e05b15510566dd171eac75331ac1))
- **BREAKING** **REFACTOR**: use Dart 3 ([#598](https://github.com/supabase/supabase-flutter/issues/598)). ([02c4071a](https://github.com/supabase/supabase-flutter/commit/02c4071aaf2792d365792eed18ec65d09af4c247))
- **BREAKING** **FEAT**(postgrest): stronger type system for query building ([#624](https://github.com/supabase/supabase-flutter/issues/624)). ([951ce89e](https://github.com/supabase/supabase-flutter/commit/951ce89eced66afe88b6c406226823e1f7ced58e))
- **BREAKING** **FEAT**: use Object? instead of dynamic ([#606](https://github.com/supabase/supabase-flutter/issues/606)). ([0c6caa00](https://github.com/supabase/supabase-flutter/commit/0c6caa00912bc73fc220110bdd9f3d69aaecb3ac))

#### `realtime_client` - `v2.0.0-dev.0`

- **FIX**: Remove error parameter on `_triggerChanError` ([#637](https://github.com/supabase/supabase-flutter/issues/637)). ([c4291c97](https://github.com/supabase/supabase-flutter/commit/c4291c97c87342cbd84795297c046b7ababef5ac))
- **BREAKING** **REFACTOR**: use Dart 3 ([#598](https://github.com/supabase/supabase-flutter/issues/598)). ([02c4071a](https://github.com/supabase/supabase-flutter/commit/02c4071aaf2792d365792eed18ec65d09af4c247))

#### `storage_client` - `v2.0.0-dev.0`

- **BREAKING** **REFACTOR**: use Dart 3 ([#598](https://github.com/supabase/supabase-flutter/issues/598)). ([02c4071a](https://github.com/supabase/supabase-flutter/commit/02c4071aaf2792d365792eed18ec65d09af4c247))

#### `supabase` - `v2.0.0-dev.0`

- **FIX**: stream with a different schema ([#661](https://github.com/supabase/supabase-flutter/issues/661)). ([c8fc2482](https://github.com/supabase/supabase-flutter/commit/c8fc24828d4f36fed64453a53d1bb5b4ff918d32))
- **FIX**(gotrue,supabase): allow refreshSession after exception ([#633](https://github.com/supabase/supabase-flutter/issues/633)). ([8853155f](https://github.com/supabase/supabase-flutter/commit/8853155fdaaec984818323b35718cb1c4c3ede4c))
- **FEAT**(supabase_flutter): use SharedPreferences for access token ([#608](https://github.com/supabase/supabase-flutter/issues/608)). ([9d72a59d](https://github.com/supabase/supabase-flutter/commit/9d72a59d90434fa30dd3fe1b5f2cea42701eef2d))
- **FEAT**(postgrest): immutability ([#600](https://github.com/supabase/supabase-flutter/issues/600)). ([95256697](https://github.com/supabase/supabase-flutter/commit/952566979dfae1e76ff9bac08354a729c0bd9514))
- **DOCS**: update readme to v2 ([#647](https://github.com/supabase/supabase-flutter/issues/647)). ([514cefb4](https://github.com/supabase/supabase-flutter/commit/514cefb40afe65da17de6f54d7884e1a897aa22b))
- **BREAKING** **REFACTOR**: rename is* and in* to isFilter and inFilter ([#646](https://github.com/supabase/supabase-flutter/issues/646)). ([1227394e](https://github.com/supabase/supabase-flutter/commit/1227394ed41913907d10bcafe59e3dbcea62e9e4))
- **BREAKING** **REFACTOR**: create package specific configs ([#640](https://github.com/supabase/supabase-flutter/issues/640)). ([53cd3e09](https://github.com/supabase/supabase-flutter/commit/53cd3e0994d09c9818ab1aeac165522e5d80f04b))
- **BREAKING** **REFACTOR**: many auth breaking changes ([#636](https://github.com/supabase/supabase-flutter/issues/636)). ([7782a587](https://github.com/supabase/supabase-flutter/commit/7782a58768e2e05b15510566dd171eac75331ac1))
- **BREAKING** **REFACTOR**: use Dart 3 ([#598](https://github.com/supabase/supabase-flutter/issues/598)). ([02c4071a](https://github.com/supabase/supabase-flutter/commit/02c4071aaf2792d365792eed18ec65d09af4c247))
- **BREAKING** **FIX**(supabase): make Supabase credentials private in `SupabaseClient` ([#649](https://github.com/supabase/supabase-flutter/issues/649)). ([fa341bfe](https://github.com/supabase/supabase-flutter/commit/fa341bfee883526a994bd61893aaba19bd521496))
- **BREAKING** **FEAT**(postgrest): stronger type system for query building ([#624](https://github.com/supabase/supabase-flutter/issues/624)). ([951ce89e](https://github.com/supabase/supabase-flutter/commit/951ce89eced66afe88b6c406226823e1f7ced58e))
- **BREAKING** **FEAT**: use Object? instead of dynamic ([#606](https://github.com/supabase/supabase-flutter/issues/606)). ([0c6caa00](https://github.com/supabase/supabase-flutter/commit/0c6caa00912bc73fc220110bdd9f3d69aaecb3ac))

#### `supabase_flutter` - `v2.0.0-dev.0`

- **FEAT**(supabase_flutter): use SharedPreferences for access token ([#608](https://github.com/supabase/supabase-flutter/issues/608)). ([9d72a59d](https://github.com/supabase/supabase-flutter/commit/9d72a59d90434fa30dd3fe1b5f2cea42701eef2d))
- **DOCS**: update readme to v2 ([#647](https://github.com/supabase/supabase-flutter/issues/647)). ([514cefb4](https://github.com/supabase/supabase-flutter/commit/514cefb40afe65da17de6f54d7884e1a897aa22b))
- **BREAKING** **REFACTOR**: remove `signInWithApple` method and make `generateRawNonce` public ([#650](https://github.com/supabase/supabase-flutter/issues/650)). ([2f9fe41f](https://github.com/supabase/supabase-flutter/commit/2f9fe41fd71464e6345470097ac4e61cd367fa83))
- **BREAKING** **REFACTOR**: create package specific configs ([#640](https://github.com/supabase/supabase-flutter/issues/640)). ([53cd3e09](https://github.com/supabase/supabase-flutter/commit/53cd3e0994d09c9818ab1aeac165522e5d80f04b))
- **BREAKING** **REFACTOR**: many auth breaking changes ([#636](https://github.com/supabase/supabase-flutter/issues/636)). ([7782a587](https://github.com/supabase/supabase-flutter/commit/7782a58768e2e05b15510566dd171eac75331ac1))
- **BREAKING** **REFACTOR**: use Dart 3 ([#598](https://github.com/supabase/supabase-flutter/issues/598)). ([02c4071a](https://github.com/supabase/supabase-flutter/commit/02c4071aaf2792d365792eed18ec65d09af4c247))

#### `yet_another_json_isolate` - `v2.0.0-dev.0`

- **BREAKING** **REFACTOR**: use Dart 3 ([#598](https://github.com/supabase/supabase-flutter/issues/598)). ([02c4071a](https://github.com/supabase/supabase-flutter/commit/02c4071aaf2792d365792eed18ec65d09af4c247))

## 2023-10-09

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`gotrue` - `v1.12.4`](#gotrue---v1124)
- [`supabase` - `v1.11.9`](#supabase---v1119)
- [`supabase_flutter` - `v1.10.22`](#supabase_flutter---v11022)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase` - `v1.11.9`
- `supabase_flutter` - `v1.10.22`

---

#### `gotrue` - `v1.12.4`

- **FIX**(gotrue): remove import of dart:io from gotrue_client.dart ([#659](https://github.com/supabase/supabase-flutter/issues/659)). ([7280b490](https://github.com/supabase/supabase-flutter/commit/7280b490f10a8de5c69509c5242aff98e348c162))

## 2023-10-05

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`gotrue` - `v1.12.3`](#gotrue---v1123)
- [`storage_client` - `v1.5.3`](#storage_client---v153)
- [`supabase` - `v1.11.8`](#supabase---v1118)
- [`supabase_flutter` - `v1.10.21`](#supabase_flutter---v11021)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase` - `v1.11.8`
- `supabase_flutter` - `v1.10.21`

---

#### `gotrue` - `v1.12.3`

- **FIX**: compile with webdev ([#653](https://github.com/supabase/supabase-flutter/issues/653)). ([23242287](https://github.com/supabase/supabase-flutter/commit/232422874df7f09fcf76ab5879822741a7272245))

#### `storage_client` - `v1.5.3`

- **FIX**: compile with webdev ([#653](https://github.com/supabase/supabase-flutter/issues/653)). ([23242287](https://github.com/supabase/supabase-flutter/commit/232422874df7f09fcf76ab5879822741a7272245))

## 2023-10-05

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`realtime_client` - `v1.3.0`](#realtime_client---v130)
- [`supabase` - `v1.11.7`](#supabase---v1117)
- [`supabase_flutter` - `v1.10.20`](#supabase_flutter---v11020)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase` - `v1.11.7`
- `supabase_flutter` - `v1.10.20`

---

#### `realtime_client` - `v1.3.0`

- **FEAT**: send messages via broadcast endpoint ([#654](https://github.com/supabase/supabase-flutter/issues/654)). ([2ff950d7](https://github.com/supabase/supabase-flutter/commit/2ff950d7b228fd377ba0da2c45f4803d90b3368d))

## 2023-09-25

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`realtime_client` - `v1.2.3`](#realtime_client---v123)
- [`supabase` - `v1.11.6`](#supabase---v1116)
- [`supabase_flutter` - `v1.10.19`](#supabase_flutter---v11019)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase` - `v1.11.6`
- `supabase_flutter` - `v1.10.19`

---

#### `realtime_client` - `v1.2.3`

- **FIX**: Remove error parameter on `_triggerChanError` ([#637](https://github.com/supabase/supabase-flutter/issues/637)). ([c4291c97](https://github.com/supabase/supabase-flutter/commit/c4291c97c87342cbd84795297c046b7ababef5ac))

## 2023-09-19

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`gotrue` - `v1.12.2`](#gotrue---v1122)
- [`postgrest` - `v1.5.1`](#postgrest---v151)
- [`supabase` - `v1.11.5`](#supabase---v1115)
- [`supabase_flutter` - `v1.10.18`](#supabase_flutter---v11018)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase_flutter` - `v1.10.18`

---

#### `gotrue` - `v1.12.2`

- **FIX**(gotrue,supabase): allow refreshSession after exception ([#633](https://github.com/supabase/supabase-flutter/issues/633)). ([8853155f](https://github.com/supabase/supabase-flutter/commit/8853155fdaaec984818323b35718cb1c4c3ede4c))

#### `postgrest` - `v1.5.1`

- **FIX**: don't try to decode an empty body ([#631](https://github.com/supabase/supabase-flutter/issues/631)). ([ec13c88f](https://github.com/supabase/supabase-flutter/commit/ec13c88f78f116d41c06a8f97e49a13d78b90172))

#### `supabase` - `v1.11.5`

- **FIX**(gotrue,supabase): allow refreshSession after exception ([#633](https://github.com/supabase/supabase-flutter/issues/633)). ([8853155f](https://github.com/supabase/supabase-flutter/commit/8853155fdaaec984818323b35718cb1c4c3ede4c))

## 2023-09-10

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`realtime_client` - `v1.2.2`](#realtime_client---v122)
- [`supabase` - `v1.11.4`](#supabase---v1114)
- [`supabase_flutter` - `v1.10.17`](#supabase_flutter---v11017)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase` - `v1.11.4`
- `supabase_flutter` - `v1.10.17`

---

#### `realtime_client` - `v1.2.2`

- **FIX**(realtime_client): No exception is thrown when connection is closed. ([#620](https://github.com/supabase/supabase-flutter/issues/620)). ([64b8b968](https://github.com/supabase/supabase-flutter/commit/64b8b9689d089c056e1f1665df749aa21b893aad))

## 2023-09-05

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`gotrue` - `v1.12.1`](#gotrue---v1121)
- [`supabase` - `v1.11.3`](#supabase---v1113)
- [`supabase_flutter` - `v1.10.16`](#supabase_flutter---v11016)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase` - `v1.11.3`
- `supabase_flutter` - `v1.10.16`

---

#### `gotrue` - `v1.12.1`

- **FIX**(gotrue): export everything in constants.dart and hide what we want to hide instead of using show ([#617](https://github.com/supabase/supabase-flutter/issues/617)). ([24df174f](https://github.com/supabase/supabase-flutter/commit/24df174fb952a824692f33cb714e4f913c5866f5))

## 2023-09-04

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`gotrue` - `v1.12.0`](#gotrue---v1120)
- [`storage_client` - `v1.5.2`](#storage_client---v152)
- [`supabase` - `v1.11.2`](#supabase---v1112)
- [`supabase_flutter` - `v1.10.15`](#supabase_flutter---v11015)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase` - `v1.11.2`
- `supabase_flutter` - `v1.10.15`

---

#### `gotrue` - `v1.12.0`

- **FEAT**(gotrue): add WhatsApp support for OTP login ([#613](https://github.com/supabase/supabase-flutter/issues/613)). ([40da5be2](https://github.com/supabase/supabase-flutter/commit/40da5be2d8c883f591b71493749367c1e9de4d43))

#### `storage_client` - `v1.5.2`

- **FIX**(storage_client): prevent the SDK from throwing when null path was returned from calling `createSignedUrls()` ([#599](https://github.com/supabase/supabase-flutter/issues/599)). ([e25a70d6](https://github.com/supabase/supabase-flutter/commit/e25a70d67aeaa8844a0a8dca8385a3637b4ffd42))

## 2023-08-22

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`realtime_client` - `v1.2.1`](#realtime_client---v121)
- [`supabase` - `v1.11.1`](#supabase---v1111)
- [`supabase_flutter` - `v1.10.14`](#supabase_flutter---v11014)

---

#### `realtime_client` - `v1.2.1`

- **FIX**(realtime_client,supabase): pass apikey as the initial access token for realtime client ([#596](https://github.com/supabase/supabase-flutter/issues/596)). ([af8e368b](https://github.com/supabase/supabase-flutter/commit/af8e368bdb0b2a07f9cf9806c854456f8e9d198e))

#### `supabase` - `v1.11.1`

- **FIX**(realtime_client,supabase): pass apikey as the initial access token for realtime client ([#596](https://github.com/supabase/supabase-flutter/issues/596)). ([af8e368b](https://github.com/supabase/supabase-flutter/commit/af8e368bdb0b2a07f9cf9806c854456f8e9d198e))

#### `supabase_flutter` - `v1.10.14`

- **FIX**(realtime_client,supabase): pass apikey as the initial access token for realtime client ([#596](https://github.com/supabase/supabase-flutter/issues/596)). ([af8e368b](https://github.com/supabase/supabase-flutter/commit/af8e368bdb0b2a07f9cf9806c854456f8e9d198e))

## 2023-08-15

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`realtime_client` - `v1.2.0`](#realtime_client---v120)
- [`supabase` - `v1.11.0`](#supabase---v1110)
- [`supabase_flutter` - `v1.10.13`](#supabase_flutter---v11013)

---

#### `realtime_client` - `v1.2.0`

- **FEAT**: add `logLevel` parameter to `RealtimeClientOptions` ([#592](https://github.com/supabase/supabase-flutter/issues/592)). ([76e9fc20](https://github.com/supabase/supabase-flutter/commit/76e9fc2067cc36e67c7bbaaed1fcad6281426f82))

#### `supabase` - `v1.11.0`

- **FEAT**: add `logLevel` parameter to `RealtimeClientOptions` ([#592](https://github.com/supabase/supabase-flutter/issues/592)). ([76e9fc20](https://github.com/supabase/supabase-flutter/commit/76e9fc2067cc36e67c7bbaaed1fcad6281426f82))

#### `supabase_flutter` - `v1.10.13`

- **FIX**(supabase_flutter): update readme.md on the notes about broadcast ([#589](https://github.com/supabase/supabase-flutter/issues/589)). ([d0f4e2dd](https://github.com/supabase/supabase-flutter/commit/d0f4e2dd8e6b6eeb550c164cf19cb2c8a6cb50ba))

## 2023-08-09

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`postgrest` - `v1.5.0`](#postgrest---v150)
- [`supabase` - `v1.10.0`](#supabase---v1100)
- [`supabase_flutter` - `v1.10.12`](#supabase_flutter---v11012)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase_flutter` - `v1.10.12`

---

#### `postgrest` - `v1.5.0`

- **FEAT**(postgrest,supabase): add `useSchema()` method for making rest API calls on custom schema. ([#525](https://github.com/supabase/supabase-flutter/issues/525)). ([40a0f090](https://github.com/supabase/supabase-flutter/commit/40a0f09078bface9cb51cb0f7fe7bd6e1032b99b))

#### `supabase` - `v1.10.0`

- **FEAT**(postgrest,supabase): add `useSchema()` method for making rest API calls on custom schema. ([#525](https://github.com/supabase/supabase-flutter/issues/525)). ([40a0f090](https://github.com/supabase/supabase-flutter/commit/40a0f09078bface9cb51cb0f7fe7bd6e1032b99b))

## 2023-08-01

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`gotrue` - `v1.11.2`](#gotrue---v1112)
- [`realtime_client` - `v1.1.3`](#realtime_client---v113)
- [`supabase` - `v1.9.9`](#supabase---v199)
- [`supabase_flutter` - `v1.10.11`](#supabase_flutter---v11011)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase` - `v1.9.9`
- `supabase_flutter` - `v1.10.11`

---

#### `gotrue` - `v1.11.2`

- **FIX**(gotrue): export SignOutScope ([#576](https://github.com/supabase/supabase-flutter/issues/576)). ([2bd6e459](https://github.com/supabase/supabase-flutter/commit/2bd6e4599dc3ebb11ffb0deaef19095574d4b93d))

#### `realtime_client` - `v1.1.3`

- **FIX**: Add join_ref, comment docs and @internal annotations. ([#570](https://github.com/supabase/supabase-flutter/issues/570)). ([a28de337](https://github.com/supabase/supabase-flutter/commit/a28de3377cd5dcd1e176ffbe7de68bf23cd50cfd))

## 2023-07-25

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`gotrue` - `v1.11.1`](#gotrue---v1111)
- [`postgrest` - `v1.4.0`](#postgrest---v140)
- [`realtime_client` - `v1.1.2`](#realtime_client---v112)
- [`supabase` - `v1.9.8`](#supabase---v198)
- [`supabase_flutter` - `v1.10.10`](#supabase_flutter---v11010)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase_flutter` - `v1.10.10`

---

#### `gotrue` - `v1.11.1`

- **FIX**(supabase): get jwt on http call ([#540](https://github.com/supabase/supabase-flutter/issues/540)). ([e044d3ca](https://github.com/supabase/supabase-flutter/commit/e044d3caa2a0085804b7b4f39b050d25ab949083))
- **FIX**(gotrue): remove OtpType deprecation and add assertion to check type for resend method ([#567](https://github.com/supabase/supabase-flutter/issues/567)). ([d4509de3](https://github.com/supabase/supabase-flutter/commit/d4509de3065c611920b1b2a59d83b04b1727416d))

#### `postgrest` - `v1.4.0`

- **FIX**: `maybeSingle` no longer logs error on Postgrest API ([#564](https://github.com/supabase/supabase-flutter/issues/564)). ([f6854e1d](https://github.com/supabase/supabase-flutter/commit/f6854e1d73cee7d0352f8c05697dde8ad94441f3))
- **FEAT**(postgrest): updates for postgREST 11 ([#550](https://github.com/supabase/supabase-flutter/issues/550)). ([64d8eb59](https://github.com/supabase/supabase-flutter/commit/64d8eb592578fe5e62840dd01396459a7d5096c6))

#### `realtime_client` - `v1.1.2`

- **FIX**(realtime_client): correct channel error data ([#566](https://github.com/supabase/supabase-flutter/issues/566)). ([7fbd94c6](https://github.com/supabase/supabase-flutter/commit/7fbd94c6282bdae50f28b8277d56db23ec49aa58))
- **FIX**(realtime): use access token from headers ([#558](https://github.com/supabase/supabase-flutter/issues/558)). ([b46bf0f0](https://github.com/supabase/supabase-flutter/commit/b46bf0f0254176ded35345f7144641c7ba327b9e))

#### `supabase` - `v1.9.8`

- **FIX**(supabase): get jwt on http call ([#540](https://github.com/supabase/supabase-flutter/issues/540)). ([e044d3ca](https://github.com/supabase/supabase-flutter/commit/e044d3caa2a0085804b7b4f39b050d25ab949083))

## 2023-07-13

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`supabase_flutter` - `v1.10.9`](#supabase_flutter---v1109)

---

#### `supabase_flutter` - `v1.10.9`

- **FIX**(supabase_flutter): update sign_in_with_apple version constraints to allow v5.0.0 ([#548](https://github.com/supabase/supabase-flutter/issues/548)). ([bc977431](https://github.com/supabase/supabase-flutter/commit/bc9774319a578c96d43eea121b7dca319d63a749))

## 2023-07-12

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`gotrue` - `v1.11.0`](#gotrue---v1110)
- [`postgrest` - `v1.3.3`](#postgrest---v133)
- [`supabase_flutter` - `v1.10.8`](#supabase_flutter---v1108)
- [`supabase` - `v1.9.7`](#supabase---v197)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase` - `v1.9.7`

---

#### `gotrue` - `v1.11.0`

- **FEAT**(gotrue): add reauthenticate and resend method ([#517](https://github.com/supabase/supabase-flutter/issues/517)). ([35a924b9](https://github.com/supabase/supabase-flutter/commit/35a924b9d131230102f105247ec6d4aa2aff2ddc))

#### `postgrest` - `v1.3.3`

- **FIX**(postgrest): update docs to mention views ([#543](https://github.com/supabase/supabase-flutter/issues/543)). ([22eb68f2](https://github.com/supabase/supabase-flutter/commit/22eb68f2b0b1b59ea955bd7394cd63de95cee1c6))

#### `supabase_flutter` - `v1.10.8`

- **FIX**: update the google auth setup instruction to use reversed client ID ([#542](https://github.com/supabase/supabase-flutter/issues/542)). ([fa52378a](https://github.com/supabase/supabase-flutter/commit/fa52378aadc7ad23c422b1c5b515743b814bea7d))

## 2023-07-05

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`gotrue` - `v1.10.0`](#gotrue---v1100)
- [`supabase_flutter` - `v1.10.7`](#supabase_flutter---v1107)
- [`supabase` - `v1.9.6`](#supabase---v196)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase` - `v1.9.6`

---

#### `gotrue` - `v1.10.0`

- **REFACTOR**(gotrue): add email otptype ([#534](https://github.com/supabase/supabase-flutter/issues/534)). ([b5fe3d32](https://github.com/supabase/supabase-flutter/commit/b5fe3d326d692b9ee4a8fd43fd21e1f25ef32505))
- **FIX**(gotrue): add pkce to signup ([#533](https://github.com/supabase/supabase-flutter/issues/533)). ([5b3308a4](https://github.com/supabase/supabase-flutter/commit/5b3308a45fefd24f5a8181e45cd6cc948dca32db))
- **FEAT**(gotrue): add scope to signOut ([#530](https://github.com/supabase/supabase-flutter/issues/530)). ([94a1cceb](https://github.com/supabase/supabase-flutter/commit/94a1cceb99614cfe84fd3cb8d921ff470e18f43d))

#### `supabase_flutter` - `v1.10.7`

- **FIX**(supabase_flutter): update README.md with additional imports and code to enable Google sign in ([#531](https://github.com/supabase/supabase-flutter/issues/531)). ([de2628fa](https://github.com/supabase/supabase-flutter/commit/de2628fa9d6b6e99871a9dcc7dfc4d4a08182dcb))

## 2023-06-28

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`supabase_flutter` - `v1.10.6`](#supabase_flutter---v1106)

---

#### `supabase_flutter` - `v1.10.6`

- update README.md to include native auth instructions

## 2023-06-27

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`gotrue` - `v1.9.0`](#gotrue---v190)
- [`supabase` - `v1.9.5`](#supabase---v195)
- [`supabase_flutter` - `v1.10.5`](#supabase_flutter---v1105)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase` - `v1.9.5`
- `supabase_flutter` - `v1.10.5`

---

#### `gotrue` - `v1.9.0`

- **FEAT**(gotrue): add accessToken to `signInWithIdToken` method ([#520](https://github.com/supabase/supabase-flutter/issues/520)). ([4dcd5968](https://github.com/supabase/supabase-flutter/commit/4dcd5968bc57e711d6296377fe3374aea27bf3fc))

## 2023-06-19

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`gotrue` - `v1.8.4`](#gotrue---v184)
- [`supabase` - `v1.9.4`](#supabase---v194)
- [`supabase_flutter` - `v1.10.4`](#supabase_flutter---v1104)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase` - `v1.9.4`
- `supabase_flutter` - `v1.10.4`

---

#### `gotrue` - `v1.8.4`

- **FIX**(gotrue): Add missing members on `User` json serialization ([#512](https://github.com/supabase/supabase-flutter/issues/512)). ([70cc835b](https://github.com/supabase/supabase-flutter/commit/70cc835ba5851d8df0cc92312c70869d520aa851))
- **FIX**(gotrue): only remove session in otp verification if it's not email change or phone change ([#514](https://github.com/supabase/supabase-flutter/issues/514)). ([23bed82c](https://github.com/supabase/supabase-flutter/commit/23bed82cf2616488f96956ca764ffbc5cbebadd0))

## 2023-06-12

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`functions_client` - `v1.3.2`](#functions_client---v132)
- [`gotrue` - `v1.8.3`](#gotrue---v183)
- [`postgrest` - `v1.3.2`](#postgrest---v132)
- [`realtime_client` - `v1.1.1`](#realtime_client---v111)
- [`storage_client` - `v1.5.1`](#storage_client---v151)
- [`supabase` - `v1.9.3`](#supabase---v193)
- [`yet_another_json_isolate` - `v1.1.1`](#yet_another_json_isolate---v111)
- [`supabase_flutter` - `v1.10.3`](#supabase_flutter---v1103)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase_flutter` - `v1.10.3`

---

#### `functions_client` - `v1.3.2`

- **REFACTOR**: bump minimum Dart SDK version to 2.17.0 ([#510](https://github.com/supabase/supabase-flutter/issues/510)). ([ed927ee0](https://github.com/supabase/supabase-flutter/commit/ed927ee061272f61c84ee3ee145bb4e8c0eae59a))

#### `gotrue` - `v1.8.3`

- **REFACTOR**: bump minimum Dart SDK version to 2.17.0 ([#510](https://github.com/supabase/supabase-flutter/issues/510)). ([ed927ee0](https://github.com/supabase/supabase-flutter/commit/ed927ee061272f61c84ee3ee145bb4e8c0eae59a))

#### `postgrest` - `v1.3.2`

- **REFACTOR**: bump minimum Dart SDK version to 2.17.0 ([#510](https://github.com/supabase/supabase-flutter/issues/510)). ([ed927ee0](https://github.com/supabase/supabase-flutter/commit/ed927ee061272f61c84ee3ee145bb4e8c0eae59a))

#### `realtime_client` - `v1.1.1`

- **REFACTOR**: bump minimum Dart SDK version to 2.17.0 ([#510](https://github.com/supabase/supabase-flutter/issues/510)). ([ed927ee0](https://github.com/supabase/supabase-flutter/commit/ed927ee061272f61c84ee3ee145bb4e8c0eae59a))
- **REFACTOR**(realtime_client): Add docs on `.subscribe()` and give callback parameters names ([#507](https://github.com/supabase/supabase-flutter/issues/507)). ([7f9b310e](https://github.com/supabase/supabase-flutter/commit/7f9b310ea1ad643faf81dcb33add806dc21ba031))

#### `storage_client` - `v1.5.1`

- **REFACTOR**: bump minimum Dart SDK version to 2.17.0 ([#510](https://github.com/supabase/supabase-flutter/issues/510)). ([ed927ee0](https://github.com/supabase/supabase-flutter/commit/ed927ee061272f61c84ee3ee145bb4e8c0eae59a))

#### `supabase` - `v1.9.3`

- **REFACTOR**: bump minimum Dart SDK version to 2.17.0 ([#510](https://github.com/supabase/supabase-flutter/issues/510)). ([ed927ee0](https://github.com/supabase/supabase-flutter/commit/ed927ee061272f61c84ee3ee145bb4e8c0eae59a))
- **FIX**(supabase): add stackTrace on stream exception ([#509](https://github.com/supabase/supabase-flutter/issues/509)). ([c8c3ace2](https://github.com/supabase/supabase-flutter/commit/c8c3ace2b70a2a789eb87dd2ca3437f5d98fd0f3))
- **FIX**: Add errors from `.subscribe()` to `.stream()` streamController ([#506](https://github.com/supabase/supabase-flutter/issues/506)). ([a4cb4c53](https://github.com/supabase/supabase-flutter/commit/a4cb4c530330bf03aa37ae2521e6b6d2f3b96fbf))

#### `yet_another_json_isolate` - `v1.1.1`

- **REFACTOR**: bump minimum Dart SDK version to 2.17.0 ([#510](https://github.com/supabase/supabase-flutter/issues/510)). ([ed927ee0](https://github.com/supabase/supabase-flutter/commit/ed927ee061272f61c84ee3ee145bb4e8c0eae59a))

## 2023-06-07

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`gotrue` - `v1.8.2`](#gotrue---v182)
- [`storage_client` - `v1.5.0`](#storage_client---v150)
- [`supabase` - `v1.9.2`](#supabase---v192)
- [`supabase_flutter` - `v1.10.2`](#supabase_flutter---v1102)

Packages with dependency updates only:

> Packages listed below depend on other packages in this workspace that have had changes. Their versions have been incremented to bump the minimum dependency versions of the packages they depend upon in this project.

- `supabase_flutter` - `v1.10.2`

---

#### `gotrue` - `v1.8.2`

- **FIX**(gotrue): catch some errors in signOut ([#501](https://github.com/supabase/supabase-flutter/issues/501)). ([03fa8be7](https://github.com/supabase/supabase-flutter/commit/03fa8be711b36274765bded9c44937da73684b71))

#### `storage_client` - `v1.5.0`

- **FEAT**(storage_client): upload signed URL ([#495](https://github.com/supabase/supabase-flutter/issues/495)). ([f330d19b](https://github.com/supabase/supabase-flutter/commit/f330d19b6c15aeb2748952164619e4486f2012ac))

#### `supabase` - `v1.9.2`

- **REFACTOR**(supabase): simplify functions url ([#496](https://github.com/supabase/supabase-flutter/issues/496)). ([21e9fc1b](https://github.com/supabase/supabase-flutter/commit/21e9fc1be2cd09f1626bc23de5b21f9a4b9609fe))

## 2023-05-29

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`functions_client` - `v1.3.1`](#functions_client---v131)
- [`gotrue` - `v1.8.1`](#gotrue---v181)
- [`postgrest` - `v1.3.1`](#postgrest---v131)
- [`storage_client` - `v1.4.1`](#storage_client---v141)
- [`supabase` - `v1.9.1`](#supabase---v191)
- [`supabase_flutter` - `v1.10.1`](#supabase_flutter---v1101)

---

#### `functions_client` - `v1.3.1`

- **FIX**: Update http dependency constraints ([#491](https://github.com/supabase/supabase-flutter/issues/491)). ([825d0737](https://github.com/supabase/supabase-flutter/commit/825d07375d873b2a56b31c7cc881cb3a4226a8fd))

#### `gotrue` - `v1.8.1`

- **FIX**: Update http dependency constraints ([#491](https://github.com/supabase/supabase-flutter/issues/491)). ([825d0737](https://github.com/supabase/supabase-flutter/commit/825d07375d873b2a56b31c7cc881cb3a4226a8fd))

#### `postgrest` - `v1.3.1`

- **FIX**: Update http dependency constraints ([#491](https://github.com/supabase/supabase-flutter/issues/491)). ([825d0737](https://github.com/supabase/supabase-flutter/commit/825d07375d873b2a56b31c7cc881cb3a4226a8fd))

#### `storage_client` - `v1.4.1`

- **FIX**: Update http dependency constraints ([#491](https://github.com/supabase/supabase-flutter/issues/491)). ([825d0737](https://github.com/supabase/supabase-flutter/commit/825d07375d873b2a56b31c7cc881cb3a4226a8fd))

#### `supabase` - `v1.9.1`

- **FIX**: Update http dependency constraints ([#491](https://github.com/supabase/supabase-flutter/issues/491)). ([825d0737](https://github.com/supabase/supabase-flutter/commit/825d07375d873b2a56b31c7cc881cb3a4226a8fd))
- **DOCS**(supabase): update comment docs on stream ([#482](https://github.com/supabase/supabase-flutter/issues/482)). ([5de84c24](https://github.com/supabase/supabase-flutter/commit/5de84c246740ba94ec2b91688ed5a108df9c0c7f))

#### `supabase_flutter` - `v1.10.1`

- **FIX**: Update http dependency constraints ([#491](https://github.com/supabase/supabase-flutter/issues/491)). ([825d0737](https://github.com/supabase/supabase-flutter/commit/825d07375d873b2a56b31c7cc881cb3a4226a8fd))

## 2023-05-22

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`functions_client` - `v1.3.0`](#functions_client---v130)
- [`gotrue` - `v1.8.0`](#gotrue---v180)
- [`postgrest` - `v1.3.0`](#postgrest---v130)
- [`realtime_client` - `v1.1.0`](#realtime_client---v110)
- [`storage_client` - `v1.4.0`](#storage_client---v140)
- [`supabase` - `v1.9.0`](#supabase---v190)
- [`supabase_flutter` - `v1.10.0`](#supabase_flutter---v1100)
- [`yet_another_json_isolate` - `v1.1.0`](#yet_another_json_isolate---v110)

---

#### `functions_client` - `v1.3.0`

- **FEAT**: update dependency constraints to sdk < 4.0.0 ([#474](https://github.com/supabase/supabase-flutter/issues/474)). ([7894bc70](https://github.com/supabase/supabase-flutter/commit/7894bc70a154b68cb62507262470504188f32c06))

#### `gotrue` - `v1.8.0`

- **FIX**: reformat Provider type to be ordered alphabetically ([#471](https://github.com/supabase/supabase-flutter/issues/471)). ([c3a1dbb3](https://github.com/supabase/supabase-flutter/commit/c3a1dbb3974bcb7d95160d6412810c69122f2755))
- **FEAT**: update dependency constraints to sdk < 4.0.0 ([#474](https://github.com/supabase/supabase-flutter/issues/474)). ([7894bc70](https://github.com/supabase/supabase-flutter/commit/7894bc70a154b68cb62507262470504188f32c06))
- **FEAT**: Add kakao provider enum type ([#470](https://github.com/supabase/supabase-flutter/issues/470)). ([9a1bb334](https://github.com/supabase/supabase-flutter/commit/9a1bb33453a08f3f74838b9624d4e7a709e60859))

#### `postgrest` - `v1.3.0`

- **FIX**(postgrest): Remove qoutations on foreign table transforms on 'or' ([#477](https://github.com/supabase/supabase-flutter/issues/477)). ([c2c6982a](https://github.com/supabase/supabase-flutter/commit/c2c6982a5f3343368c8721b0e80cb656dee10d60))
- **FIX**: Format the files to adjust to Flutter 3.10.1 ([#475](https://github.com/supabase/supabase-flutter/issues/475)). ([eb0bcd95](https://github.com/supabase/supabase-flutter/commit/eb0bcd954d1691a28a659dc367c4562c7f16b301))
- **FEAT**: update dependency constraints to sdk < 4.0.0 ([#474](https://github.com/supabase/supabase-flutter/issues/474)). ([7894bc70](https://github.com/supabase/supabase-flutter/commit/7894bc70a154b68cb62507262470504188f32c06))

#### `realtime_client` - `v1.1.0`

- **FIX**: Format the files to adjust to Flutter 3.10.1 ([#475](https://github.com/supabase/supabase-flutter/issues/475)). ([eb0bcd95](https://github.com/supabase/supabase-flutter/commit/eb0bcd954d1691a28a659dc367c4562c7f16b301))
- **FEAT**: update dependency constraints to sdk < 4.0.0 ([#474](https://github.com/supabase/supabase-flutter/issues/474)). ([7894bc70](https://github.com/supabase/supabase-flutter/commit/7894bc70a154b68cb62507262470504188f32c06))

#### `storage_client` - `v1.4.0`

- **FEAT**: update dependency constraints to sdk < 4.0.0 ([#474](https://github.com/supabase/supabase-flutter/issues/474)). ([7894bc70](https://github.com/supabase/supabase-flutter/commit/7894bc70a154b68cb62507262470504188f32c06))

#### `supabase` - `v1.9.0`

- **FEAT**: update dependency constraints to sdk < 4.0.0 ([#474](https://github.com/supabase/supabase-flutter/issues/474)). ([7894bc70](https://github.com/supabase/supabase-flutter/commit/7894bc70a154b68cb62507262470504188f32c06))

#### `supabase_flutter` - `v1.10.0`

- **FIX**: Format the files to adjust to Flutter 3.10.1 ([#475](https://github.com/supabase/supabase-flutter/issues/475)). ([eb0bcd95](https://github.com/supabase/supabase-flutter/commit/eb0bcd954d1691a28a659dc367c4562c7f16b301))
- **FEAT**: update dependency constraints to sdk < 4.0.0 ([#474](https://github.com/supabase/supabase-flutter/issues/474)). ([7894bc70](https://github.com/supabase/supabase-flutter/commit/7894bc70a154b68cb62507262470504188f32c06))

#### `yet_another_json_isolate` - `v1.1.0`

- **FEAT**: update dependency constraints to sdk < 4.0.0 ([#474](https://github.com/supabase/supabase-flutter/issues/474)). ([7894bc70](https://github.com/supabase/supabase-flutter/commit/7894bc70a154b68cb62507262470504188f32c06))

## 2023-05-16

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`supabase_flutter` - `v1.9.2`](#supabase_flutter---v192)

---

#### `supabase_flutter` - `v1.9.2`

- **FIX**(supabase_flutter): prevent Platform.environment use on web ([#468](https://github.com/supabase/supabase-flutter/issues/468)). ([de5a6300](https://github.com/supabase/supabase-flutter/commit/de5a6300d75f8951f1b75b73d8e6db5f31f581a1))

## 2023-05-11

### Changes

---

Packages with breaking changes:

- There are no breaking changes in this release.

Packages with other changes:

- [`functions_client` - `v1.2.1`](#functions_client---v121)
- [`gotrue` - `v1.7.1`](#gotrue---v171)
- [`postgrest` - `v1.2.4`](#postgrest---v124)
- [`realtime_client` - `v1.0.4`](#realtime_client---v104)
- [`storage_client` - `v1.3.1`](#storage_client---v131)
- [`supabase` - `v1.8.1`](#supabase---v181)
- [`supabase_flutter` - `v1.9.1`](#supabase_flutter---v191)
- [`yet_another_json_isolate` - `v1.0.4`](#yet_another_json_isolate---v104)

---

#### `functions_client` - `v1.2.1`

- chore: move the repo into supabase-flutter monorepo

#### `gotrue` - `v1.7.1`

- chore: move the repo into supabase-flutter monorepo

#### `postgrest` - `v1.2.4`

- chore: move the repo into supabase-flutter monorepo

#### `realtime_client` - `v1.0.4`

- chore: move the repo into supabase-flutter monorepo

#### `storage_client` - `v1.3.1`

- chore: move the repo into supabase-flutter monorepo

#### `supabase` - `v1.8.1`

- chore: move the repo into supabase-flutter monorepo

#### `supabase_flutter` - `v1.9.1`

- chore: update the repo to be a monorepo for all sub-libraries

#### `yet_another_json_isolate` - `v1.0.4`

- chore: move the repo into supabase-flutter monorepo
