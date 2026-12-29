## 3.0.0-dev.23

> Note: This release has breaking changes.

 - **DOCS**: drop the typegen null note from the migration guide ([#2391](https://github.com/supabase/supabase-flutter/issues/2391)). ([48a12ae7](https://github.com/supabase/supabase-flutter/commit/48a12ae7942ad3fa8c62f83ceed5f98c8eb7c997))
 - **DOCS**: state the minimum Dart and Flutter versions for the v3 migration ([#2389](https://github.com/supabase/supabase-flutter/issues/2389)). ([cfca334d](https://github.com/supabase/supabase-flutter/commit/cfca334d938c165b0e8c31eb20c49bd14feee4c7))
 - **BREAKING** **FIX**(realtime): keep postgres changes values as the server sent them ([#2406](https://github.com/supabase/supabase-flutter/issues/2406)). ([4e5a4f7d](https://github.com/supabase/supabase-flutter/commit/4e5a4f7d4b66d1c3e34488637faa620c9af69824))
 - **BREAKING** **FIX**(supabase_typegen): read a JSON column as PostgrestJson on the full row ([#2390](https://github.com/supabase/supabase-flutter/issues/2390)). ([568048fe](https://github.com/supabase/supabase-flutter/commit/568048fe278d9295abc81d97b3a79077688e7555))

## 3.0.0-dev.22

> Note: This release has breaking changes.

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))
 - **FIX**(supabase): report a stream join the server rejects for good ([#2360](https://github.com/supabase/supabase-flutter/issues/2360)). ([7b0f871b](https://github.com/supabase/supabase-flutter/commit/7b0f871bb3b23368c99aec986fcb0f9740da59a2))
 - **FIX**(supabase): push the Authorization header token to realtime at sign-out ([#2347](https://github.com/supabase/supabase-flutter/issues/2347)). ([647170dd](https://github.com/supabase/supabase-flutter/commit/647170dde529af3e9ab5ea5f8ee782d6fac44646))
 - **FEAT**(realtime): typed broadcasts with channel.broadcast(event) ([#2373](https://github.com/supabase/supabase-flutter/issues/2373)). ([ccec61c1](https://github.com/supabase/supabase-flutter/commit/ccec61c143b0a192731d02030b0e2676541d3f5f))
 - **FEAT**(supabase): let a library add its own X-Client-Info parameters ([#2336](https://github.com/supabase/supabase-flutter/issues/2336)). ([7394f932](https://github.com/supabase/supabase-flutter/commit/7394f9325423c90fef608f8e0d3303f249192bee))
 - **DOCS**: bring the package skills up to date with main ([#2381](https://github.com/supabase/supabase-flutter/issues/2381)). ([f07bab53](https://github.com/supabase/supabase-flutter/commit/f07bab53eff5af2297c1880e3c825b4084089eb7))
 - **DOCS**: fix the first steps of the v3 migration for agents ([#2383](https://github.com/supabase/supabase-flutter/issues/2383)). ([72eb8ae5](https://github.com/supabase/supabase-flutter/commit/72eb8ae57185204a04243ac7dac2e215ffa70b0c))
 - **DOCS**: point agents to the migration skill and keep the skills updated ([#2380](https://github.com/supabase/supabase-flutter/issues/2380)). ([96c5ef74](https://github.com/supabase/supabase-flutter/commit/96c5ef7432607b16560c96b92d7b68deb3495c9c))
 - **BREAKING** **FEAT**: align PostgREST and Storage automatic retry with the auto_retry specs ([#2379](https://github.com/supabase/supabase-flutter/issues/2379)). ([0d4ea14e](https://github.com/supabase/supabase-flutter/commit/0d4ea14eed98e256bee3e0b4ffff0b49c1d0038f))

## 3.0.0-dev.21

 - **FIX**: let a custom X-Client-Info in any casing replace the default ([#2337](https://github.com/supabase/supabase-flutter/issues/2337)). ([c1a5b413](https://github.com/supabase/supabase-flutter/commit/c1a5b413276cdd5684a3159776ff6aacf654b289))
 - **FIX**(supabase): keep the abort signal on a redirect within the origin ([#2338](https://github.com/supabase/supabase-flutter/issues/2338)). ([2217f991](https://github.com/supabase/supabase-flutter/commit/2217f991db65f46728558634b93758a139c8415b))

## 3.0.0-dev.20

> Note: This release has breaking changes.

 - **FIX**(supabase): follow no redirect on the web ([#2335](https://github.com/supabase/supabase-flutter/issues/2335)). ([69ad7998](https://github.com/supabase/supabase-flutter/commit/69ad79984a0b58d9c70a22f0167244fbfe1ba9c1))
 - **FIX**(realtime): send httpSend without a bearer API key and keep the 404 body message ([#2325](https://github.com/supabase/supabase-flutter/issues/2325)). ([42f764f4](https://github.com/supabase/supabase-flutter/commit/42f764f404f57e290eade7279d8bdaa8cc640894))
 - **FIX**(supabase): listen to typed table changes in the client's default schema ([#2284](https://github.com/supabase/supabase-flutter/issues/2284)). ([0616a354](https://github.com/supabase/supabase-flutter/commit/0616a354b8f741d79291de10961cbb1eb758eca7))
 - **FIX**(supabase): refill a limited stream after a deletion ([#2279](https://github.com/supabase/supabase-flutter/issues/2279)). ([3bda9004](https://github.com/supabase/supabase-flutter/commit/3bda900434e4df9ab1fa58ce94c3a1348622f9c1))
 - **FIX**(supabase): keep the client's X-Client-Info when its headers are replaced ([#2251](https://github.com/supabase/supabase-flutter/issues/2251)). ([a6e497f8](https://github.com/supabase/supabase-flutter/commit/a6e497f84ce40faaa734e92af325e80a829a0f66))
 - **BREAKING** **FIX**(auth): emit signedOut without a session and sign out on any rejected refresh ([#2319](https://github.com/supabase/supabase-flutter/issues/2319)). ([2f199b6a](https://github.com/supabase/supabase-flutter/commit/2f199b6aa309d6e20d2deae27e8eb2cbc799858f))
 - **BREAKING** **FIX**(supabase): return a redirect to another origin instead of following it ([#2293](https://github.com/supabase/supabase-flutter/issues/2293)). ([1be830a3](https://github.com/supabase/supabase-flutter/commit/1be830a343d050f3578e573a86e5b2e4d6ae4c59))
 - **BREAKING** **FIX**: dispose and await every service client from SupabaseClient.dispose ([#2292](https://github.com/supabase/supabase-flutter/issues/2292)). ([439093b6](https://github.com/supabase/supabase-flutter/commit/439093b6b819c4406d1083c2783307cd41ebeb1c))
 - **BREAKING** **FEAT**(auth): decide what a session URL holds from its parameters ([#2320](https://github.com/supabase/supabase-flutter/issues/2320)). ([22e8fc44](https://github.com/supabase/supabase-flutter/commit/22e8fc44a1210f0e33b0572c4d23fd0667f5b6db))

## 3.0.0-dev.19

> Note: This release has breaking changes.

 - **FIX**(realtime): read the Authorization header case insensitively ([#2233](https://github.com/supabase/supabase-flutter/issues/2233)). ([02b9524b](https://github.com/supabase/supabase-flutter/commit/02b9524bc9fe8e7828ab0c967050ad73a7387c1b))
 - **FIX**(supabase): drop the apikey on a cross-origin redirect ([#2204](https://github.com/supabase/supabase-flutter/issues/2204)). ([df9f06b9](https://github.com/supabase/supabase-flutter/commit/df9f06b9fa84e3ec6b99dae8b4fdd2377d95a696))
 - **FEAT**(realtime): add RealtimeClient.dispose ([#2221](https://github.com/supabase/supabase-flutter/issues/2221)). ([a76a3e1d](https://github.com/supabase/supabase-flutter/commit/a76a3e1d6bc5cbed9afd11ff8506c0dc446d14e8))
 - **FEAT**(realtime): wait for the server to confirm postgres changes before reporting subscribed ([#2215](https://github.com/supabase/supabase-flutter/issues/2215)). ([a8312c92](https://github.com/supabase/supabase-flutter/commit/a8312c92da4c33ecfa646a6e147bdda1b59355b5))
 - **BREAKING** **FIX**(realtime): reject presence listeners after subscribe when presence is off ([#2201](https://github.com/supabase/supabase-flutter/issues/2201)). ([a6f51475](https://github.com/supabase/supabase-flutter/commit/a6f51475a3ab9ff06bc60214beb417a78d51d184))
 - **BREAKING** **FEAT**(supabase): originate a trace context when no trace is active ([#1978](https://github.com/supabase/supabase-flutter/issues/1978)). ([dab9836c](https://github.com/supabase/supabase-flutter/commit/dab9836c3eb62b195e2c6cdd8f6ce76cd6c8fdaa))

## 3.0.0-dev.18

> Note: This release has breaking changes.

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

## 3.0.0-dev.17

> Note: This release has breaking changes.

 - **FEAT**(typegen): generate typed getters for partial rows ([#2138](https://github.com/supabase/supabase-flutter/issues/2138)). ([48e0e47c](https://github.com/supabase/supabase-flutter/commit/48e0e47c01500a7800f350c2b9e456dbef6d0941))
 - **FEAT**(realtime): read v2 broadcasts and opt in to sending them to v2 clients ([#2145](https://github.com/supabase/supabase-flutter/issues/2145)). ([d613866a](https://github.com/supabase/supabase-flutter/commit/d613866a1527ba4fdb082eac6728dd0e08dcffa8))
 - **FEAT**(typegen): name the extensions a show import needs ([#2139](https://github.com/supabase/supabase-flutter/issues/2139)). ([efe9e947](https://github.com/supabase/supabase-flutter/commit/efe9e947baabb316b13fab746e36ceb5ab5dcd13))
 - **FEAT**(postgrest): construct a PostgrestPartialRow outside a query ([#2132](https://github.com/supabase/supabase-flutter/issues/2132)). ([1fc7500c](https://github.com/supabase/supabase-flutter/commit/1fc7500c0d0200eb7753a6e75eb35d6f08fe371d))
 - **DOCS**: say where the package skills install ([#2133](https://github.com/supabase/supabase-flutter/issues/2133)). ([5d08e46d](https://github.com/supabase/supabase-flutter/commit/5d08e46d4315ec71b25e5e8eb99e0cbf010413ce))
 - **BREAKING** **FEAT**(typegen): null writes SQL NULL in generated Insert/Update types and RPC arguments ([#2147](https://github.com/supabase/supabase-flutter/issues/2147)). ([53e34797](https://github.com/supabase/supabase-flutter/commit/53e347976ff7768f3926b139a41e6b713b1a12f4))

## 3.0.0-dev.16

> Note: This release has breaking changes.

 - **DOCS**(supabase_typegen): say when to regenerate the schema in the package skills ([#2115](https://github.com/supabase/supabase-flutter/issues/2115)). ([8bf5f102](https://github.com/supabase/supabase-flutter/commit/8bf5f10226f2f8305ff474660b55722080abf239))
 - **BREAKING** **FIX**(realtime): align reconnect, rejoin and heartbeat recovery with the SDK spec ([#2114](https://github.com/supabase/supabase-flutter/issues/2114)). ([5e69683b](https://github.com/supabase/supabase-flutter/commit/5e69683bf62d5bde666f528f5c986cad00e3fb67))
 - **BREAKING** **FIX**(postgrest): remove defaultToNull from the typed insert and upsert methods ([#2106](https://github.com/supabase/supabase-flutter/issues/2106)). ([886f3d05](https://github.com/supabase/supabase-flutter/commit/886f3d05f43615aef6881a81cd264c1b4f1467f8))
 - **BREAKING** **FEAT**(storage): return the response head from downloadStream before the body ([#2105](https://github.com/supabase/supabase-flutter/issues/2105)). ([cdfd66cb](https://github.com/supabase/supabase-flutter/commit/cdfd66cb225d2a8a9fc8b334eaba3375b506da0d))

## 3.0.0-dev.15

 - **FIX**: build per request log messages lazily and lower redundant log records to fine ([#2101](https://github.com/supabase/supabase-flutter/issues/2101)). ([b7ccb177](https://github.com/supabase/supabase-flutter/commit/b7ccb177101b0f5564b32a9493d8bdc7e8a18b4d))
 - **FIX**(postgrest): read the count of an embedded relation through JsonFields ([#2087](https://github.com/supabase/supabase-flutter/issues/2087)). ([b76fd5e9](https://github.com/supabase/supabase-flutter/commit/b76fd5e99c1c55088336e984235c9c59a8e54610))
 - **FIX**: keep query strings, header values, payloads and user objects out of diagnostic logs ([#2095](https://github.com/supabase/supabase-flutter/issues/2095)). ([75d21fdc](https://github.com/supabase/supabase-flutter/commit/75d21fdc70651df26ba461d4b91f678a236c5e54))
 - **FIX**(supabase): refresh the realtime access token on reconnects and heartbeats ([#2075](https://github.com/supabase/supabase-flutter/issues/2075)). ([3a1a9738](https://github.com/supabase/supabase-flutter/commit/3a1a97387b1021a6c4c2442e88df955ae40a9a9d))
 - **FEAT**(postgrest): send features=typed-api in X-Client-Info for typed API requests ([#2072](https://github.com/supabase/supabase-flutter/issues/2072)). ([a825ebd8](https://github.com/supabase/supabase-flutter/commit/a825ebd8c401da56a59ed6928c99137cf5241158))
 - **DOCS**: document SDK compatibility with Supabase services ([#2074](https://github.com/supabase/supabase-flutter/issues/2074)). ([072eee45](https://github.com/supabase/supabase-flutter/commit/072eee4561eea35ad9dc49886497fbec402ed848))

## 3.0.0-dev.14

> Note: This release has breaking changes.

 - **FEAT**(postgrest): filter inside an embed, add requiring and relation isNull on the typed surface ([#2061](https://github.com/supabase/supabase-flutter/issues/2061)). ([a9537321](https://github.com/supabase/supabase-flutter/commit/a9537321592a8be6d58b4205e4bc037428776c80))
 - **BREAKING** **REFACTOR**(realtime): typed channel results, presence config names and an inspectable channel ([#2066](https://github.com/supabase/supabase-flutter/issues/2066)). ([6816686e](https://github.com/supabase/supabase-flutter/commit/6816686e051fe2b93e308a343ac2587198ea40b4))

## 3.0.0-dev.13

> Note: This release has breaking changes.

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

## 3.0.0-dev.12

 - **FEAT**(supabase): add typed onTableChanges for postgres changes ([#2003](https://github.com/supabase/supabase-flutter/issues/2003)). ([74e9870b](https://github.com/supabase/supabase-flutter/commit/74e9870b8768bc42d6a93d88dbc5fecbef1417c1))

## 3.0.0-dev.11

> Note: This release has breaking changes.

 - **FIX**(supabase): reject stream filters on integer vector columns ([#2000](https://github.com/supabase/supabase-flutter/issues/2000)). ([48ac11c6](https://github.com/supabase/supabase-flutter/commit/48ac11c62ee27ffb3f6762d6e357a0a927550517))
 - **FIX**(auth): check persistSession up front and give examples a storage ([#1972](https://github.com/supabase/supabase-flutter/issues/1972)). ([2640236a](https://github.com/supabase/supabase-flutter/commit/2640236a3e5b55b85215faa33d5ffed8cd2337c2))
 - **FEAT**(storage): resumable uploads with pause, resume and cancel ([#1984](https://github.com/supabase/supabase-flutter/issues/1984)). ([23f25e2b](https://github.com/supabase/supabase-flutter/commit/23f25e2bd8507c5c202d99824ed1c0b43d6f0668))
 - **BREAKING** **FIX**: throw AccessTokenException when the accessToken callback fails ([#1989](https://github.com/supabase/supabase-flutter/issues/1989)). ([069478cd](https://github.com/supabase/supabase-flutter/commit/069478cdb44bb9493b7e54652588e4255b960500))
 - **BREAKING** **FIX**(auth): throw when a client has no asyncStorage for the pkce flow ([#1971](https://github.com/supabase/supabase-flutter/issues/1971)). ([042d36d3](https://github.com/supabase/supabase-flutter/commit/042d36d376cf44a2f538f4dbbde4e105c4679841))
 - **BREAKING** **FEAT**(typegen): read int2vector and oidvector columns as integer lists ([#1996](https://github.com/supabase/supabase-flutter/issues/1996)). ([a1526378](https://github.com/supabase/supabase-flutter/commit/a15263780dcfffd30c198346dd0ec2828a612964))

## 3.0.0-dev.10

> Note: This release has breaking changes.

 - **BREAKING** **REFACTOR**: remove SupabaseClientPlugin and the public PostgrestTableExecutor ([#1939](https://github.com/supabase/supabase-flutter/issues/1939)). ([d5da36c0](https://github.com/supabase/supabase-flutter/commit/d5da36c01a9d03b111d9e46c1063017c2ad38dcd))
 - **BREAKING** **FIX**: decode unknown server values for open-set enums instead of throwing ([#1953](https://github.com/supabase/supabase-flutter/issues/1953)). ([7d22a986](https://github.com/supabase/supabase-flutter/commit/7d22a9861ee1a8aabdc1e834280c8233e24cc5f3))
 - **BREAKING** **FEAT**(postgrest): make rpc a PostgrestRpc getter with typed entry points ([#1958](https://github.com/supabase/supabase-flutter/issues/1958)). ([08392a90](https://github.com/supabase/supabase-flutter/commit/08392a9005cf5aa49f20724bffd0c9a76f9fe931))
 - **BREAKING** **FEAT**: make the request timeout an idle timeout and add it to auth, storage and functions ([#1938](https://github.com/supabase/supabase-flutter/issues/1938)). ([e312f31a](https://github.com/supabase/supabase-flutter/commit/e312f31a5e5d013b334c941bd66804521d783e41))
 - **BREAKING** **FEAT**: wrap transport failures and bring realtime into the SupabaseException hierarchy ([#1928](https://github.com/supabase/supabase-flutter/issues/1928)). ([c090fc98](https://github.com/supabase/supabase-flutter/commit/c090fc98bcb96bc9019df2ffbe3d3c40b8f3f759))

## 3.0.0-dev.9

> Note: This release has breaking changes.

 - **REFACTOR**: define shared HTTP header names in supabase_common ([#1917](https://github.com/supabase/supabase-flutter/issues/1917)). ([625d7c7c](https://github.com/supabase/supabase-flutter/commit/625d7c7c15c4c8ceb670e5ff7e9c5d18b42daa4f))
 - **FIX**(supabase): sort null values in an ordered stream the way the database does ([#1918](https://github.com/supabase/supabase-flutter/issues/1918)). ([64dc4ec2](https://github.com/supabase/supabase-flutter/commit/64dc4ec2693d8f135c4ea509a355bfe2c53a2aef))
 - **FIX**(supabase): replace an already streamed row on a realtime insert ([#1908](https://github.com/supabase/supabase-flutter/issues/1908)). ([1eefe0ee](https://github.com/supabase/supabase-flutter/commit/1eefe0ee2b22c883fb26ac21cb5bbe38d7df2493))
 - **BREAKING** **FIX**(postgrest): order() no longer forces NULLS LAST by default ([#1912](https://github.com/supabase/supabase-flutter/issues/1912)). ([3632d11a](https://github.com/supabase/supabase-flutter/commit/3632d11a6a09715fc6199e5378822a2844231886))
 - **BREAKING** **FEAT**(supabase): add negated filters and column selection to stream() ([#1909](https://github.com/supabase/supabase-flutter/issues/1909)). ([4411c7fc](https://github.com/supabase/supabase-flutter/commit/4411c7fc9475008a55cdb3a4c9c4cd87a122e446))

## 3.0.0-dev.8

> Note: This release has breaking changes.

 - **FIX**(supabase): drop trace headers when a redirect leaves the Supabase hosts ([#1895](https://github.com/supabase/supabase-flutter/issues/1895)). ([d9c0827d](https://github.com/supabase/supabase-flutter/commit/d9c0827dd94dff11ad8eaca108bd523fa1b4ce3a))
 - **DOCS**(supabase_flutter): document request ids and trace propagation ([#1887](https://github.com/supabase/supabase-flutter/issues/1887)). ([818479e7](https://github.com/supabase/supabase-flutter/commit/818479e7b8ed43039db710bd2c0b13279d238f0e))
 - **BREAKING** **REFACTOR**(supabase): require a traceContextProvider in TracePropagationOptions ([#1882](https://github.com/supabase/supabase-flutter/issues/1882)). ([d69f644d](https://github.com/supabase/supabase-flutter/commit/d69f644d47912e4d4e2be0bc5f374ed050d91d5e))
 - **BREAKING** **FEAT**(postgrest): type a partial select as a partial row instead of the full row ([#1897](https://github.com/supabase/supabase-flutter/issues/1897)). ([9378ac89](https://github.com/supabase/supabase-flutter/commit/9378ac891afb573f80992cea00dfb0efd73f583e))

## 3.0.0-dev.7

 - **FIX**(supabase): keep traceparent on unsampled traces ([#1870](https://github.com/supabase/supabase-flutter/issues/1870)). ([dde7a7df](https://github.com/supabase/supabase-flutter/commit/dde7a7dfaff3456c36a48957a6ebb807148e05ff))
 - **FEAT**(supabase): warn when trace propagation attaches no headers ([#1872](https://github.com/supabase/supabase-flutter/issues/1872)). ([05ea0d97](https://github.com/supabase/supabase-flutter/commit/05ea0d9728ab2e9b4ffb47a82f5766d0a7e74d18))
 - **FEAT**(supabase): add TraceContext.fromCarrier and TraceContext.w3c ([#1871](https://github.com/supabase/supabase-flutter/issues/1871)). ([9faf7d82](https://github.com/supabase/supabase-flutter/commit/9faf7d82c1fdefa2392d9c3270364823f7ef2262))

## 3.0.0-dev.6

> Note: This release has breaking changes.

 - **BREAKING** **FEAT**(postgrest): execute typed table builders through a PostgrestTableExecutor and add SupabaseClientPlugin ([#1857](https://github.com/supabase/supabase-flutter/issues/1857)). ([3ecb09b1](https://github.com/supabase/supabase-flutter/commit/3ecb09b1ad2013277282b5f0c694f2272132a355))
 - **BREAKING** **FEAT**(typegen): generate types for every exposed schema and route typed tables to their schema ([#1861](https://github.com/supabase/supabase-flutter/issues/1861)). ([6f9e716b](https://github.com/supabase/supabase-flutter/commit/6f9e716b9a55d8bf64ccad1829ee77bdbfc87caa))
 - **BREAKING** **FEAT**(postgrest): carry primary keys and relation columns on PostgrestTable and emit them from typegen ([#1859](https://github.com/supabase/supabase-flutter/issues/1859)). ([04ce54cf](https://github.com/supabase/supabase-flutter/commit/04ce54cfb96f64d69e1670522f2ef68183a7feb9))
 - **BREAKING** **FEAT**(supabase): keep idle connections open for 60 seconds by default ([#1855](https://github.com/supabase/supabase-flutter/issues/1855)). ([db7f5cc9](https://github.com/supabase/supabase-flutter/commit/db7f5cc954fed323da10ec13030f8d5c26581fe8))

## 3.0.0-dev.5

> Note: This release has breaking changes.

 - **BREAKING** **FEAT**(postgrest): only accept the table's Insert and Update types on the typed builder ([#1849](https://github.com/supabase/supabase-flutter/issues/1849)). ([333cc5c3](https://github.com/supabase/supabase-flutter/commit/333cc5c3df57c76a40530437f8415b7621b761bd))

## 3.0.0-dev.4

 - Update a dependency to the latest release.

## 3.0.0-dev.3

> Note: This release has breaking changes.

 - **REFACTOR**(postgrest): remove the TableColumn filter surface ([#1796](https://github.com/supabase/supabase-flutter/issues/1796)). ([c065b446](https://github.com/supabase/supabase-flutter/commit/c065b446690cce75dd72359acbdf1e94b917ac56))
 - **REFACTOR**: rename supabase_testing to supabase_test ([#1812](https://github.com/supabase/supabase-flutter/issues/1812)). ([1e15663d](https://github.com/supabase/supabase-flutter/commit/1e15663dbe8c673866f2e23191e185297dd4ae01))
 - **FEAT**(supabase_flutter): pluggable OAuth launcher + opt-in supabase_flutter_web_auth ([#1807](https://github.com/supabase/supabase-flutter/issues/1807)). ([cdee3646](https://github.com/supabase/supabase-flutter/commit/cdee3646fc6c72f98816274270b977f04cb12c05))
 - **FEAT**(postgrest): add casts and JSON paths as column expressions ([#1797](https://github.com/supabase/supabase-flutter/issues/1797)). ([da48c368](https://github.com/supabase/supabase-flutter/commit/da48c368bf02c4fa1373da0ea16d67d99d59c238))
 - **FEAT**(postgrest): route where, order and select through column expressions ([#1795](https://github.com/supabase/supabase-flutter/issues/1795)). ([2c350e5d](https://github.com/supabase/supabase-flutter/commit/2c350e5d29cdfc31370f56850d1a61f8ef10316e))
 - **BREAKING** **FIX**(auth): only open the broadcast channel when the session is persisted ([#1804](https://github.com/supabase/supabase-flutter/issues/1804)). ([f7b993a8](https://github.com/supabase/supabase-flutter/commit/f7b993a827deb98ab0356f0eef45eba4b7c8b345))
 - **BREAKING** **FEAT**(auth): let AuthClient own session persistence through one storage ([#1805](https://github.com/supabase/supabase-flutter/issues/1805)). ([a587f5af](https://github.com/supabase/supabase-flutter/commit/a587f5afbeee19ae069722b6b6a39b6c22dfb2c5))

## 3.0.0-dev.2

> Note: This release has breaking changes.

 - **FEAT**: add typed table access with PostgrestTable and TableColumn ([#1634](https://github.com/supabase/supabase-flutter/issues/1634)). ([f0b9366d](https://github.com/supabase/supabase-flutter/commit/f0b9366da552f1f8edcc8f9e9345176e7188af43))
 - **DOCS**(supabase): enable public_member_api_docs ([#1773](https://github.com/supabase/supabase-flutter/issues/1773)). ([64a2b600](https://github.com/supabase/supabase-flutter/commit/64a2b600f827cbe73e2258c4a7524d7947d3666b))
 - **BREAKING** **REFACTOR**(realtime): make RealtimeClient internal mutable fields private ([#1758](https://github.com/supabase/supabase-flutter/issues/1758)). ([e38f3a83](https://github.com/supabase/supabase-flutter/commit/e38f3a83d3955ec55ed551eb137c00a6c269ff78))
 - **BREAKING** **FIX**: return unmodifiable header views with controlled replacement ([#1764](https://github.com/supabase/supabase-flutter/issues/1764)). ([8343a9a8](https://github.com/supabase/supabase-flutter/commit/8343a9a8163610ea7bd4b157b6176f7a149512e8))

## 3.0.0-dev.1

> Note: This release has breaking changes.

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

## 2.16.0

 - **REFACTOR**(supabase_common): share the local stack test configuration ([#1640](https://github.com/supabase/supabase-flutter/issues/1640)). ([a08f06d3](https://github.com/supabase/supabase-flutter/commit/a08f06d3b746d1fa5e3cd17c3370fe10466cb69b))
 - **REFACTOR**(supabase): rename stream regex filters and cover stream filters with tests ([#1639](https://github.com/supabase/supabase-flutter/issues/1639)). ([b9c31bb2](https://github.com/supabase/supabase-flutter/commit/b9c31bb24e0f7efb6ec5ea127498dd197680bb8a))
 - **FIX**(functions): never send new-format API key as Bearer; warn on unrecognized sb_ key subtype ([#1615](https://github.com/supabase/supabase-flutter/issues/1615)). ([1e5a379b](https://github.com/supabase/supabase-flutter/commit/1e5a379b0091f62adaf27bb09c3e7c5192aa0150))
 - **FEAT**: support more realtime filters and multiple filters for stream ([#1610](https://github.com/supabase/supabase-flutter/issues/1610)). ([54470639](https://github.com/supabase/supabase-flutter/commit/5447063948f57308848391a8928951b4b1f21ae7))

## 2.15.0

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

## 2.14.0

 - **FEAT**(realtime_client): support new postgres changes filter operators, multi-filter, column selection, and replication-ready events ([#1526](https://github.com/supabase/supabase-flutter/issues/1526)). ([1f9d2951](https://github.com/supabase/supabase-flutter/commit/1f9d29516032c1f4bd8416fd7fa36737a335afaf))

## 2.13.4

 - Update a dependency to the latest release.

## 2.13.3

 - Update a dependency to the latest release.

## 2.13.2

 - Update a dependency to the latest release.

## 2.13.1

 - **REFACTOR**: de-abbreviate cond* platform getters to conditional* ([#1438](https://github.com/supabase/supabase-flutter/issues/1438)). ([9e71a240](https://github.com/supabase/supabase-flutter/commit/9e71a240bc7ed30126b5d90a81697303cb515ef7))
 - **FIX**: correctness fixes across gotrue, postgrest, storage, supabase and supabase_flutter ([#1445](https://github.com/supabase/supabase-flutter/issues/1445)). ([bf31389d](https://github.com/supabase/supabase-flutter/commit/bf31389d4adb64bad92205015224882ccd75d48a))

## 2.13.0

 - **FIX**: raise min Dart SDK to 3.4.0 across all packages ([#1409](https://github.com/supabase/supabase-flutter/issues/1409)). ([311f883f](https://github.com/supabase/supabase-flutter/commit/311f883f73406b60a0e95ea05e3444a4bab80c5a))
 - **FEAT**(realtime): add support for protocol format 2.0.0 ([#1397](https://github.com/supabase/supabase-flutter/issues/1397)). ([c04d5d1a](https://github.com/supabase/supabase-flutter/commit/c04d5d1a5a0a6feedf8bfa082fc708a4472e85eb))

## 2.12.2

 - Update a dependency to the latest release.

## 2.12.1

 - Update a dependency to the latest release.

## 2.12.0

 - **FIX**: make `defaultHeaders` unmodifiable to prevent accidental mutation ([#1370](https://github.com/supabase/supabase-flutter/issues/1370)). ([957d7507](https://github.com/supabase/supabase-flutter/commit/957d7507a93f23ffab5f449a4da85804cb0c0010))
 - **FEAT**: update X-Client-Info to use structured semicolon-delimited metadata ([#1362](https://github.com/supabase/supabase-flutter/issues/1362)). ([71653422](https://github.com/supabase/supabase-flutter/commit/71653422f1ce79ef83ae007eb52b411e09cdf86e))

## 2.11.0

 - **FEAT**: rename anon key → publishable key, service role key → secret key ([#1360](https://github.com/supabase/supabase-flutter/issues/1360)). ([d4e23707](https://github.com/supabase/supabase-flutter/commit/d4e237077899c49f1c5e1faeeebf17f9a82d3d76))
 - **FEAT**: optionally configure stream method to use a private channel ([#1357](https://github.com/supabase/supabase-flutter/issues/1357)). ([9d0de9e8](https://github.com/supabase/supabase-flutter/commit/9d0de9e8b691b9e28f79341dbc50c989ab47c150))

## 2.10.6

 - **FIX**(realtime): prevent null check crash in connect() during rapid lifecycle transitions ([#1321](https://github.com/supabase/supabase-flutter/issues/1321)). ([61f7cd1c](https://github.com/supabase/supabase-flutter/commit/61f7cd1c4e3aa56a06e089459efdded4ea7bb28d))

## 2.10.5

 - **FIX**(realtime): prevent null check crash in connect() during rapid lifecycle transitions ([#1321](https://github.com/supabase/supabase-flutter/issues/1321)). ([61f7cd1c](https://github.com/supabase/supabase-flutter/commit/61f7cd1c4e3aa56a06e089459efdded4ea7bb28d))

## 2.10.4

 - **FIX**(storage): make dedicated storage host opt-in via useNewHostname flag ([#1329](https://github.com/supabase/supabase-flutter/issues/1329)). ([a6640823](https://github.com/supabase/supabase-flutter/commit/a66408231ac3451c7b761425d3609908fa9394bd))

## 2.10.3

 - Update a dependency to the latest release.

## 2.10.2

 - Update a dependency to the latest release.

## 2.10.1

 - Update a dependency to the latest release.

## 2.10.0

 - **FEAT**: add region as forceFunctionRegion query parameter ([#1243](https://github.com/supabase/supabase-flutter/issues/1243)). ([06c35baf](https://github.com/supabase/supabase-flutter/commit/06c35baf9974e87c06c65f7666165ef3c119d087))

## 2.9.2

 - Update a dependency to the latest release.

## 2.9.1

 - **FIX**: Prevent web incompatibility due to import of dart:io ([#1220](https://github.com/supabase/supabase-flutter/issues/1220)). ([3c8d4db6](https://github.com/supabase/supabase-flutter/commit/3c8d4db62aec26835e5d8ff387c4b32c91ce8676))

## 2.9.0

 - **FIX**: Uri encode platform information ([#1196](https://github.com/supabase/supabase-flutter/issues/1196)). ([7fe6b301](https://github.com/supabase/supabase-flutter/commit/7fe6b301414c1f4258f45bf1bd6d9f65bbe465e2))
 - **FEAT**: Add standard client headers ([#1130](https://github.com/supabase/supabase-flutter/issues/1130)). ([f33c9fe2](https://github.com/supabase/supabase-flutter/commit/f33c9fe2f67fc83d19904a53e0b71e7cec5cee53))

## 2.8.0

 - **FEAT**: Add standard client headers ([#1130](https://github.com/supabase/supabase-flutter/issues/1130)). ([f33c9fe2](https://github.com/supabase/supabase-flutter/commit/f33c9fe2f67fc83d19904a53e0b71e7cec5cee53))

## 2.7.0

 - Require Dart >=3.3.0
 - **FIX**: Dispose supabase client after flutter web hot-restart ([#1142](https://github.com/supabase/supabase-flutter/issues/1142)). ([ce582e3e](https://github.com/supabase/supabase-flutter/commit/ce582e3ee7e5d9922d5e38554dfe36a97a47d988))
 - **FEAT**(gotrue,supabase,supabase_flutter,realtime_client): Use web package to access web APIs ([#1135](https://github.com/supabase/supabase-flutter/issues/1135)). ([dfa71c9a](https://github.com/supabase/supabase-flutter/commit/dfa71c9a308b9c51f037f379196ed6f6a9e78f18))

## 2.6.3

 - **FIX**: Allow null to be returned from accessToken function when the user is not signed in ([#1099](https://github.com/supabase/supabase-flutter/issues/1099)). ([d04d9e63](https://github.com/supabase/supabase-flutter/commit/d04d9e63bcc46c2ee71e311b4c3addb216f0f520))
 - **DOCS**: Fix typos ([#1108](https://github.com/supabase/supabase-flutter/issues/1108)). ([46b483f8](https://github.com/supabase/supabase-flutter/commit/46b483f83a70fb7785ef3bccca6849fa6b07852c))

## 2.6.2

 - Update a dependency to the latest release.

## 2.6.1

 - **FIX**(realtime_client): Prevent sending expired tokens ([#1095](https://github.com/supabase/supabase-flutter/issues/1095)). ([1bb034f0](https://github.com/supabase/supabase-flutter/commit/1bb034f0f82b03d629edc733688c8648cf01e5b9))
 - **FIX**(realtime_client): Consolidate realtime subscription for stream ([#1096](https://github.com/supabase/supabase-flutter/issues/1096)). ([4e351155](https://github.com/supabase/supabase-flutter/commit/4e3511551cb0d6da673fa5c4187f7ada2a1f8865))

## 2.6.0

 - **FIX**: Support custom access token ([#1073](https://github.com/supabase/supabase-flutter/issues/1073)). ([fc9ad2c9](https://github.com/supabase/supabase-flutter/commit/fc9ad2c94a02921ca8ced4564d9bcd8cde2c2397))
 - **FEAT**: Read-only access mode rpc ([#1081](https://github.com/supabase/supabase-flutter/issues/1081)). ([d0a04154](https://github.com/supabase/supabase-flutter/commit/d0a04154ff56d40d00e1c9282d8ba859681c7275))

## 2.5.0

 - **FEAT**: Add logging ([#1042](https://github.com/supabase/supabase-flutter/issues/1042)). ([d1ecabd7](https://github.com/supabase/supabase-flutter/commit/d1ecabd77881a0488d2d4b41ea5ee5abda6c5c35))

## 2.4.0

 - **FIX**: Better stream and access token management ([#1019](https://github.com/supabase/supabase-flutter/issues/1019)). ([4a8b6416](https://github.com/supabase/supabase-flutter/commit/4a8b641661da4ce9b6ddaea64793df58411809f7))
 - **FEAT**: Broadcast auth events to other tabs on web ([#1005](https://github.com/supabase/supabase-flutter/issues/1005)). ([8f473f1a](https://github.com/supabase/supabase-flutter/commit/8f473f1a99e0cbb9d570eb3fff0786ed5084351c))

## 2.3.0

 - **FIX**: Upgrade `web_socket_channel` for supporting `web: ^1.0.0` and therefore WASM compilation on web ([#992](https://github.com/supabase/supabase-flutter/issues/992)). ([7da68565](https://github.com/supabase/supabase-flutter/commit/7da68565a7aa578305b099d7af755a7b0bcaca46))
 - **FEAT**: Add third-party auth support ([#999](https://github.com/supabase/supabase-flutter/issues/999)). ([c68d44d1](https://github.com/supabase/supabase-flutter/commit/c68d44d10ac4bf8180e5b1833fe0e2bfa2c83515))

## 2.2.7

 - Update a dependency to the latest release.

## 2.2.6

 - Update a dependency to the latest release.

## 2.2.5

 - **FIX**: Add error messages for when the session or expiresAt was missing while making API requests.  ([#976](https://github.com/supabase/supabase-flutter/issues/976)). ([a25993cb](https://github.com/supabase/supabase-flutter/commit/a25993cbe5270c862023c23741fa0be048bb4731))

## 2.2.4

 - Update a dependency to the latest release.

## 2.2.3

 - Update a dependency to the latest release.

## 2.2.2

 - Update a dependency to the latest release.

## 2.2.1

 - Update a dependency to the latest release.

## 2.2.0

 - **FEAT**: Allow setting `timeout` of `RealtimeClient`. ([#932](https://github.com/supabase/supabase-flutter/issues/932)). ([dba8bae0](https://github.com/supabase/supabase-flutter/commit/dba8bae0c87209c8f900d753a1e15be7557a07dc))

## 2.1.3

 - Update a dependency to the latest release.

## 2.1.2

 - Update a dependency to the latest release.

## 2.1.1

 - Update a dependency to the latest release.

## 2.1.0

 - **FIX**: Don't send access token  in rest broadcast ([#881](https://github.com/supabase/supabase-flutter/issues/881)). ([01a10c97](https://github.com/supabase/supabase-flutter/commit/01a10c9708f6a9d4d2d2b0756009aa895c7238f6))
 - **FEAT**(gotrue,supabase_flutter): New auth token refresh algorithm ([#879](https://github.com/supabase/supabase-flutter/issues/879)). ([99931681](https://github.com/supabase/supabase-flutter/commit/9993168137f2e48279840c6c1b311ac7ac6138a6))

## 2.0.9

 - Update a dependency to the latest release.

## 2.0.8

 - **REFACTOR**: Deprecate `eventsPerSecond` on Realtime ([#838](https://github.com/supabase/supabase-flutter/issues/838)). ([42383873](https://github.com/supabase/supabase-flutter/commit/42383873a71bbfbecb971e752806241bfdcaa0c2))

## 2.0.7

 - Update a dependency to the latest release.

## 2.0.6

 - Update a dependency to the latest release.

## 2.0.5

 - Update a dependency to the latest release.

## 2.0.4

 - Update a dependency to the latest release.

## 2.0.3

 - Update a dependency to the latest release.

## 2.0.2

 - Update a dependency to the latest release.

## 2.0.1

 - Update a dependency to the latest release.

## 2.0.0

 - Graduate package to a stable release. See pre-releases prior to this version for changelog entries.

## 2.0.0-dev.4

 - **FIX**: realtime ordering on double ([#741](https://github.com/supabase/supabase-flutter/issues/741)). ([f20faef7](https://github.com/supabase/supabase-flutter/commit/f20faef710e4e730590543ccd0a7bafd072be2ff))
 - **REFACTOR**: make `schema` variable private and rename `useSchema()` to `schema()` ([#737](https://github.com/supabase/supabase-flutter/issues/737)). 

## 2.0.0-dev.3

 - Update a dependency to the latest release.

## 2.0.0-dev.2

- Update a dependency to the latest release.

## 2.0.0-dev.1

 - Update a dependency to the latest release.

## 2.0.0-dev.0

> Note: This release has breaking changes.

 - **FIX**: stream with a different schema ([#661](https://github.com/supabase/supabase-flutter/issues/661)). ([c8fc2482](https://github.com/supabase/supabase-flutter/commit/c8fc24828d4f36fed64453a53d1bb5b4ff918d32))
 - **FIX**(gotrue,supabase): allow refreshSession after exception ([#633](https://github.com/supabase/supabase-flutter/issues/633)). ([8853155f](https://github.com/supabase/supabase-flutter/commit/8853155fdaaec984818323b35718cb1c4c3ede4c))
 - **FEAT**(supabase_flutter): use SharedPreferences for access token ([#608](https://github.com/supabase/supabase-flutter/issues/608)). ([9d72a59d](https://github.com/supabase/supabase-flutter/commit/9d72a59d90434fa30dd3fe1b5f2cea42701eef2d))
 - **FEAT**(postgrest): immutability ([#600](https://github.com/supabase/supabase-flutter/issues/600)). ([95256697](https://github.com/supabase/supabase-flutter/commit/952566979dfae1e76ff9bac08354a729c0bd9514))
 - **DOCS**: update readme to v2 ([#647](https://github.com/supabase/supabase-flutter/issues/647)). ([514cefb4](https://github.com/supabase/supabase-flutter/commit/514cefb40afe65da17de6f54d7884e1a897aa22b))
 - **BREAKING** **REFACTOR**: rename is_ and in_ to isFilter and inFilter ([#646](https://github.com/supabase/supabase-flutter/issues/646)). ([1227394e](https://github.com/supabase/supabase-flutter/commit/1227394ed41913907d10bcafe59e3dbcea62e9e4))
 - **BREAKING** **REFACTOR**: create package specific configs ([#640](https://github.com/supabase/supabase-flutter/issues/640)). ([53cd3e09](https://github.com/supabase/supabase-flutter/commit/53cd3e0994d09c9818ab1aeac165522e5d80f04b))
 - **BREAKING** **REFACTOR**: many auth breaking changes ([#636](https://github.com/supabase/supabase-flutter/issues/636)). ([7782a587](https://github.com/supabase/supabase-flutter/commit/7782a58768e2e05b15510566dd171eac75331ac1))
 - **BREAKING** **REFACTOR**: use Dart 3 ([#598](https://github.com/supabase/supabase-flutter/issues/598)). ([02c4071a](https://github.com/supabase/supabase-flutter/commit/02c4071aaf2792d365792eed18ec65d09af4c247))
 - **BREAKING** **FIX**(supabase): make Supabase credentials private in `SupabaseClient` ([#649](https://github.com/supabase/supabase-flutter/issues/649)). ([fa341bfe](https://github.com/supabase/supabase-flutter/commit/fa341bfee883526a994bd61893aaba19bd521496))
 - **BREAKING** **FEAT**(postgrest): stronger type system for query building ([#624](https://github.com/supabase/supabase-flutter/issues/624)). ([951ce89e](https://github.com/supabase/supabase-flutter/commit/951ce89eced66afe88b6c406226823e1f7ced58e))
 - **BREAKING** **FEAT**: use Object? instead of dynamic ([#606](https://github.com/supabase/supabase-flutter/issues/606)). ([0c6caa00](https://github.com/supabase/supabase-flutter/commit/0c6caa00912bc73fc220110bdd9f3d69aaecb3ac))
 
## 1.11.11

 - Update a dependency to the latest release.

## 1.11.10

 - **FIX**: make Supabase client work in Dart Edge again ([#675](https://github.com/supabase/supabase-flutter/issues/675)). ([53530f22](https://github.com/supabase/supabase-flutter/commit/53530f222b1430debf40d0beb95f75f279d1830f))
 - **FIX**(gotrue,supabase): allow refreshSession after exception ([#633](https://github.com/supabase/supabase-flutter/issues/633)). ([8853155f](https://github.com/supabase/supabase-flutter/commit/8853155fdaaec984818323b35718cb1c4c3ede4c))

## 1.11.9

 - Update a dependency to the latest release.

## 1.11.8

 - Update a dependency to the latest release.

## 1.11.7

 - Update a dependency to the latest release.

## 1.11.6

 - Update a dependency to the latest release.

## 1.11.5

 - **FIX**(gotrue,supabase): allow refreshSession after exception ([#633](https://github.com/supabase/supabase-flutter/issues/633)). ([8853155f](https://github.com/supabase/supabase-flutter/commit/8853155fdaaec984818323b35718cb1c4c3ede4c))

## 1.11.4

 - Update a dependency to the latest release.

## 1.11.3

 - Update a dependency to the latest release.

## 1.11.2

 - Update a dependency to the latest release.

## 1.11.1

 - **FIX**(realtime_client,supabase): pass apikey as the initial access token for realtime client ([#596](https://github.com/supabase/supabase-flutter/issues/596)). ([af8e368b](https://github.com/supabase/supabase-flutter/commit/af8e368bdb0b2a07f9cf9806c854456f8e9d198e))

## 1.11.0

 - **FEAT**: add `logLevel` parameter to `RealtimeClientOptions` ([#592](https://github.com/supabase/supabase-flutter/issues/592)). ([76e9fc20](https://github.com/supabase/supabase-flutter/commit/76e9fc2067cc36e67c7bbaaed1fcad6281426f82))

## 1.10.0

 - **FEAT**(postgrest,supabase): add `useSchema()` method for making rest API calls on custom schema. ([#525](https://github.com/supabase/supabase-flutter/issues/525)). ([40a0f090](https://github.com/supabase/supabase-flutter/commit/40a0f09078bface9cb51cb0f7fe7bd6e1032b99b))

## 1.9.9

 - Update a dependency to the latest release.

## 1.9.8

 - **FIX**(supabase): get jwt on http call ([#540](https://github.com/supabase/supabase-flutter/issues/540)). ([e044d3ca](https://github.com/supabase/supabase-flutter/commit/e044d3caa2a0085804b7b4f39b050d25ab949083))

## 1.9.7

 - Update a dependency to the latest release.

## 1.9.6

 - Update a dependency to the latest release.

## 1.9.5

 - Update a dependency to the latest release.

## 1.9.4

 - Update a dependency to the latest release.

## 1.9.3

 - **REFACTOR**: bump minimum Dart SDK version to 2.17.0 ([#510](https://github.com/supabase/supabase-flutter/issues/510)). ([ed927ee0](https://github.com/supabase/supabase-flutter/commit/ed927ee061272f61c84ee3ee145bb4e8c0eae59a))
 - **FIX**(supabase): add stackTrace on stream exception ([#509](https://github.com/supabase/supabase-flutter/issues/509)). ([c8c3ace2](https://github.com/supabase/supabase-flutter/commit/c8c3ace2b70a2a789eb87dd2ca3437f5d98fd0f3))
 - **FIX**: Add errors from `.subscribe()` to `.stream()` streamController ([#506](https://github.com/supabase/supabase-flutter/issues/506)). ([a4cb4c53](https://github.com/supabase/supabase-flutter/commit/a4cb4c530330bf03aa37ae2521e6b6d2f3b96fbf))

## 1.9.2

 - **REFACTOR**(supabase): simplify functions url ([#496](https://github.com/supabase/supabase-flutter/issues/496)). ([21e9fc1b](https://github.com/supabase/supabase-flutter/commit/21e9fc1be2cd09f1626bc23de5b21f9a4b9609fe))

## 1.9.1

 - **FIX**: Update http dependency constraints ([#491](https://github.com/supabase/supabase-flutter/issues/491)). ([825d0737](https://github.com/supabase/supabase-flutter/commit/825d07375d873b2a56b31c7cc881cb3a4226a8fd))
 - **DOCS**(supabase): update comment docs on stream ([#482](https://github.com/supabase/supabase-flutter/issues/482)). ([5de84c24](https://github.com/supabase/supabase-flutter/commit/5de84c246740ba94ec2b91688ed5a108df9c0c7f))

## 1.9.0

 - **FEAT**: update dependency constraints to sdk < 4.0.0 ([#474](https://github.com/supabase/supabase-flutter/issues/474)). ([7894bc70](https://github.com/supabase/supabase-flutter/commit/7894bc70a154b68cb62507262470504188f32c06))

## 1.8.1

 - chore: move the repo into supabase-flutter monorepo

## [1.8.0]
- feat: make the headers property editable [#185](https://github.com/supabase/supabase-dart/pull/185)
  ```dart
  // Add custom headers using the `headers` setter
  supabase.headers = {'my-headers': 'my-value'};
  ```

## [1.7.0]
- feat: add async storage as parameter to support pkce flow [#190](https://github.com/supabase/supabase-dart/pull/190)
- fix: use onAuthStateChangeSync to set auth headers [#193](https://github.com/supabase/supabase-dart/pull/193)

## [1.6.4]
- fix: race condition for passing auth headers for rest client [#192](https://github.com/supabase/supabase-dart/pull/192)


## [1.6.3]
- fix: copy headers value on from() call [#189](https://github.com/supabase/supabase-dart/pull/189)

## [1.6.2]
- fix: handle onAuthStateChange errors silently [#187](https://github.com/supabase/supabase-dart/pull/187)
- fix: persist a single postgrest client [#186](https://github.com/supabase/supabase-dart/pull/186)

## [1.6.1]
- fix: update storage to v1.2.3
  - add `setAuth()` function
- fix: keep one storage and functions instance to persist auth [#182](https://github.com/supabase/supabase-dart/pull/182)

## [1.6.0]
- feat: update gotrue to v1.5.1
  - add support for `signInWithIdToken`
- feat: update functions_client to v1.1.0
  - add method parameter to invoke() to support all GET, POST, PUT, PATCH, DELETE methods

## [1.5.1]

- fix: reuse isolate for `.rpc()` call [#177](https://github.com/supabase/supabase-dart/pull/177)

## [1.5.0]

- feat: add `realtimeClientOptions` to SupabaseClient [#173](https://github.com/supabase/supabase-dart/pull/173)
- fix: add missing `options` parameter to rpc [#174](https://github.com/supabase/supabase-dart/pull/174)
- fix: update postgrest to v1.2.2
  - improve comment docs
  - deprecate `returning` parameter of `.delete()`
- fix: update storage to v1.2.2
  - properly parse content type 
## [1.4.0]

- feat: use single isolate for functions and postgrest and add `isolate` parameter to `SupabaseClient` [#169](https://github.com/supabase/supabase-dart/pull/169)
- fix: update gotrue to v1.4.1
  - `onAuthStateChanged` now emits the latest `AuthState`
  - downgrade minimum `collection` version to support wider range of Flutter SDK versions
- fix: update storage to v1.2.1
  - correct path parameter documentation


## [1.3.0]

- fix: handle update and delete on record that wasn't found properly using stream [#167](https://github.com/supabase/supabase-dart/pull/167)
- feat: update gotrue to v1.4.0
  - add support for [MFA](https://supabase.com/docs/guides/auth/auth-mfa)
    ```dart
    // Start the enrollment process for a new Multi-Factor Authentication (MFA) factor
    final res = await client.mfa
      .enroll(issuer: 'MyFriend', friendlyName: 'MyFriendName');

    // Prepares a challenge used to verify that a user has access to a MFA factor.
    final res = await client.mfa.challenge(factorId: factorId1);

    // Verifies a code against a challenge.
    final res = await client.mfa
            .verify(factorId: factorId1, challengeId: challengeId, code: getTOTP());
    ```
    Read more about MFA with Supabase [here](https://supabase.com/docs/guides/auth/auth-mfa)
  - paginate `admin.listUsers()`
    ```dart
    auth.admin.listUsers(page: 2, perPage: 10);
    ```
- feat: update postgrest to v1.2.1
- fix: update realtime to v1.0.2
  - export realtime presence
- feat: update storage to v1.2.0
  - add transform option to `createSignedUrl()`, `getPublicUrl()`, and `.download()` to transform images on the fly
    ```dart
    final signedUrl = await storage.from(newBucketName).createSignedUrl(uploadPath, 2000,
                transform: TransformOptions(
                  width: 100,
                  height: 100,
                ));
    final publicUrl = storage.from(bucket).getPublicUrl(path,
            transform: TransformOptions(width: 200, height: 300));
    final file = await storage.from(newBucketName).download(uploadPath,
            transform: TransformOptions(
              width: 200,
              height: 200,
            ));
    ```


## [1.2.0]

- feat: add storage retry option to enable storage to auto retry failed upload attempts [(#163)](https://github.com/supabase/supabase-dart/pull/163)
  ```dart
  // The following will initialize a supabase client that will retry failed uploads up to 25 times,
  // which is about 10 minutes of retrying.
  final supabase = SupabaseClient('Supabase_URL', 'Anon_key', storageRetryAttempts: 25);
  ```
- feat: update storage to v1.1.0
- feat: update gotrue to v1.2.0
  - add createUser(), deleteUser(), and listUsers() to admin methods.


## [1.1.2]

- fix: enable listening to the same stream multiple times [(#161)](https://github.com/supabase/supabase-dart/pull/161)

## [1.1.1]

- fix: update postgrest to v1.1.1
- fix: implement asyncMap and asyncExpand [(#159)](https://github.com/supabase/supabase-dart/pull/159)

## [1.1.0]

- fix: stream filter other than eq is not properly applied. [(#156)](https://github.com/supabase-community/supabase-dart/pull/156)
- fix: update examples [(#157)](https://github.com/supabase-community/supabase-dart/pull/157)
- feat: update gotrue to v1.1.1
  - fail to getSessionFromUrl throws error on `onAuthStateChange`
    ```dart
    supabase.onAuthStateChange.listen((data) {
      // handle auth state change here
    }, onError: (error) {
      // handle error here
    });
    ```
- feat: update postgrest to v1.1.0
  - feat: add generic types to `.select()`
    ```dart
    // data is `List<Map<String, dynamic>>`
    final data = await supabase.from<List<Map<String, dynamic>>>('users').select();

    // data is `Map<String, dynamic>`
    final data = await supabase.from<Map<String, dynamic>>('users').select().eq('id', myId).single();
    ```


## [1.0.1]

- fix: update sample code on readme.md

## [1.0.0]

- chore: v1.0.0 release 🚀
- BREAKING: set minimum SDK of Dart at 2.15.0 [(#150)](https://github.com/supabase-community/supabase-dart/pull/150)
- BREAKING: `.stream()` now takes a named parameter `primaryKey` instead of a positional argument. 
  ```dart
  supabase.from('my_table').stream(primaryKey: ['id']);
  ```
- feat: `.stream()` has 5 additional filters: `neq`, `gt`, `gte`, `lt`, `lte` [(#148)](https://github.com/supabase-community/supabase-dart/pull/148)
- chore: update postgrest to v1.0.0
- chore: update realtime to v1.0.0
- chore: update storage to v1.0.0
- chore: update functions to v1.0.0
- BREAKING: update gotrue to v1.0.0
  - `signUp()` now uses named parameters
  ```dart
    // Before
    final res = await supabase.auth.signUp('example@email.com', 'password');
    // After
    final res = await supabase.auth.signUp(email: 'example@email.com', password: 'password');
  ```
  - `signIn()` is split into different methods
  ```dart
    // Magic link signin
    // Before
    final res = await supabase.auth.signIn(email: 'example@email.com');
    // After
    final res = await supabase.auth.signInWithOtp(email: 'example@email.com');

    // Email and password signin
    // Before
    final res = await supabase.auth.signIn(email: 'example@email.com', password: 'password');
    // After
    final res = await supabase.auth.signInWithPassword(email: 'example@email.com', password: 'password');
  ``` 
  - `onAuthStateChange` is now a stream
  ```dart
    // Before
    supabase.auth.onAuthStateChange((event, session) {
      // ...
    });
    // After
    final subscription = supabase.auth.onAuthStateChange().listen((data) {
      final AuthChangeEvent event = data.event;
      final Session? session = data.session;
    });
    // Don't forget to cancel the subscription when you're done
    subscription.cancel();
  ```
  - `update()` is renamed to `updateUser()`
  ```dart
    // Before
    final res = await supabase.auth.update(
        UserAttributes(
          email: 'new@email.com',
          data: {
            'username': 'new_username',
          },
        ),
    );
    // After
    final res = await supabase.auth.updateUser(
        UserAttributes(
          email: 'new@email.com',
          data: {
            'username': 'new_username',
          },
        ),
    );
  ```

## [1.0.0-dev.9]

- fix: update realtime to [v1.0.0-dev.5](https://github.com/supabase-community/realtime-dart/blob/main/CHANGELOG.md#100-dev5)
  - fix: sends null for access_token when not signed in [(#53)](https://github.com/supabase-community/realtime-dart/pull/53)

## [1.0.0-dev.8]

- fix: recreate a `PostgrestClient` with proper auth headers when calling `.rpc()` [(#143)](https://github.com/supabase-community/supabase-dart/pull/143)
- fix: allow custom headers to be set for `SupabaseClient` [(#144)](https://github.com/supabase-community/supabase-dart/pull/144)
- fix: stream error will emit the entire exception and the stack trace [(#145)](https://github.com/supabase-community/supabase-dart/pull/145)
- fix: update realtime to [v1.0.0-dev.4](https://github.com/supabase-community/realtime-dart/blob/main/CHANGELOG.md#100-dev4)
  - fix: bug where it throws exception when listening to postgres changes on old version of realtime server

## [1.0.0-dev.7]

- BREAKING: update relatime to [v1.0.0-dev.3](https://github.com/supabase-community/realtime-dart/blob/main/CHANGELOG.md#100-dev3)
  - update payload shape on old version of realtime server to match the new version
- fix: update gotrue to [v1.0.0-dev.4](https://github.com/supabase-community/gotrue-dart/blob/main/CHANGELOG.md#100-dev4)
  - fix: encoding issue with some languages
- fix: update postgrest to [v1.0.0-dev.4](https://github.com/supabase-community/postgrest-dart/blob/master/CHANGELOG.md#100-dev4)
  - fix: update insert documentation to reflect new `returning` behavior

## [1.0.0-dev.6]

- fix: `.stream()` method typing issue

## [1.0.0-dev.5]

- BREAKING: update realtime to [v1.0.0-dev.2](https://github.com/supabase-community/realtime-dart/blob/main/CHANGELOG.md#100-dev2)
- deprecated: `.execute()` and `.stream()` can be used without it
- BREAKING: filters on `.stream()` no longer takes the realtime syntax. `.eq()` method should be used to apply `eq` filter on `.stream()`. 
```dart
// before
supabase.from('my_table:title=eq.Supabase')
  .stream(['id'])
  .order('created_at')
  .limit(10)
  .execute()
  .listen((payload) {
    // do something with payload here
  });

// now
supabase.from('my_table')
  .stream(['id'])
  .eq('title', 'Supabase')
  .order('created_at')
  .limit(10)
  .listen((payload) {
    // do something with payload here
  });
```

## [1.0.0-dev.4]

- fix: update storage to [v1.0.0-dev.3](https://github.com/supabase-community/storage-dart/blob/main/CHANGELOG.md#100-dev3)
- fix: add `web_socket_channel` to dev dependencies since it is used in tests
- fix: add basic `postgrest` test
- BREAKING: update gotrue to [v1.0.0-dev.3](https://github.com/supabase-community/gotrue-dart/blob/main/CHANGELOG.md#100-dev3)

## [1.0.0-dev.3]

- fix: export storage types
- BREAKING: update postgrest to [v1.0.0-dev.2](https://github.com/supabase-community/postgrest-dart/blob/master/CHANGELOG.md#100-dev2)
- BREAKING: update gotrue to [v1.0.0-dev.2](https://github.com/supabase-community/gotrue-dart/blob/main/CHANGELOG.md#100-dev2)
- feat: update storage to [v1.0.0-dev.2](https://github.com/supabase-community/storage-dart/blob/main/CHANGELOG.md#100-dev2)

## [1.0.0-dev.2]

- feat: custom http client

## [1.0.0-dev.1]

- BREAKING: update postgrest to [v1.0.0-dev.1](https://github.com/supabase-community/postgrest-dart/blob/master/CHANGELOG.md#100-dev1)
- BREAKING: update gotrue to [v1.0.0-dev.1](https://github.com/supabase-community/gotrue-dart/blob/main/CHANGELOG.md#100-dev1)
- BREAKING: update storage to [v1.0.0-dev.1](https://github.com/supabase-community/storage-dart/blob/main/CHANGELOG.md#100-dev1)
- BREAKING: update functions to [v1.0.0-dev.1](https://github.com/supabase-community/functions-dart/blob/main/CHANGELOG.md#100-dev1)

## [0.3.6]

- fix: Calling postgrest endpoints within realtime callback throws exception
- feat: update gotrue to [v0.2.3](https://github.com/supabase-community/gotrue-dart/blob/main/CHANGELOG.md#023)

## [0.3.5]

- fix: update gotrue to [v0.2.2+1](https://github.com/supabase-community/gotrue-dart/blob/main/CHANGELOG.md#0221)
- feat: update postgrest to [v0.1.11](https://github.com/supabase-community/postgrest-dart/blob/master/CHANGELOG.md#0111)
- fix: flaky test on stream()

## [0.3.4+1]

- fix: export type, `SupabaseRealtimePayload`

## [0.3.4]

- fix: update gotrue to [v0.2.2](https://github.com/supabase-community/gotrue-dart/blob/main/CHANGELOG.md#022)

## [0.3.3]

- feat: update gotrue to[v0.2.1](https://github.com/supabase-community/gotrue-dart/blob/main/CHANGELOG.md#021)
- fix: update postgrest to[0.1.10+1](https://github.com/supabase-community/postgrest-dart/blob/master/CHANGELOG.md#01101)

## [0.3.2]

- feat: update postgrest to [v0.1.10](https://github.com/supabase-community/postgrest-dart/blob/master/CHANGELOG.md#0110)
- fix: update functions_client to [v0.0.1-dev.4](https://github.com/supabase-community/functions-dart/blob/main/CHANGELOG.md#001-dev4)

## [0.3.1+1]

- feat: exporting classes of functions_client

## [0.3.1]

- feat: add functions support

## [0.3.0]

- BREAKING: update gotrue_client to [v0.2.0](https://github.com/supabase-community/gotrue-dart/blob/main/CHANGELOG.md#020)

## [0.2.15]

- chore: update gotrue_client to v0.1.6

## [0.2.14]

- chore: update gotrue_client to v0.1.5
- chore: update postgrest to v0.1.9
- chore: update realtime_client to v0.1.15
- chore: update storage_client to v0.0.6+2

## [0.2.13]

- chore: update realtime_client to v0.1.14

## [0.2.12]

- fix: changedAccessToken never initialized error when changing account
- fix: stream replaces the correct row

## [0.2.11]

- feat: listen for auth event and handle token changed
- chore: update gotrue to v0.1.3
- chore: update realtime_client to v0.1.13
- fix: use PostgrestFilterBuilder type for rpc
- docs: correct stream method documentation

## [0.2.10]

- fix: type 'Null' is not a subtype of type 'List<dynamic>' in type cast

## [0.2.9]

- feat: add user_token when creating realtime channel subscription
- fix: typo on Realtime data as Stream on readme.md

## [0.2.8]

- chore: update gotrue to v0.1.2
- chore: update storage_client to v0.0.6
- fix: cleanup imports in `supabase_stream_builder` to remove analysis error

## [0.2.7]

- chore: update postgrest to v0.1.8

## [0.2.6]

- chore: add `X-Client-Info` header
- chore: update gotrue to v0.1.1
- chore: update postgrest to v0.1.7
- chore: update realtime_client to v0.1.11
- chore: update storage_client to v0.0.5

## [0.2.5]

- chore: update realtime_client to v0.1.10

## [0.2.4]

- chore: update postgrest to v0.1.6

## [0.2.3]

- chore: update realtime_client to v0.1.9

## [0.2.2]

- fix: bug where `stream()` tries to emit data when `StreamController` is closed

## [0.2.1]

- chore: update realtime_client to v0.1.8

## [0.2.0]

- feat: added `stream()` method to listen to realtime updates as stream

## [0.1.0]

- chore: update gotrue to v0.1.0
- feat: add phone auth

## [0.0.8]

- chore: update postgrest to v0.1.5
- chore: update storage_client to v0.0.4

## [0.0.7]

- chore: update realtime_client to v0.1.7

## [0.0.6]

- chore: update realtime_client to v0.1.6

## [0.0.5]

- chore: update realtime_client to v0.1.5

## [0.0.4]

- chore: update realtime_client to v0.1.4

## [0.0.3]

- chore: update storage_client to v0.0.3

## [0.0.2]

- chore: update gotrue to v0.0.7
- chore: update postgrest to v0.1.4
- chore: update storage_client to v0.0.2

## [0.0.1]

- chore: update storage_client to v0.0.1
- Initial Release

## [0.0.1-dev.27]

- chore: update realtime to v0.1.3

## [0.0.1-dev.26]

- chore: update gotrue to v0.0.6

## [0.0.1-dev.25]

- chore: update realtime to v0.1.2

## [0.0.1-dev.24]

- fix: export postgrest classes

## [0.0.1-dev.23]

- chore: update realtime to v0.1.1

## [0.0.1-dev.22]

- chore: update gotrue to v0.0.5

## [0.0.1-dev.21]

- chore: update realtime to v0.1.0

## [0.0.1-dev.20]

- chore: update gotrue to v0.0.4

## [0.0.1-dev.19]

- chore: update gotrue to v0.0.3

## [0.0.1-dev.18]

- chore: update gotrue to v0.0.2
- chore: update postgrest to v0.1.3
- chore: update storage_client to v0.0.1-dev.3

## [0.0.1-dev.17]

- chore: update realtime to v0.0.9
- chore: update postgrest to v0.1.2

## [0.0.1-dev.16]

- chore: update storage_client to v0.0.1-dev.2
- chore: update gotrue to v0.0.1

## [0.0.1-dev.15]

- chore: update postgrest to v0.1.1
- chore: update gotrue to v0.0.1-dev.11

## [0.0.1-dev.14]

- refactor: use storage_client package v0.0.1-dev.1

## [0.0.1-dev.13]

- fix: package dependencies

## [0.0.1-dev.12]

- feat: implement Storage API
- chore: update postgrest to v0.1.0
- chore: update gotrue to v0.0.1-dev.10

## [0.0.1-dev.11]

- fix: aligned exports with supabase-js

## [0.0.1-dev.10]

- chore: migrate to null-safety

## [0.0.1-dev.9]

- fix: rpc to return PostgrestTransformBuilder
- chore: update postgrest to v0.0.7
- chore: expose gotrue User as AuthUser
- chore: expose 'RealtimeSubscription'
- chore: update lib description

## [0.0.1-dev.8]

- fix: rpc method missing param name

## [0.0.1-dev.8]

- chore: update postgrest ^0.0.6

## [0.0.1-dev.6]

- chore: update gotrue v0.0.1-dev.7
- chore: update realtime_client v0.0.7

## [0.0.1-dev.5]

- refactor: SupabaseRealtimePayload variable names

## [0.0.1-dev.4]

- fix: export SupabaseEventTypes
- chore: include realtime supscription code in example

## [0.0.1-dev.3]

- fix: SupabaseRealtimeClient client and payload parsing bug
- update: realtime_client to v0.0.5

## [0.0.1-dev.2]

- fix: builder method not injecting table in the url

## [0.0.1-dev.1]

- Initial pre-release.
