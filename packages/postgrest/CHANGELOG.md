## 3.0.0-dev.23

> Note: This release has breaking changes.

 - **FIX**(postgrest): quote an embed null check on a relation keyed as a request option ([#2409](https://github.com/supabase/supabase-flutter/issues/2409)). ([6947e0aa](https://github.com/supabase/supabase-flutter/commit/6947e0aa26361fb6249e9da8ccba2bc823437988))
 - **FIX**(postgrest): quote a filter column that PostgREST reads as a request option ([#2405](https://github.com/supabase/supabase-flutter/issues/2405)). ([eee0d33a](https://github.com/supabase/supabase-flutter/commit/eee0d33a2a7b608b81dfdce95c33f61c0265ec50))
 - **BREAKING** **FIX**(supabase_typegen): read a JSON column as PostgrestJson on the full row ([#2390](https://github.com/supabase/supabase-flutter/issues/2390)). ([568048fe](https://github.com/supabase/supabase-flutter/commit/568048fe278d9295abc81d97b3a79077688e7555))

## 3.0.0-dev.22

> Note: This release has breaking changes.

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))
 - **FIX**(postgrest): return the plan of explain() after maybeSingle() ([#2359](https://github.com/supabase/supabase-flutter/issues/2359)). ([bf2b6d07](https://github.com/supabase/supabase-flutter/commit/bf2b6d07b414a8dcf04a149e15363853222eba42))
 - **FIX**(postgrest): read the result of an rpc typed as a list of scalars ([#2376](https://github.com/supabase/supabase-flutter/issues/2376)). ([409a5e7e](https://github.com/supabase/supabase-flutter/commit/409a5e7e04ce679496f48e0d51cf1de570515bbf))
 - **BREAKING** **FEAT**: align PostgREST and Storage automatic retry with the auto_retry specs ([#2379](https://github.com/supabase/supabase-flutter/issues/2379)). ([0d4ea14e](https://github.com/supabase/supabase-flutter/commit/0d4ea14eed98e256bee3e0b4ffff0b49c1d0038f))

## 3.0.0-dev.21

 - **FIX**(postgrest): retry a 503 or 520 whose body fails to arrive ([#2346](https://github.com/supabase/supabase-flutter/issues/2346)). ([a17ffbd2](https://github.com/supabase/supabase-flutter/commit/a17ffbd239e60101a374a64cd8aded8c09967fc2))
 - **FIX**: let a custom X-Client-Info in any casing replace the default ([#2337](https://github.com/supabase/supabase-flutter/issues/2337)). ([c1a5b413](https://github.com/supabase/supabase-flutter/commit/c1a5b413276cdd5684a3159776ff6aacf654b289))

## 3.0.0-dev.20

> Note: This release has breaking changes.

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

## 3.0.0-dev.19

> Note: This release has breaking changes.

 - **FIX**(postgrest): read a whole number result of rpc<double> as a double ([#2228](https://github.com/supabase/supabase-flutter/issues/2228)). ([c4f0aa80](https://github.com/supabase/supabase-flutter/commit/c4f0aa80972e6e806dee6d6e72a56bd2ca17c66a))
 - **FIX**(postgrest): send null and nested list elements of filters as array literals ([#2212](https://github.com/supabase/supabase-flutter/issues/2212)). ([0031f9f6](https://github.com/supabase/supabase-flutter/commit/0031f9f6fbe7ff6318955af410065542899a15fc))
 - **FIX**(postgrest): send no columns parameter when bulk rows have no keys ([#2209](https://github.com/supabase/supabase-flutter/issues/2209)). ([7120bfb6](https://github.com/supabase/supabase-flutter/commit/7120bfb639cf98cf7d28edf46b9044cc2badb40b))
 - **FEAT**(postgrest): let generated write types set a column to the server's current time ([#2217](https://github.com/supabase/supabase-flutter/issues/2217)). ([a9d7614e](https://github.com/supabase/supabase-flutter/commit/a9d7614e6cb8d9975691d286192d8b7897e663e6))
 - **BREAKING** **FEAT**(supabase): originate a trace context when no trace is active ([#1978](https://github.com/supabase/supabase-flutter/issues/1978)). ([dab9836c](https://github.com/supabase/supabase-flutter/commit/dab9836c3eb62b195e2c6cdd8f6ce76cd6c8fdaa))

## 3.0.0-dev.18

> Note: This release has breaking changes.

 - **FIX**(postgrest): send rpc(get: true) as a POST when an argument cannot be a query parameter ([#2152](https://github.com/supabase/supabase-flutter/issues/2152)). ([e0e13357](https://github.com/supabase/supabase-flutter/commit/e0e133576d9c00899353a42818d1ef80e25a6c54))
 - **DOCS**: remove constructor dartdocs that only restate the class ([#2153](https://github.com/supabase/supabase-flutter/issues/2153)). ([395a49b6](https://github.com/supabase/supabase-flutter/commit/395a49b66d478f2c17b440979ed9de4f0417b235))
 - **BREAKING** **FIX**: keep request queries out of exception text and personal data out of toString ([#2166](https://github.com/supabase/supabase-flutter/issues/2166)). ([fa447c92](https://github.com/supabase/supabase-flutter/commit/fa447c9291f2e038c8e9e41a71cfc257d04792c6))
 - **BREAKING** **FIX**(realtime): make RealtimeChannel type safe, including its broadcast and Postgres change API ([#2161](https://github.com/supabase/supabase-flutter/issues/2161)). ([9881a389](https://github.com/supabase/supabase-flutter/commit/9881a38922040b8764da55681bb05f996f078439))
 - **BREAKING** **FIX**: keep caller values inside their URL path segment ([#2164](https://github.com/supabase/supabase-flutter/issues/2164)). ([cfe0939f](https://github.com/supabase/supabase-flutter/commit/cfe0939f3f847852e71276bd0ebd7a28439c5096))

## 3.0.0-dev.17

> Note: This release has breaking changes.

 - **FEAT**(typegen): generate typed getters for partial rows ([#2138](https://github.com/supabase/supabase-flutter/issues/2138)). ([48e0e47c](https://github.com/supabase/supabase-flutter/commit/48e0e47c01500a7800f350c2b9e456dbef6d0941))
 - **FEAT**(typegen): name the extensions a show import needs ([#2139](https://github.com/supabase/supabase-flutter/issues/2139)). ([efe9e947](https://github.com/supabase/supabase-flutter/commit/efe9e947baabb316b13fab746e36ceb5ab5dcd13))
 - **FEAT**(postgrest): construct a PostgrestPartialRow outside a query ([#2132](https://github.com/supabase/supabase-flutter/issues/2132)). ([1fc7500c](https://github.com/supabase/supabase-flutter/commit/1fc7500c0d0200eb7753a6e75eb35d6f08fe371d))
 - **BREAKING** **FEAT**(typegen): null writes SQL NULL in generated Insert/Update types and RPC arguments ([#2147](https://github.com/supabase/supabase-flutter/issues/2147)). ([53e34797](https://github.com/supabase/supabase-flutter/commit/53e347976ff7768f3926b139a41e6b713b1a12f4))

## 3.0.0-dev.16

> Note: This release has breaking changes.

 - **FIX**(postgrest): explain a maybeSingle() function call that returns no row object ([#2116](https://github.com/supabase/supabase-flutter/issues/2116)). ([d7eb4936](https://github.com/supabase/supabase-flutter/commit/d7eb4936613840b661f1b97c2a892f40c19c9c1d))
 - **FIX**(postgrest): count the rows of a maybeSingle() read from Content-Range ([#2113](https://github.com/supabase/supabase-flutter/issues/2113)). ([e19c2626](https://github.com/supabase/supabase-flutter/commit/e19c2626ed665aa5565f1c58cc1cc09bccc1897d))
 - **BREAKING** **FIX**(postgrest): remove defaultToNull from the typed insert and upsert methods ([#2106](https://github.com/supabase/supabase-flutter/issues/2106)). ([886f3d05](https://github.com/supabase/supabase-flutter/commit/886f3d05f43615aef6881a81cd264c1b4f1467f8))

## 3.0.0-dev.15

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

## 3.0.0-dev.14

> Note: This release has breaking changes.

 - **FEAT**(postgrest): filter inside an embed, add requiring and relation isNull on the typed surface ([#2061](https://github.com/supabase/supabase-flutter/issues/2061)). ([a9537321](https://github.com/supabase/supabase-flutter/commit/a9537321592a8be6d58b4205e4bc037428776c80))
 - **BREAKING** **FEAT**(postgrest): a dedicated type for json and jsonb columns ([#2063](https://github.com/supabase/supabase-flutter/issues/2063)). ([fe3cbec3](https://github.com/supabase/supabase-flutter/commit/fe3cbec34cad3909040d4d471cbf79d13baf9fc1))

## 3.0.0-dev.13

> Note: This release has breaking changes.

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

## 3.0.0-dev.12

 - **FEAT**(supabase): add typed onTableChanges for postgres changes ([#2003](https://github.com/supabase/supabase-flutter/issues/2003)). ([74e9870b](https://github.com/supabase/supabase-flutter/commit/74e9870b8768bc42d6a93d88dbc5fecbef1417c1))
 - **FEAT**(postgrest): select every column alongside embeds in selectOnly ([#2004](https://github.com/supabase/supabase-flutter/issues/2004)). ([c9e6f4b8](https://github.com/supabase/supabase-flutter/commit/c9e6f4b8222d4f755ac74d5540f9ad5ea25aed63))
 - **FEAT**(postgrest): count the rows of a to-many relation without aggregates ([#2005](https://github.com/supabase/supabase-flutter/issues/2005)). ([511cfb57](https://github.com/supabase/supabase-flutter/commit/511cfb5767e55ad00f913b2619f6b0b64aa26196))
 - **DOCS**(postgrest): correct the aggregate setting, read inference and stale migration notes ([#2002](https://github.com/supabase/supabase-flutter/issues/2002)). ([e8c4ed0e](https://github.com/supabase/supabase-flutter/commit/e8c4ed0e4bf1c8b1df436270352bcf56dde23df7))

## 3.0.0-dev.11

> Note: This release has breaking changes.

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

## 3.0.0-dev.10

> Note: This release has breaking changes.

 - **FIX**: honor Retry-After and abort signals in retries, and share one retry loop ([#1929](https://github.com/supabase/supabase-flutter/issues/1929)). ([7b74d7e5](https://github.com/supabase/supabase-flutter/commit/7b74d7e5cd994ecf68d8595b59a5119d049424db))
 - **FIX**(postgrest): encode null, nested list and map values in rpc GET parameters ([#1926](https://github.com/supabase/supabase-flutter/issues/1926)). ([6c39e248](https://github.com/supabase/supabase-flutter/commit/6c39e2484f101cbe976eb4690bae4dcf54eb66be))
 - **BREAKING** **REFACTOR**: remove SupabaseClientPlugin and the public PostgrestTableExecutor ([#1939](https://github.com/supabase/supabase-flutter/issues/1939)). ([d5da36c0](https://github.com/supabase/supabase-flutter/commit/d5da36c01a9d03b111d9e46c1063017c2ad38dcd))
 - **BREAKING** **FEAT**(postgrest): order and limit inside a to-many embed on the typed surface ([#1960](https://github.com/supabase/supabase-flutter/issues/1960)). ([973de4f9](https://github.com/supabase/supabase-flutter/commit/973de4f9b66237239f774bbdd00b8c0f8f4ffecd))
 - **BREAKING** **FEAT**(postgrest): make rpc a PostgrestRpc getter with typed entry points ([#1958](https://github.com/supabase/supabase-flutter/issues/1958)). ([08392a90](https://github.com/supabase/supabase-flutter/commit/08392a9005cf5aa49f20724bffd0c9a76f9fe931))
 - **BREAKING** **FEAT**: make the request timeout an idle timeout and add it to auth, storage and functions ([#1938](https://github.com/supabase/supabase-flutter/issues/1938)). ([e312f31a](https://github.com/supabase/supabase-flutter/commit/e312f31a5e5d013b334c941bd66804521d783e41))
 - **BREAKING** **FEAT**: wrap transport failures and bring realtime into the SupabaseException hierarchy ([#1928](https://github.com/supabase/supabase-flutter/issues/1928)). ([c090fc98](https://github.com/supabase/supabase-flutter/commit/c090fc98bcb96bc9019df2ffbe3d3c40b8f3f759))

## 3.0.0-dev.9

> Note: This release has breaking changes.

 - **REFACTOR**: define shared HTTP header names in supabase_common ([#1917](https://github.com/supabase/supabase-flutter/issues/1917)). ([625d7c7c](https://github.com/supabase/supabase-flutter/commit/625d7c7c15c4c8ceb670e5ff7e9c5d18b42daa4f))
 - **FIX**(postgrest): key long JSON paths by a SHA-256 digest of the expression ([#1924](https://github.com/supabase/supabase-flutter/issues/1924)). ([7e91e7e3](https://github.com/supabase/supabase-flutter/commit/7e91e7e3ecdb1fe5fa7cfc24e7e3944af3e8b4cb))
 - **FIX**(postgrest): read a JSON path ending in an array index under the key PostgREST answers with ([#1915](https://github.com/supabase/supabase-flutter/issues/1915)). ([cb12a186](https://github.com/supabase/supabase-flutter/commit/cb12a1861e7eb2fc61221d85898468954ec31e85))
 - **FIX**(postgrest): strip nulls on plain and single() responses ([#1910](https://github.com/supabase/supabase-flutter/issues/1910)). ([37c29c9a](https://github.com/supabase/supabase-flutter/commit/37c29c9a18df8bd5cbf9da564acb137c209b98f9))
 - **FEAT**(postgrest): add computed fields and computed relationships to the typed table surface ([#1905](https://github.com/supabase/supabase-flutter/issues/1905)). ([69e46365](https://github.com/supabase/supabase-flutter/commit/69e4636557617f2ea6c85fba1e69fc0f56b5ec76))
 - **FEAT**(postgrest): add retry, requestTimeout, abortSignal and setHeader to the typed builders ([#1907](https://github.com/supabase/supabase-flutter/issues/1907)). ([e7ab358f](https://github.com/supabase/supabase-flutter/commit/e7ab358f8f0c91e86a5f8cb4aa9c53d1c598a3c9))
 - **BREAKING** **FIX**(postgrest): order() no longer forces NULLS LAST by default ([#1912](https://github.com/supabase/supabase-flutter/issues/1912)). ([3632d11a](https://github.com/supabase/supabase-flutter/commit/3632d11a6a09715fc6199e5378822a2844231886))
 - **BREAKING** **FEAT**(postgrest): require a filter or all() on typed update() and delete() ([#1913](https://github.com/supabase/supabase-flutter/issues/1913)). ([4705528d](https://github.com/supabase/supabase-flutter/commit/4705528d75c20af6fd919d60ae2c3c990bff8f81))
 - **BREAKING** **FEAT**(supabase): add negated filters and column selection to stream() ([#1909](https://github.com/supabase/supabase-flutter/issues/1909)). ([4411c7fc](https://github.com/supabase/supabase-flutter/commit/4411c7fc9475008a55cdb3a4c9c4cd87a122e446))

## 3.0.0-dev.8

> Note: This release has breaking changes.

 - **FIX**(postgrest): keep a client-level Prefer header on writes ([#1886](https://github.com/supabase/supabase-flutter/issues/1886)). ([7b2027ae](https://github.com/supabase/supabase-flutter/commit/7b2027ae519311e6176ad327c1d9431d3514ce28))
 - **FEAT**(postgrest): type the embedded rows of a relation ([#1891](https://github.com/supabase/supabase-flutter/issues/1891)). ([0281f352](https://github.com/supabase/supabase-flutter/commit/0281f3527490df26bf6ae28a5a09566a129e57c9))
 - **FEAT**(postgrest): select several columns of an embed ([#1890](https://github.com/supabase/supabase-flutter/issues/1890)). ([8741aae6](https://github.com/supabase/supabase-flutter/commit/8741aae62b54ecef919729cc92a2f5a561966e7a))
 - **FEAT**(supabase): surface the server request id on exceptions ([#1885](https://github.com/supabase/supabase-flutter/issues/1885)). ([e28a6ad3](https://github.com/supabase/supabase-flutter/commit/e28a6ad3db192a186e427724d1b50a8ffdaa51bc))
 - **BREAKING** **FEAT**(postgrest): type a partial select as a partial row instead of the full row ([#1897](https://github.com/supabase/supabase-flutter/issues/1897)). ([9378ac89](https://github.com/supabase/supabase-flutter/commit/9378ac891afb573f80992cea00dfb0efd73f583e))

## 3.0.0-dev.7

> Note: This release has breaking changes.

 - **FIX**(postgrest): escape reserved characters in quantified pattern lists ([#1869](https://github.com/supabase/supabase-flutter/issues/1869)). ([8871b84b](https://github.com/supabase/supabase-flutter/commit/8871b84bff342083be1cc788c303f56577e8da2f))
 - **BREAKING** **FEAT**(typegen): map date, time and interval columns to PostgrestDate, PostgrestTime and PostgrestInterval ([#1875](https://github.com/supabase/supabase-flutter/issues/1875)). ([443190b2](https://github.com/supabase/supabase-flutter/commit/443190b2a0332d09e2eea2cf591d00e89646a1dc))
 - **BREAKING** **FEAT**(typegen): map pgvector columns to List<double> instead of Object? ([#1873](https://github.com/supabase/supabase-flutter/issues/1873)). ([74a957fd](https://github.com/supabase/supabase-flutter/commit/74a957fdf04968a0e7f9bbc43bdeb9f1b5dbca8a))

## 3.0.0-dev.6

> Note: This release has breaking changes.

 - **REFACTOR**: prune redundant comments that restate the code below them ([#1852](https://github.com/supabase/supabase-flutter/issues/1852)). ([465b18ea](https://github.com/supabase/supabase-flutter/commit/465b18ea11bd6128e548cb9a55c35757feb6f041))
 - **BREAKING** **FIX**(typegen): map bytea columns to Uint8List instead of String ([#1866](https://github.com/supabase/supabase-flutter/issues/1866)). ([2bb3ff02](https://github.com/supabase/supabase-flutter/commit/2bb3ff027968c4a590182876da03822a4104a375))
 - **BREAKING** **FIX**(postgrest): disallow filters chained after insert() and upsert() ([#1865](https://github.com/supabase/supabase-flutter/issues/1865)). ([86621a3f](https://github.com/supabase/supabase-flutter/commit/86621a3f76f84f01a9bb718667ee6e9b75093470))
 - **BREAKING** **FEAT**(postgrest): execute typed table builders through a PostgrestTableExecutor and add SupabaseClientPlugin ([#1857](https://github.com/supabase/supabase-flutter/issues/1857)). ([3ecb09b1](https://github.com/supabase/supabase-flutter/commit/3ecb09b1ad2013277282b5f0c694f2272132a355))
 - **BREAKING** **FEAT**(typegen): generate types for every exposed schema and route typed tables to their schema ([#1861](https://github.com/supabase/supabase-flutter/issues/1861)). ([6f9e716b](https://github.com/supabase/supabase-flutter/commit/6f9e716b9a55d8bf64ccad1829ee77bdbfc87caa))
 - **BREAKING** **FEAT**(postgrest): carry primary keys and relation columns on PostgrestTable and emit them from typegen ([#1859](https://github.com/supabase/supabase-flutter/issues/1859)). ([04ce54cf](https://github.com/supabase/supabase-flutter/commit/04ce54cfb96f64d69e1670522f2ef68183a7feb9))

## 3.0.0-dev.5

> Note: This release has breaking changes.

 - **FIX**(postgrest): build the typed transform builder with the row converter ([#1850](https://github.com/supabase/supabase-flutter/issues/1850)). ([b9dee7bf](https://github.com/supabase/supabase-flutter/commit/b9dee7bfdae57826aaa5b6e003af527baab0042b))
 - **FEAT**(postgrest): add csv, explain, head, dryRun, stripNulls, maxAffected and geojson to the typed transform builder ([#1848](https://github.com/supabase/supabase-flutter/issues/1848)). ([85fd4534](https://github.com/supabase/supabase-flutter/commit/85fd453407695f5841d18f6530f9c8060d9aee32))
 - **BREAKING** **FEAT**(postgrest): only accept the table's Insert and Update types on the typed builder ([#1849](https://github.com/supabase/supabase-flutter/issues/1849)). ([333cc5c3](https://github.com/supabase/supabase-flutter/commit/333cc5c3df57c76a40530437f8415b7621b761bd))

## 3.0.0-dev.4

 - **REFACTOR**(postgrest): build the typed builders on PostgrestBuilder<T> ([#1836](https://github.com/supabase/supabase-flutter/issues/1836)). ([08616c76](https://github.com/supabase/supabase-flutter/commit/08616c76197317ea187ea811746838114a3d95f6))

## 3.0.0-dev.3

> Note: This release has breaking changes.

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

## 3.0.0-dev.2

 - **FIX**(postgrest): enforce maybeSingle() client-side for all request methods ([#1779](https://github.com/supabase/supabase-flutter/issues/1779)). ([c360849d](https://github.com/supabase/supabase-flutter/commit/c360849d3790fc7597416e3168e5ad03fc8ec807))
 - **FEAT**: add typed table access with PostgrestTable and TableColumn ([#1634](https://github.com/supabase/supabase-flutter/issues/1634)). ([f0b9366d](https://github.com/supabase/supabase-flutter/commit/f0b9366da552f1f8edcc8f9e9345176e7188af43))
 - **FEAT**(postgrest): add an isUnknown filter method ([#1788](https://github.com/supabase/supabase-flutter/issues/1788)). ([448de1cd](https://github.com/supabase/supabase-flutter/commit/448de1cd32dadf0a8f4bbad57d1ded0aca2cd117))
 - **FEAT**(postgrest): add a notInFilter filter method ([#1762](https://github.com/supabase/supabase-flutter/issues/1762)). ([9965ecb4](https://github.com/supabase/supabase-flutter/commit/9965ecb43bd0a8befd9a5ce1a824db8c70d37020))
 - **DOCS**(postgrest): enable public_member_api_docs ([#1772](https://github.com/supabase/supabase-flutter/issues/1772)). ([41ed7da3](https://github.com/supabase/supabase-flutter/commit/41ed7da32ec02c300b373ee065fc2798631cbd79))

## 3.0.0-dev.1

> Note: This release has breaking changes.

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

## 2.9.1

 - **REFACTOR**(supabase_common): share the local stack test configuration ([#1640](https://github.com/supabase/supabase-flutter/issues/1640)). ([a08f06d3](https://github.com/supabase/supabase-flutter/commit/a08f06d3b746d1fa5e3cd17c3370fe10466cb69b))
 - **DOCS**(postgrest): document that order() defaults to descending ([#1637](https://github.com/supabase/supabase-flutter/issues/1637)). ([dc93d761](https://github.com/supabase/supabase-flutter/commit/dc93d7618328ba51e897dd2c4dc571668b2eb6b5))

## 2.9.0

 - **REFACTOR**: modernize dart syntax across client packages ([#1574](https://github.com/supabase/supabase-flutter/issues/1574)). ([b74fdfee](https://github.com/supabase/supabase-flutter/commit/b74fdfee05c90d40dd3f0676ca86bd92e6013c65))
 - **REFACTOR**: extract shared code into supabase_common package ([#1573](https://github.com/supabase/supabase-flutter/issues/1573)). ([46601bbb](https://github.com/supabase/supabase-flutter/commit/46601bbb80ca2f52929f8e0c2a6e5456d3e32360))
 - **FEAT**(postgrest): configurable auto-retry and request timeout ([#1560](https://github.com/supabase/supabase-flutter/issues/1560)). ([59d4b3af](https://github.com/supabase/supabase-flutter/commit/59d4b3af227e15a53208146a2930981526a39599))
 - **FEAT**(postgrest): abort requests ([#1368](https://github.com/supabase/supabase-flutter/issues/1368)). ([c267e4fa](https://github.com/supabase/supabase-flutter/commit/c267e4fa4128508492ddd35651842abee7b41a7e))
 - **FEAT**(database): add dryRun and stripNulls query modifiers ([#1559](https://github.com/supabase/supabase-flutter/issues/1559)). ([896bc1f7](https://github.com/supabase/supabase-flutter/commit/896bc1f71094fad8e390b47d50d5d424011749b0))

## 2.8.0

 - **FIX**(postgrest): override limit and offset instead of appending duplicates ([#1512](https://github.com/supabase/supabase-flutter/issues/1512)). ([f1c80d60](https://github.com/supabase/supabase-flutter/commit/f1c80d60113dc9a6cd37fd1fdb89b9eda25cf8a2))
 - **FEAT**(postgrest): add format option to explain() ([#1516](https://github.com/supabase/supabase-flutter/issues/1516)). ([e549d390](https://github.com/supabase/supabase-flutter/commit/e549d39021edc624ca422a18321f312cb95f5826))

## 2.7.4

 - **FIX**(postgrest): stop seeding Prefer header with an empty string ([#1505](https://github.com/supabase/supabase-flutter/issues/1505)). ([0a37f0d7](https://github.com/supabase/supabase-flutter/commit/0a37f0d746abf690151825a1de9f2c9c50322de7))

## 2.7.3

 - **FIX**(postgrest): escape quotes and backslashes in list filter values ([#1481](https://github.com/supabase/supabase-flutter/issues/1481)). ([66e4d139](https://github.com/supabase/supabase-flutter/commit/66e4d1399ea615abb1d58b468a4943e7c408ef2f))
 - **FIX**(postgrest): return structured error for non-JSON body on 2xx responses ([#1474](https://github.com/supabase/supabase-flutter/issues/1474)). ([2d7c9cf5](https://github.com/supabase/supabase-flutter/commit/2d7c9cf5537f997baf733f0ee32d38303a6f752a))
 - **FIX**: correctness fixes across gotrue, postgrest, storage, supabase and supabase_flutter ([#1445](https://github.com/supabase/supabase-flutter/issues/1445)). ([bf31389d](https://github.com/supabase/supabase-flutter/commit/bf31389d4adb64bad92205015224882ccd75d48a))
 - **FIX**(postgrest): build a valid Prefer header in select() when none is set ([#1433](https://github.com/supabase/supabase-flutter/issues/1433)). ([871d39d5](https://github.com/supabase/supabase-flutter/commit/871d39d5213f776b6360ef65f69cec76a9fbf9a0))

## 2.7.2

 - **FIX**: raise min Dart SDK to 3.4.0 across all packages ([#1409](https://github.com/supabase/supabase-flutter/issues/1409)). ([311f883f](https://github.com/supabase/supabase-flutter/commit/311f883f73406b60a0e95ea05e3444a4bab80c5a))

## 2.7.1

 - **FIX**(postgrest): include caller frames in PostgrestException stack traces ([#1387](https://github.com/supabase/supabase-flutter/issues/1387)). ([716121a5](https://github.com/supabase/supabase-flutter/commit/716121a5c749bdf9fb9e07b6103a3f058fc4f79d))

## 2.7.0

 - **FIX**(types): improve JSON decoding resilience ([#1301](https://github.com/supabase/supabase-flutter/issues/1301)). ([1523f5d6](https://github.com/supabase/supabase-flutter/commit/1523f5d6dedb2f59af33f9783db84d27369ef10a))
 - **FIX**(postgrest): replace SCREAMING_SNAKE_CASE HTTP method constants with enum ([#1347](https://github.com/supabase/supabase-flutter/issues/1347)). ([13e8b39e](https://github.com/supabase/supabase-flutter/commit/13e8b39e791c85d532b078bccaaf9027b774e9c0))
 - **FEAT**(postgrest): add automatic retry for transient failures ([#1338](https://github.com/supabase/supabase-flutter/issues/1338)). ([fb1da8b2](https://github.com/supabase/supabase-flutter/commit/fb1da8b2e82208166fbc597532efe96824d8c14f))

## 2.6.0

 - **FEAT**(postgrest): add missing PostgREST v12 operators ([#1273](https://github.com/supabase/supabase-flutter/issues/1273)). ([f6270260](https://github.com/supabase/supabase-flutter/commit/f627026038344d6f2fdaa8ff8f7e0c968a8dad1b))

## 2.5.0

 - **FIX**(postgrest): URL replacement logic in query builder ([#1228](https://github.com/supabase/supabase-flutter/issues/1228)). ([908976c5](https://github.com/supabase/supabase-flutter/commit/908976c5d16ef1e8bea336f4981d2a2b3af06de1))
 - **FEAT**(postgrest): Implement maxAffected method ([#1226](https://github.com/supabase/supabase-flutter/issues/1226)). ([ae2d12d9](https://github.com/supabase/supabase-flutter/commit/ae2d12d91f234261760578a55c4ef9dc939fc551))

## 2.4.2

 - Update a dependency to the latest release.

## 2.4.1

 - **DOCS**: Fix typo for RPC docs ([#1105](https://github.com/supabase/supabase-flutter/issues/1105)). ([7c8c8630](https://github.com/supabase/supabase-flutter/commit/7c8c8630257984f429406b0d85a8601881712343))

## 2.4.0

 - **FEAT**: Read-only access mode rpc ([#1081](https://github.com/supabase/supabase-flutter/issues/1081)). ([d0a04154](https://github.com/supabase/supabase-flutter/commit/d0a04154ff56d40d00e1c9282d8ba859681c7275))

## 2.3.0

 - **FEAT**: Add logging ([#1042](https://github.com/supabase/supabase-flutter/issues/1042)). ([d1ecabd7](https://github.com/supabase/supabase-flutter/commit/d1ecabd77881a0488d2d4b41ea5ee5abda6c5c35))

## 2.2.0

 - **FEAT**: Add setHeader method on postgrest builder ([#1003](https://github.com/supabase/supabase-flutter/issues/1003)). ([efe8e5df](https://github.com/supabase/supabase-flutter/commit/efe8e5df7935b75b580e2ead01b9c08ac7b94c2c))

## 2.1.4

 - **FIX**: Upgrade `web_socket_channel` for supporting `web: ^1.0.0` and therefore WASM compilation on web ([#992](https://github.com/supabase/supabase-flutter/issues/992)). ([7da68565](https://github.com/supabase/supabase-flutter/commit/7da68565a7aa578305b099d7af755a7b0bcaca46))

## 2.1.3

 - Update a dependency to the latest release.

## 2.1.2

 - **FIX**(postgrest): Update parameter type of `isFilter()` to only allow boolean or null ([#920](https://github.com/supabase/supabase-flutter/issues/920)). ([0a3b73e0](https://github.com/supabase/supabase-flutter/commit/0a3b73e02f90ad8d05cf96bf91336a951982b800))
 - **FIX**(postgrest): Update parameter type of `match()` filter so that null values cannot be passed.  ([#919](https://github.com/supabase/supabase-flutter/issues/919)). ([0902124f](https://github.com/supabase/supabase-flutter/commit/0902124f7fa4b0fab07cc4b43a895914514fd04a))

## 2.1.1

 - **DOCS**(postgrest): Expand documentation for `contains` and `containedBy` methods ([#824](https://github.com/supabase/supabase-flutter/issues/824)). ([e241e766](https://github.com/supabase/supabase-flutter/commit/e241e7668e4e0bafd6612011fef730f9b99874bc))

## 2.1.0

 - **FIX**: Passing `null` to `not()` filter is now allowed ([#775](https://github.com/supabase/supabase-flutter/issues/775)). ([13f02286](https://github.com/supabase/supabase-flutter/commit/13f02286dc2d6fd1c1a30099bf540c436951f9a4))
 - **FEAT**(postgrest): Add `toJson()` method to `PostgrestException` to allow serialization ([#783](https://github.com/supabase/supabase-flutter/issues/783)). ([28c9819a](https://github.com/supabase/supabase-flutter/commit/28c9819a1af715d2711a896d6f9694a19dc24120))

## 2.0.1

 - **FIX**: enable filtering and tranformation on count with head ([#768](https://github.com/supabase/supabase-flutter/issues/768)). ([d66aaab6](https://github.com/supabase/supabase-flutter/commit/d66aaab66e5b0d437da4f49b6cdc2168dacf5582))

## 2.0.0

 - Graduate package to a stable release. See pre-releases prior to this version for changelog entries.

## 2.0.0-dev.2

 - **REFACTOR**: make `schema` variable private and rename `useSchema()` to `schema()` ([#737](https://github.com/supabase/supabase-flutter/issues/737)).

## 2.0.0-dev.1

> Note: This release has breaking changes.

 - **FIX**: issue where `.range()` not respecting the offset given. ([#722](https://github.com/supabase/supabase-flutter/issues/722)). ([e3541a46](https://github.com/supabase/supabase-flutter/commit/e3541a46d026e069122634b7a6e84be5b9f1deaf))
 - **FEAT**: adds geojson support for working with the PostGIS extension ([#721](https://github.com/supabase/supabase-flutter/issues/721)). ([60a25153](https://github.com/supabase/supabase-flutter/commit/60a2515391ab0c5abb205888dfa25a1ed744814e))
 - **FEAT**: adds `.explain()` for debugging performance issues on Supabase client generated queries.  ([#719](https://github.com/supabase/supabase-flutter/issues/719)). ([f6e41578](https://github.com/supabase/supabase-flutter/commit/f6e41578895ce31542120bd6c937014e17c4e72d))

## 2.0.0-dev.0

> Note: This release has breaking changes.

 - **FIX**: don't try to decode an empty body ([#631](https://github.com/supabase/supabase-flutter/issues/631)). ([ec13c88f](https://github.com/supabase/supabase-flutter/commit/ec13c88f78f116d41c06a8f97e49a13d78b90172))
 - **FEAT**(postgrest): immutability ([#600](https://github.com/supabase/supabase-flutter/issues/600)). ([95256697](https://github.com/supabase/supabase-flutter/commit/952566979dfae1e76ff9bac08354a729c0bd9514))
 - **DOCS**: update readme to v2 ([#647](https://github.com/supabase/supabase-flutter/issues/647)). ([514cefb4](https://github.com/supabase/supabase-flutter/commit/514cefb40afe65da17de6f54d7884e1a897aa22b))
 - **BREAKING** **REFACTOR**: rename is_ and in_ to isFilter and inFilter ([#646](https://github.com/supabase/supabase-flutter/issues/646)). ([1227394e](https://github.com/supabase/supabase-flutter/commit/1227394ed41913907d10bcafe59e3dbcea62e9e4))
 - **BREAKING** **REFACTOR**: many auth breaking changes ([#636](https://github.com/supabase/supabase-flutter/issues/636)). ([7782a587](https://github.com/supabase/supabase-flutter/commit/7782a58768e2e05b15510566dd171eac75331ac1))
 - **BREAKING** **REFACTOR**: use Dart 3 ([#598](https://github.com/supabase/supabase-flutter/issues/598)). ([02c4071a](https://github.com/supabase/supabase-flutter/commit/02c4071aaf2792d365792eed18ec65d09af4c247))
 - **BREAKING** **FEAT**(postgrest): stronger type system for query building ([#624](https://github.com/supabase/supabase-flutter/issues/624)). ([951ce89e](https://github.com/supabase/supabase-flutter/commit/951ce89eced66afe88b6c406226823e1f7ced58e))
 - **BREAKING** **FEAT**: use Object? instead of dynamic ([#606](https://github.com/supabase/supabase-flutter/issues/606)). ([0c6caa00](https://github.com/supabase/supabase-flutter/commit/0c6caa00912bc73fc220110bdd9f3d69aaecb3ac))
 
## 1.5.2

 - **FIX**: don't try to decode an empty body ([#631](https://github.com/supabase/supabase-flutter/issues/631)). ([ec13c88f](https://github.com/supabase/supabase-flutter/commit/ec13c88f78f116d41c06a8f97e49a13d78b90172))

## 1.5.1

 - **FIX**: don't try to decode an empty body ([#631](https://github.com/supabase/supabase-flutter/issues/631)). ([ec13c88f](https://github.com/supabase/supabase-flutter/commit/ec13c88f78f116d41c06a8f97e49a13d78b90172))

## 1.5.0

 - **FEAT**(postgrest,supabase): add `useSchema()` method for making rest API calls on custom schema. ([#525](https://github.com/supabase/supabase-flutter/issues/525)). ([40a0f090](https://github.com/supabase/supabase-flutter/commit/40a0f09078bface9cb51cb0f7fe7bd6e1032b99b))

## 1.4.0

 - **FIX**: `maybeSingle` no longer logs error on Postgrest API ([#564](https://github.com/supabase/supabase-flutter/issues/564)). ([f6854e1d](https://github.com/supabase/supabase-flutter/commit/f6854e1d73cee7d0352f8c05697dde8ad94441f3))
 - **FEAT**(postgrest): updates for postgREST 11 ([#550](https://github.com/supabase/supabase-flutter/issues/550)). ([64d8eb59](https://github.com/supabase/supabase-flutter/commit/64d8eb592578fe5e62840dd01396459a7d5096c6))

## 1.3.3

 - **FIX**(postgrest): update docs to mention views ([#543](https://github.com/supabase/supabase-flutter/issues/543)). ([22eb68f2](https://github.com/supabase/supabase-flutter/commit/22eb68f2b0b1b59ea955bd7394cd63de95cee1c6))

## 1.3.2

 - **REFACTOR**: bump minimum Dart SDK version to 2.17.0 ([#510](https://github.com/supabase/supabase-flutter/issues/510)). ([ed927ee0](https://github.com/supabase/supabase-flutter/commit/ed927ee061272f61c84ee3ee145bb4e8c0eae59a))

## 1.3.1

 - **FIX**: Update http dependency constraints ([#491](https://github.com/supabase/supabase-flutter/issues/491)). ([825d0737](https://github.com/supabase/supabase-flutter/commit/825d07375d873b2a56b31c7cc881cb3a4226a8fd))

## 1.3.0

 - **FIX**(postgrest): Remove qoutations on foreign table transforms on 'or' ([#477](https://github.com/supabase/supabase-flutter/issues/477)). ([c2c6982a](https://github.com/supabase/supabase-flutter/commit/c2c6982a5f3343368c8721b0e80cb656dee10d60))
 - **FIX**: Format the files to adjust to Flutter 3.10.1 ([#475](https://github.com/supabase/supabase-flutter/issues/475)). ([eb0bcd95](https://github.com/supabase/supabase-flutter/commit/eb0bcd954d1691a28a659dc367c4562c7f16b301))
 - **FEAT**: update dependency constraints to sdk < 4.0.0 ([#474](https://github.com/supabase/supabase-flutter/issues/474)). ([7894bc70](https://github.com/supabase/supabase-flutter/commit/7894bc70a154b68cb62507262470504188f32c06))

## 1.2.4

 - chore: move the repo into supabase-flutter monorepo

## [1.2.3]

- fix: deprecate `auth()`, use `setAuth()` instead [#107](https://github.com/supabase/postgrest-dart/pull/107)
- fix: requests don't affect client's headers [#107](https://github.com/supabase/postgrest-dart/pull/107)

## [1.2.2]

- fix: deprecate `returning` parameter of `.delete()` [#105](https://github.com/supabase/postgrest-dart/pull/105)
- chore: improve comment docs [#105](https://github.com/supabase/postgrest-dart/pull/105)

## [1.2.1]

- fix: remove the breaking change that was introduced in v1.2.0 [#103](https://github.com/supabase/postgrest-dart/pull/103)

## [1.2.0]

- BREAKING: use isolates only for huge JSON and reuse isolates [#90](https://github.com/supabase/postgrest-dart/pull/90)
  * This breaking chnge has been removed in v1.2.1

## [1.1.1]

- fix: keep custom http client with converter [#100](https://github.com/supabase/postgrest-dart/pull/100)

## [1.1.0]

- fix: implement catchError [#97](https://github.com/supabase-community/postgrest-dart/pull/97)
- feat: add generic types to `.select()` [#94](https://github.com/supabase-community/postgrest-dart/pull/94)
  ```dart
  // data is `List<Map<String, dynamic>>`
  final data = await supabase.from<List<Map<String, dynamic>>>('users').select();

  // data is `Map<String, dynamic>`
  final data = await supabase.from<Map<String, dynamic>>('users').select().eq('id', myId).single();
  ```

## [1.0.1]

- fix: calling `.select()` multiple times will override the previous `.select()` [#95](https://github.com/supabase-community/postgrest-dart/pull/95)

## [1.0.0]

- chore: v1.0.0 release 🚀
- BREAKING: set minimum Dart SDK version to 2.15.0 [#92](https://github.com/supabase-community/postgrest-dart/pull/92)

## [1.0.0-dev.4]

- fix: update insert documentation to reflect new `returning` behavior [#88](https://github.com/supabase-community/postgrest-dart/pull/88)

## [1.0.0-dev.3]

- fix: maybeSingle [#84](https://github.com/supabase-community/postgrest-dart/pull/84)
- fix: `List` as value in any filter [#85](https://github.com/supabase-community/postgrest-dart/pull/85)

## [1.0.0-dev.2]

- BREAKING: rename `PostgrestError` to `PostgrestException`

## [1.0.0-dev.1]

- BREAKING: `data` is returned directly and error is thrown instead of being returned within a response
```dart
try {
  final data = await client.from('countries').select();
  print(data);
} on PostgrestError catch (error, stacktrace) {
  // handle a PostgrestError
  print('$error \n $stacktrace');
} catch (error, stacktrace) {
  // handle other errors
  print('$error \n $stracktrace');
}
```
- `count` and `head` can be specified within `FetchOptions()` in `.select()`
```dart
final response = await client.from('countries').select('*', FetchOptions(count: CountOption.exact));
print(response.data);
print(response.count);
```
- BREAKING: `returning` option in `.insert()`, `.upsert()`, `.update()` and `.delete()` have been removed. `.select()` should be appended on the query to return the result of those operations.
```dart
final data = await client.from('countries').insert({'name': 'France'}).select();
```
- DEPRECATED: `.execute()` is now deprecated
- chore: all deprecated filter methods have been removed
- chore: using [`lints`](https://pub.dev/packages/lints) package for linting
- fix: Added typesafe HTTP Methods (METHOD_GET, METHOD_HEAD, METHOD_POST, METHOD_PUT, METHOD_PATCH, METHOD_DELETE)

## [0.1.11]

- fix: `order()` and `limit()` not working as expected with foreign table bug
- feat: add foreignTable arg to `or` filter

## [0.1.10+1]

- fix: bug where using multiple filters on the same field with order will wipe out the filters except the last one. 

## [0.1.10]

- feat: allow custom http client
- fix: bug where multiple `order` does not reorder the result

## [0.1.9]

- feat: added `withConverter` to `PostgrestBuilder`
  ```dart
  final res = await postgrest
    .from('users')
    .select()
    .withConverter<List>((data) => [data])
    .execute();
  ```
- fix: allow multiple filters on the same column
- fix: `List` passed to `filter`, `eq` or `neq` will correctly be formatted

## [0.1.8]

- fix: bug where `filter` is not available on `rpc()`

## [0.1.7]

- feat: added `X-Client-Info` header

## [0.1.6]

- fix: bug where `List` of `num` is passes as filter parameter

## [0.1.5]

- fix: bug when using `not` filter with `in`

## [0.1.4]

- feat: implement ReturningOption
- feat: add ignoreDuplicates option to upsert
- feat: create maybeSingle() function
- feat: sorting by multiple columns
- fix: export TextSearchType

## [0.1.3]

- chore: added count_option export

## [0.1.2]

- feat: Add CSV response
- chore: remove unnecessary new keyword on docs

## [0.1.1]

- fix: PostgrestError parsing

## [0.1.0]

- deprecated: `cs()` in filter. Use `contains()` instead.
- deprecated: `cd()` in filter. Use `containedBy()` instead.
- deprecated: `sl()` in filter. Use `rangeLt()` instead.
- deprecated: `sr()` in filter. Use `rangeGt()` instead.
- deprecated: `nxl()` in filter. Use `rangeGte()` instead.
- deprecated: `nxr()` in filter. Use `rangeLte()` instead.
- deprecated: `adj()` in filter. Use `rangeAdjacent()` instead.
- deprecated: `ov()` in filter. Use `overlaps()` instead.
- deprecated: `fts()` in filter. Use `textSearch()` instead.
- deprecated: `plfts()` in filter. Use `textSearch()` instead.
- deprecated: `phfts()` in filter. Use `textSearch()` instead.
- deprecated: `wfts()` in filter. Use `textSearch()` instead.

## [0.0.8]

- feat: Migrate to null-safe dart

## [0.0.7]

- feat: allow postgrest.rpc() filtering
- refactor: builder into separate classes
- chore: update stored procedure unit tests

## [0.0.6]

- fix: error json parsing
- fix: unit tests
- refactor: remove PostgrestResponse.statusText
- refactor: clean up PostgrestError, PostgrestResponse
- chore: export PostgrestError class
- chore: update example with try/catch

## [0.0.5]

- chore: export builder class

## [0.0.4]

- feat: support head request and row count option

## [0.0.3]

- fix: lint errors

## [0.0.2]

- Remove pre-release verion notice

## [0.0.1]

- refactor: improve code style
- Initial Release

## [0.0.1-dev.8]

- chore: replace end() with execute()
- refactor: options param (map type) into named parameters

## [0.0.1-dev.7]

- refactor: rename response.body to response.data

## [0.0.1-dev.6]

- chore: return PostgrestResponse and PostgrestError instead of a Map obj

## [0.0.1-dev.5]

- fix: lint errors

## [0.0.1-dev.4]

- Refactor code structure by following postgrest-js TypeScript update.
- Update documents.

## [0.0.1-dev.3]

- Fixes examples + typo.

## [0.0.1-dev.2]

- Remove Flutter package dependency.
- Clean up + refactor.

## [0.0.1-dev.1]

- Initial pre-release.
