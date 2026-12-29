## 3.0.0-dev.21

> Note: This release has breaking changes.

 - **BREAKING** **FIX**(realtime): keep postgres changes values as the server sent them ([#2406](https://github.com/supabase/supabase-flutter/issues/2406)). ([4e5a4f7d](https://github.com/supabase/supabase-flutter/commit/4e5a4f7d4b66d1c3e34488637faa620c9af69824))

## 3.0.0-dev.20

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))
 - **FIX**(realtime): end a subscription only on a join error marked not retryable ([#2378](https://github.com/supabase/supabase-flutter/issues/2378)). ([52d09867](https://github.com/supabase/supabase-flutter/commit/52d0986706c1a3663274312e25c7b084237dd856))
 - **FEAT**(realtime): typed broadcasts with channel.broadcast(event) ([#2373](https://github.com/supabase/supabase-flutter/issues/2373)). ([ccec61c1](https://github.com/supabase/supabase-flutter/commit/ccec61c143b0a192731d02030b0e2676541d3f5f))

## 3.0.0-dev.19

 - **FIX**: let a custom X-Client-Info in any casing replace the default ([#2337](https://github.com/supabase/supabase-flutter/issues/2337)). ([c1a5b413](https://github.com/supabase/supabase-flutter/commit/c1a5b413276cdd5684a3159776ff6aacf654b289))

## 3.0.0-dev.18

> Note: This release has breaking changes.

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

## 3.0.0-dev.17

> Note: This release has breaking changes.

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

## 3.0.0-dev.16

> Note: This release has breaking changes.

 - **FEAT**(realtime): reconnect early when the network becomes reachable ([#2181](https://github.com/supabase/supabase-flutter/issues/2181)). ([8f9a33ec](https://github.com/supabase/supabase-flutter/commit/8f9a33ec4988303db13c5ae882d50edb8969bf8d))
 - **FEAT**(realtime): probe the connection when the app returns to the foreground ([#2179](https://github.com/supabase/supabase-flutter/issues/2179)). ([5540cda8](https://github.com/supabase/supabase-flutter/commit/5540cda85c6523557d3920519e6e2a7f64ac78a3))
 - **FEAT**: follow the client_info spec in the X-Client-Info header ([#2178](https://github.com/supabase/supabase-flutter/issues/2178)). ([bbed98cb](https://github.com/supabase/supabase-flutter/commit/bbed98cb5d7d7f1b250d25c9dafc5ed03da63eea))
 - **DOCS**: remove constructor dartdocs that only restate the class ([#2153](https://github.com/supabase/supabase-flutter/issues/2153)). ([395a49b6](https://github.com/supabase/supabase-flutter/commit/395a49b66d478f2c17b440979ed9de4f0417b235))
 - **BREAKING** **FIX**(realtime): take ReplayOption.since as a DateTime and make toJson internal ([#2182](https://github.com/supabase/supabase-flutter/issues/2182)). ([ac064913](https://github.com/supabase/supabase-flutter/commit/ac0649133620939b9a1c083a69841237396984b6))
 - **BREAKING** **FIX**: keep request queries out of exception text and personal data out of toString ([#2166](https://github.com/supabase/supabase-flutter/issues/2166)). ([fa447c92](https://github.com/supabase/supabase-flutter/commit/fa447c9291f2e038c8e9e41a71cfc257d04792c6))
 - **BREAKING** **FIX**(realtime): make RealtimeChannel type safe, including its broadcast and Postgres change API ([#2161](https://github.com/supabase/supabase-flutter/issues/2161)). ([9881a389](https://github.com/supabase/supabase-flutter/commit/9881a38922040b8764da55681bb05f996f078439))
 - **BREAKING** **FIX**(realtime): throw when channel() reuses a topic with other options ([#2159](https://github.com/supabase/supabase-flutter/issues/2159)). ([d08ca074](https://github.com/supabase/supabase-flutter/commit/d08ca074f34bf991788e26c47627ed487943a061))
 - **BREAKING** **FEAT**(realtime): persist broadcast messages for replay ([#2180](https://github.com/supabase/supabase-flutter/issues/2180)). ([97d8b4b7](https://github.com/supabase/supabase-flutter/commit/97d8b4b74b37b8ba723c377c56144b8598232b06))

## 3.0.0-dev.15

 - **FEAT**(realtime): read v2 broadcasts and opt in to sending them to v2 clients ([#2145](https://github.com/supabase/supabase-flutter/issues/2145)). ([d613866a](https://github.com/supabase/supabase-flutter/commit/d613866a1527ba4fdb082eac6728dd0e08dcffa8))

## 3.0.0-dev.14

> Note: This release has breaking changes.

 - **FIX**(realtime): time out a hung accessToken callback ([#2124](https://github.com/supabase/supabase-flutter/issues/2124)). ([290fdb0e](https://github.com/supabase/supabase-flutter/commit/290fdb0e2fadb6d0af7ecdac43d40f003d3e9690))
 - **BREAKING** **FIX**(realtime): classify channel join errors and stop retrying fatal ones ([#2125](https://github.com/supabase/supabase-flutter/issues/2125)). ([72c3db96](https://github.com/supabase/supabase-flutter/commit/72c3db96b0471a99095c35d006abde2220fe3987))
 - **BREAKING** **FIX**(realtime): align reconnect, rejoin and heartbeat recovery with the SDK spec ([#2114](https://github.com/supabase/supabase-flutter/issues/2114)). ([5e69683b](https://github.com/supabase/supabase-flutter/commit/5e69683bf62d5bde666f528f5c986cad00e3fb67))

## 3.0.0-dev.13

 - **REFACTOR**: name the description argument of jsonObject and jsonObjectList ([#2097](https://github.com/supabase/supabase-flutter/issues/2097)). ([659cf76b](https://github.com/supabase/supabase-flutter/commit/659cf76b59a0ba7c4f3c91d67a1d181864fa9797))
 - **FIX**(postgrest): read the count of an embedded relation through JsonFields ([#2087](https://github.com/supabase/supabase-flutter/issues/2087)). ([b76fd5e9](https://github.com/supabase/supabase-flutter/commit/b76fd5e99c1c55088336e984235c9c59a8e54610))
 - **FIX**: keep query strings, header values, payloads and user objects out of diagnostic logs ([#2095](https://github.com/supabase/supabase-flutter/issues/2095)). ([75d21fdc](https://github.com/supabase/supabase-flutter/commit/75d21fdc70651df26ba461d4b91f678a236c5e54))
 - **FIX**(realtime): fail the send when a broadcast payload cannot be encoded ([#2093](https://github.com/supabase/supabase-flutter/issues/2093)). ([5d8b699b](https://github.com/supabase/supabase-flutter/commit/5d8b699b3268f490094091739b08d03662d0395d))
 - **FIX**(realtime): resolve the access token through the callback in httpSend ([#2092](https://github.com/supabase/supabase-flutter/issues/2092)). ([1d4ff372](https://github.com/supabase/supabase-flutter/commit/1d4ff372bda16134ad62e00f23cb65f1cc4d614a))
 - **FIX**(realtime): read decoded JSON through JsonFields ([#2085](https://github.com/supabase/supabase-flutter/issues/2085)). ([84e18263](https://github.com/supabase/supabase-flutter/commit/84e182632087c852214dd1c03fd645fbf8af3e29))
 - **FIX**(realtime): stop a join reply from dropping a fresh access token ([#2076](https://github.com/supabase/supabase-flutter/issues/2076)). ([19c6109f](https://github.com/supabase/supabase-flutter/commit/19c6109faac1b05210533c2b2a8b950179e97cb7))
 - **DOCS**: document SDK compatibility with Supabase services ([#2074](https://github.com/supabase/supabase-flutter/issues/2074)). ([072eee45](https://github.com/supabase/supabase-flutter/commit/072eee4561eea35ad9dc49886497fbec402ed848))

## 3.0.0-dev.12

> Note: This release has breaking changes.

 - **PERF**(realtime): build the per-message log records only when finest logging is enabled ([#2062](https://github.com/supabase/supabase-flutter/issues/2062)). ([7d8c3665](https://github.com/supabase/supabase-flutter/commit/7d8c366554477ab88f911a6e3ab481b6df59ad86))
 - **BREAKING** **REFACTOR**(realtime): typed channel results, presence config names and an inspectable channel ([#2066](https://github.com/supabase/supabase-flutter/issues/2066)). ([6816686e](https://github.com/supabase/supabase-flutter/commit/6816686e051fe2b93e308a343ac2587198ea40b4))

## 3.0.0-dev.11

> Note: This release has breaking changes.

 - **FIX**(supabase_common): cancel the retry backoff on abort and honour long Retry-After and jitter at the cap ([#2043](https://github.com/supabase/supabase-flutter/issues/2043)). ([63dfd112](https://github.com/supabase/supabase-flutter/commit/63dfd1127fcef3c923913e5ed30542b595348f84))
 - **FIX**(realtime): keep the realtime access token in sync with third-party auth and every session change ([#2016](https://github.com/supabase/supabase-flutter/issues/2016)). ([e934c86d](https://github.com/supabase/supabase-flutter/commit/e934c86d64b42138edf6f412bf7a8cf23791e14d))
 - **DOCS**: fix README, MIGRATION.md and skill content that disagrees with the v3 code ([#2039](https://github.com/supabase/supabase-flutter/issues/2039)). ([26073d57](https://github.com/supabase/supabase-flutter/commit/26073d57936bfc812cd96e7950c2127f2f6c9bbb))
 - **BREAKING** **FIX**(realtime): reject invalid broadcast payloads in release builds and document that v2 and v3 broadcasts are incompatible ([#2051](https://github.com/supabase/supabase-flutter/issues/2051)). ([9edc8083](https://github.com/supabase/supabase-flutter/commit/9edc8083c2ac4dd30f16a3719c80480f6cc110a4))
 - **BREAKING** **FIX**(realtime): rejoin after disconnect and keep one channel per name ([#2030](https://github.com/supabase/supabase-flutter/issues/2030)). ([9a5e18ff](https://github.com/supabase/supabase-flutter/commit/9a5e18ff7596260c3953bf442881d5f48c40fe8e))
 - **BREAKING** **FIX**(realtime): send broadcast data under payload without mutating the caller's map ([#2036](https://github.com/supabase/supabase-flutter/issues/2036)). ([31695439](https://github.com/supabase/supabase-flutter/commit/31695439c3a7e4aae82f1641de0cb5579fff98e0))
 - **BREAKING** **FIX**(postgrest): send DateTime filter operands with their offset from UTC ([#2024](https://github.com/supabase/supabase-flutter/issues/2024)). ([5248812b](https://github.com/supabase/supabase-flutter/commit/5248812bae286d9bdf16ccf9b57215db900ba2d8))

## 3.0.0-dev.10

 - **FIX**(realtime): do not flush a join that its channel has since resent ([#1986](https://github.com/supabase/supabase-flutter/issues/1986)). ([4024fdb6](https://github.com/supabase/supabase-flutter/commit/4024fdb65699668e4e007520c98ffa95f491d03f))

## 3.0.0-dev.9

> Note: This release has breaking changes.

 - **FIX**(realtime): keep a rejoining channel from unsubscribing itself ([#1949](https://github.com/supabase/supabase-flutter/issues/1949)). ([8a8eb1fc](https://github.com/supabase/supabase-flutter/commit/8a8eb1fc3ac08d7fa1578254d3ac075ae9171493))
 - **FIX**(realtime): ignore system errors from a superseded channel join ([#1927](https://github.com/supabase/supabase-flutter/issues/1927)). ([ba3647fc](https://github.com/supabase/supabase-flutter/commit/ba3647fcfbe4b9a59dbf18aa6c5b468fd4a5ada8))
 - **BREAKING** **REFACTOR**(realtime): drop the legacy 1.0.0 protocol ([#1956](https://github.com/supabase/supabase-flutter/issues/1956)). ([0b9d5e4c](https://github.com/supabase/supabase-flutter/commit/0b9d5e4c21eeb30200c8164767bda27d70b0f1ff))
 - **BREAKING** **FIX**: decode unknown server values for open-set enums instead of throwing ([#1953](https://github.com/supabase/supabase-flutter/issues/1953)). ([7d22a986](https://github.com/supabase/supabase-flutter/commit/7d22a9861ee1a8aabdc1e834280c8233e24cc5f3))
 - **BREAKING** **FEAT**: wrap transport failures and bring realtime into the SupabaseException hierarchy ([#1928](https://github.com/supabase/supabase-flutter/issues/1928)). ([c090fc98](https://github.com/supabase/supabase-flutter/commit/c090fc98bcb96bc9019df2ffbe3d3c40b8f3f759))

## 3.0.0-dev.8

> Note: This release has breaking changes.

 - **REFACTOR**: define shared HTTP header names in supabase_common ([#1917](https://github.com/supabase/supabase-flutter/issues/1917)). ([625d7c7c](https://github.com/supabase/supabase-flutter/commit/625d7c7c15c4c8ceb670e5ff7e9c5d18b42daa4f))
 - **BREAKING** **FEAT**(supabase): add negated filters and column selection to stream() ([#1909](https://github.com/supabase/supabase-flutter/issues/1909)). ([4411c7fc](https://github.com/supabase/supabase-flutter/commit/4411c7fc9475008a55cdb3a4c9c4cd87a122e446))

## 3.0.0-dev.7

 - Update a dependency to the latest release.

## 3.0.0-dev.6

 - **REFACTOR**: prune redundant comments that restate the code below them ([#1852](https://github.com/supabase/supabase-flutter/issues/1852)). ([465b18ea](https://github.com/supabase/supabase-flutter/commit/465b18ea11bd6128e548cb9a55c35757feb6f041))

## 3.0.0-dev.5

> Note: This release has breaking changes.

 - **BREAKING** **REFACTOR**: type the user metadata and realtime connection parameters ([#1843](https://github.com/supabase/supabase-flutter/issues/1843)). ([3afb0dfc](https://github.com/supabase/supabase-flutter/commit/3afb0dfc5e1c197fb6bf51e750f997537f9358eb))

## 3.0.0-dev.4

 - Update a dependency to the latest release.

## 3.0.0-dev.3

 - **REFACTOR**: rename supabase_testing to supabase_test ([#1812](https://github.com/supabase/supabase-flutter/issues/1812)). ([1e15663d](https://github.com/supabase/supabase-flutter/commit/1e15663dbe8c673866f2e23191e185297dd4ae01))
 - **FIX**(realtime): cancel the pending timeout when a push is resent ([#1822](https://github.com/supabase/supabase-flutter/issues/1822)). ([a0d181de](https://github.com/supabase/supabase-flutter/commit/a0d181debd838c08418cee658d978ceb22afa90b))

## 3.0.0-dev.2

> Note: This release has breaking changes.

 - **FIX**(realtime): parse Postgres array literals instead of splitting on commas ([#1781](https://github.com/supabase/supabase-flutter/issues/1781)). ([89925f1d](https://github.com/supabase/supabase-flutter/commit/89925f1d5712f3dc8142f5833937663e4c794530))
 - **FIX**(realtime): surface access-token provider errors on connect instead of logging and continuing ([#1759](https://github.com/supabase/supabase-flutter/issues/1759)). ([bb4b58cf](https://github.com/supabase/supabase-flutter/commit/bb4b58cfafecb748218a0a8c6be83fd1e883d588))
 - **FEAT**: add supabase_typegen package generating typed table definitions ([#1635](https://github.com/supabase/supabase-flutter/issues/1635)). ([6cfea7b1](https://github.com/supabase/supabase-flutter/commit/6cfea7b1cf4d4d7101f5971e4659fb1888e58506))
 - **DOCS**(realtime_client): enable public_member_api_docs ([#1771](https://github.com/supabase/supabase-flutter/issues/1771)). ([effc37d5](https://github.com/supabase/supabase-flutter/commit/effc37d524ae7b9fa793b325c4179dc18966000c))
 - **BREAKING** **REFACTOR**(realtime): make RealtimeChannel internal mutable fields private with controlled accessors ([#1765](https://github.com/supabase/supabase-flutter/issues/1765)). ([b22038cd](https://github.com/supabase/supabase-flutter/commit/b22038cd05abb73b682fd09869b33d26bb46eec8))
 - **BREAKING** **REFACTOR**(realtime): make RealtimeClient internal mutable fields private ([#1758](https://github.com/supabase/supabase-flutter/issues/1758)). ([e38f3a83](https://github.com/supabase/supabase-flutter/commit/e38f3a83d3955ec55ed551eb137c00a6c269ff78))

## 3.0.0-dev.1

> Note: This release has breaking changes.

 - **REFACTOR**: share the test helpers through supabase_common ([#1745](https://github.com/supabase/supabase-flutter/issues/1745)). ([bcb41fa4](https://github.com/supabase/supabase-flutter/commit/bcb41fa4d9ef840c0380e641d3e45968084090c8))
 - **FEAT**: introduce the supabase_testing package ([#1747](https://github.com/supabase/supabase-flutter/issues/1747)). ([5a3aa9b4](https://github.com/supabase/supabase-flutter/commit/5a3aa9b4265385e3d747ca70ad499102fa388ee9))
 - **BREAKING** **REFACTOR**: rework logging to emit only through the supabase logger hierarchy ([#1741](https://github.com/supabase/supabase-flutter/issues/1741)). ([d1642c80](https://github.com/supabase/supabase-flutter/commit/d1642c80c60d93cf3bf7919b0cef775470275ed9))
 - **BREAKING** **REFACTOR**(realtime): replace listener callbacks with streams ([#1706](https://github.com/supabase/supabase-flutter/issues/1706)). ([07345bf9](https://github.com/supabase/supabase-flutter/commit/07345bf9568a0ba495f1e34cb6ba542eddecc7e9))
 - **BREAKING** **FEAT**(realtime): support asynchronous encode/decode codecs ([#1684](https://github.com/supabase/supabase-flutter/issues/1684)). ([5c496198](https://github.com/supabase/supabase-flutter/commit/5c496198fb0cfb874f2a036b02862834bc739572))
 - **BREAKING** **FEAT**: rename the realtime_client package to supabase_realtime ([#1714](https://github.com/supabase/supabase-flutter/issues/1714)). ([d37bed56](https://github.com/supabase/supabase-flutter/commit/d37bed567711c8ed68590a002bb3f1a45432abcb))
 - **BREAKING** **CHORE**: give each package's Constants class a package-specific name ([#1677](https://github.com/supabase/supabase-flutter/issues/1677)). ([40f6d89c](https://github.com/supabase/supabase-flutter/commit/40f6d89c7fad32e49f028b2644914807fd731b70))

## 2.13.0

 - **REFACTOR**(supabase_common): share the local stack test configuration ([#1640](https://github.com/supabase/supabase-flutter/issues/1640)). ([a08f06d3](https://github.com/supabase/supabase-flutter/commit/a08f06d3b746d1fa5e3cd17c3370fe10466cb69b))
 - **FIX**(realtime): forward all caller opts from track() to send() ([#1620](https://github.com/supabase/supabase-flutter/issues/1620)). ([64298be1](https://github.com/supabase/supabase-flutter/commit/64298be14e2294caa08be0d6e121e1c0997e95c3))
 - **FIX**(realtime): UTF-8 encode broadcast header fields in serializer ([#1618](https://github.com/supabase/supabase-flutter/issues/1618)). ([86afeb2c](https://github.com/supabase/supabase-flutter/commit/86afeb2cae7d21350e7d5db750af4d2bbdcb5797))
 - **FIX**(realtime_client): stop throwing internally when converting null cell values ([#1612](https://github.com/supabase/supabase-flutter/issues/1612)). ([42068e47](https://github.com/supabase/supabase-flutter/commit/42068e47191dd9594425cc7a8cf32b4aed37cb55))
 - **FEAT**(realtime): block adding postgres_changes listener after subscribe ([#1617](https://github.com/supabase/supabase-flutter/issues/1617)). ([3592fda3](https://github.com/supabase/supabase-flutter/commit/3592fda32b61668f3b8c225f299bed1c227207c6))

## 2.12.0

 - **REFACTOR**: modernize dart syntax across client packages ([#1574](https://github.com/supabase/supabase-flutter/issues/1574)). ([b74fdfee](https://github.com/supabase/supabase-flutter/commit/b74fdfee05c90d40dd3f0676ca86bd92e6013c65))
 - **REFACTOR**: extract shared code into supabase_common package ([#1573](https://github.com/supabase/supabase-flutter/issues/1573)). ([46601bbb](https://github.com/supabase/supabase-flutter/commit/46601bbb80ca2f52929f8e0c2a6e5456d3e32360))
 - **FIX**(realtime_client): faster channel rejoin on web ([#1471](https://github.com/supabase/supabase-flutter/issues/1471)). ([bc06a310](https://github.com/supabase/supabase-flutter/commit/bc06a310cf09bdba87668695b48bc8b8f353c495))
 - **FIX**(realtime): patch channel join payloads with access token before flushing ([#1553](https://github.com/supabase/supabase-flutter/issues/1553)). ([e5de0c07](https://github.com/supabase/supabase-flutter/commit/e5de0c075a36129e75462d15b61d0da571e99bc9))
 - **FEAT**(realtime): defer socket disconnect when channels become empty ([#1589](https://github.com/supabase/supabase-flutter/issues/1589)). ([0055d1dc](https://github.com/supabase/supabase-flutter/commit/0055d1dcb6f9a0d2727d908bc68077af707327d0))

## 2.11.0

 - **FEAT**(realtime_client): support new postgres changes filter operators, multi-filter, column selection, and replication-ready events ([#1526](https://github.com/supabase/supabase-flutter/issues/1526)). ([1f9d2951](https://github.com/supabase/supabase-flutter/commit/1f9d29516032c1f4bd8416fd7fa36737a335afaf))

## 2.10.0

 - **FIX**(realtime): preserve nested empty maps in Message.toJson() ([#1518](https://github.com/supabase/supabase-flutter/issues/1518)). ([1777a225](https://github.com/supabase/supabase-flutter/commit/1777a225b0bf150a089abc06fbeb9b14cd6ace8d))
 - **FIX**(realtime): escape quotes and backslashes in `in` filter values ([#1506](https://github.com/supabase/supabase-flutter/issues/1506)). ([30349e22](https://github.com/supabase/supabase-flutter/commit/30349e228f1d6e75610db51d9e081fc47450660c))
 - **FEAT**(realtime): add onHeartbeat stream to RealtimeClient ([#1517](https://github.com/supabase/supabase-flutter/issues/1517)). ([d8c66cb0](https://github.com/supabase/supabase-flutter/commit/d8c66cb035600fed088544be9ed1869fb4a0a0eb))

## 2.9.1

 - **FIX**(realtime): cancel pending reconnect on disconnect after a dropped socket ([#1477](https://github.com/supabase/supabase-flutter/issues/1477)). ([b704932a](https://github.com/supabase/supabase-flutter/commit/b704932ac13a56a01c73cac603aed43e8a8aad3a))

## 2.9.0

 - **REFACTOR**(realtime_client): extract broadcast headers and body builders ([#1461](https://github.com/supabase/supabase-flutter/issues/1461)). ([7da70605](https://github.com/supabase/supabase-flutter/commit/7da706059de3af651e5e605acea081125d4b261c))
 - **FIX**(realtime): surface async postgres_changes system error as channelError ([#1470](https://github.com/supabase/supabase-flutter/issues/1470)). ([d1271701](https://github.com/supabase/supabase-flutter/commit/d1271701775c84ee1e197790fb3f735129844fc6))
 - **FIX**(realtime_client): detect dropped connections on iOS via WebSocket ping ([#1451](https://github.com/supabase/supabase-flutter/issues/1451)). ([db754cf0](https://github.com/supabase/supabase-flutter/commit/db754cf06b371f714a6a7f63912b4b8a4185868a))
 - **FIX**(realtime_client): cancel connection stream subscription on disconnect ([#1423](https://github.com/supabase/supabase-flutter/issues/1423)). ([fc9bba60](https://github.com/supabase/supabase-flutter/commit/fc9bba60e680d175fab24ed2f719fb3e525dc194))
 - **FEAT**(realtime): update httpSend to per-event broadcast URL with binary support ([#1467](https://github.com/supabase/supabase-flutter/issues/1467)). ([6f84df00](https://github.com/supabase/supabase-flutter/commit/6f84df0053d523523643cbd7042e7031d0d90925))

## 2.8.0

 - **FIX**: raise min Dart SDK to 3.4.0 across all packages ([#1409](https://github.com/supabase/supabase-flutter/issues/1409)). ([311f883f](https://github.com/supabase/supabase-flutter/commit/311f883f73406b60a0e95ea05e3444a4bab80c5a))
 - **FEAT**(realtime): add support for protocol format 2.0.0 ([#1397](https://github.com/supabase/supabase-flutter/issues/1397)). ([c04d5d1a](https://github.com/supabase/supabase-flutter/commit/c04d5d1a5a0a6feedf8bfa082fc708a4472e85eb))

## 2.7.4

 - **FIX**(realtime_client): suppress InvalidJWTToken from setAuth in joinPush 'ok' handler ([#1365](https://github.com/supabase/supabase-flutter/issues/1365)). ([2fb3f1cc](https://github.com/supabase/supabase-flutter/commit/2fb3f1cc2ec531826a748524cd86d3096719d3e7))

## 2.7.3

 - **FIX**(types): improve JSON decoding resilience ([#1301](https://github.com/supabase/supabase-flutter/issues/1301)). ([1523f5d6](https://github.com/supabase/supabase-flutter/commit/1523f5d6dedb2f59af33f9783db84d27369ef10a))
 - **FIX**(realtime): prevent null check crash in connect() during rapid lifecycle transitions ([#1321](https://github.com/supabase/supabase-flutter/issues/1321)). ([61f7cd1c](https://github.com/supabase/supabase-flutter/commit/61f7cd1c4e3aa56a06e089459efdded4ea7bb28d))
 - **DOCS**(realtime,supabase_flutter): add class-level dartdoc to RealtimeClient and SupabaseAuth ([#1344](https://github.com/supabase/supabase-flutter/issues/1344)). ([b662dfd5](https://github.com/supabase/supabase-flutter/commit/b662dfd538ecef275cb684545dc51df351c2a269))

## 2.7.2

 - **FIX**(realtime): prevent null check crash in connect() during rapid lifecycle transitions ([#1321](https://github.com/supabase/supabase-flutter/issues/1321)). ([61f7cd1c](https://github.com/supabase/supabase-flutter/commit/61f7cd1c4e3aa56a06e089459efdded4ea7bb28d))

## 2.7.1

 - **FIX**(realtime): add explicit type cast to fix web hot restart TypeError ([#1308](https://github.com/supabase/supabase-flutter/issues/1308)). ([bfa480a1](https://github.com/supabase/supabase-flutter/commit/bfa480a1417ffa288ae3ae39bc62cd7e5a90da05))
 - **FIX**: delete toJson parser print ([#1293](https://github.com/supabase/supabase-flutter/issues/1293)). ([0d68e505](https://github.com/supabase/supabase-flutter/commit/0d68e505236894bf2e3528378a0a39ba49efd329))
 - **FIX**(realtime_client): make ref field optional in Message class ([#1284](https://github.com/supabase/supabase-flutter/issues/1284)). ([0b194e4c](https://github.com/supabase/supabase-flutter/commit/0b194e4cf9886e6c52e0bdc6ef2f378edcd35f68))

## 2.7.0

 - **FEAT**(realtime): add explicit REST API call method for broadcast messages ([#1253](https://github.com/supabase/supabase-flutter/issues/1253)). ([8237ca57](https://github.com/supabase/supabase-flutter/commit/8237ca578efbd69f154bb29176aecc7bd841bb91))

## 2.6.0

 - **FEAT**: add support for broadcast replay configuration ([#1242](https://github.com/supabase/supabase-flutter/issues/1242)). ([334cd2be](https://github.com/supabase/supabase-flutter/commit/334cd2be056ace8216e10e0882bb57771de803fb))

## 2.5.3

 - **FIX**(realtime): add presence flag ([#1233](https://github.com/supabase/supabase-flutter/issues/1233)). ([ae121eae](https://github.com/supabase/supabase-flutter/commit/ae121eae661691b8887eecc52eaa8b2ee5832564))

## 2.5.2

 - **FIX**(supabase_flutter): Safely check if conn is not null to avoid null check operator ([#1178](https://github.com/supabase/supabase-flutter/issues/1178)). ([6a5be512](https://github.com/supabase/supabase-flutter/commit/6a5be5124026d27d48675749d2c5759d8c61a9b3))
 - **FIX**(realtime): Send version when joining channel and remove jwt check ([#1166](https://github.com/supabase/supabase-flutter/issues/1166)). ([9ccd890d](https://github.com/supabase/supabase-flutter/commit/9ccd890d950a1c009fd77320033fc7a87783dbcd))

## 2.5.1

 - **FIX**(realtime): Send version when joining channel and remove jwt check ([#1166](https://github.com/supabase/supabase-flutter/issues/1166)). ([9ccd890d](https://github.com/supabase/supabase-flutter/commit/9ccd890d950a1c009fd77320033fc7a87783dbcd))

## 2.5.0

 - Require Dart >=3.3.0
 - **FIX**: Dispose supabase client after flutter web hot-restart ([#1142](https://github.com/supabase/supabase-flutter/issues/1142)). ([ce582e3e](https://github.com/supabase/supabase-flutter/commit/ce582e3ee7e5d9922d5e38554dfe36a97a47d988))
 - **FEAT**(gotrue,supabase,supabase_flutter,realtime_client): Use web package to access web APIs ([#1135](https://github.com/supabase/supabase-flutter/issues/1135)). ([dfa71c9a](https://github.com/supabase/supabase-flutter/commit/dfa71c9a308b9c51f037f379196ed6f6a9e78f18))

## 2.4.2

 - **FIX**(realtime): Lower heartbeat interval to 25s ([#1119](https://github.com/supabase/supabase-flutter/issues/1119)). ([f58ed2ce](https://github.com/supabase/supabase-flutter/commit/f58ed2cecc967a116fa675d75c331c752686b7e2))

## 2.4.1

 - **FIX**(realtime_client): Prevent sending expired tokens ([#1095](https://github.com/supabase/supabase-flutter/issues/1095)). ([1bb034f0](https://github.com/supabase/supabase-flutter/commit/1bb034f0f82b03d629edc733688c8648cf01e5b9))

## 2.4.0

 - **FEAT**: Add logging ([#1042](https://github.com/supabase/supabase-flutter/issues/1042)). ([d1ecabd7](https://github.com/supabase/supabase-flutter/commit/d1ecabd77881a0488d2d4b41ea5ee5abda6c5c35))

## 2.3.0

 - **FIX**: Better stream and access token management ([#1019](https://github.com/supabase/supabase-flutter/issues/1019)). ([4a8b6416](https://github.com/supabase/supabase-flutter/commit/4a8b641661da4ce9b6ddaea64793df58411809f7))
 - **FEAT**: Added onSystemEvents listener ([#1025](https://github.com/supabase/supabase-flutter/issues/1025)). ([a12b097f](https://github.com/supabase/supabase-flutter/commit/a12b097ff76270d6108e97335a3a6ea0adf0b460))

## 2.2.1

 - **FIX**: Upgrade `web_socket_channel` for supporting `web: ^1.0.0` and therefore WASM compilation on web ([#992](https://github.com/supabase/supabase-flutter/issues/992)). ([7da68565](https://github.com/supabase/supabase-flutter/commit/7da68565a7aa578305b099d7af755a7b0bcaca46))

## 2.2.0

 - **FEAT**(realtime_client): Add support for authorized realtime channels with broadcast and presence. ([#970](https://github.com/supabase/supabase-flutter/issues/970)). ([8305fef6](https://github.com/supabase/supabase-flutter/commit/8305fef65eecbcca5d7d39ad7fc684d4134a578d))

## 2.1.0

 - **FEAT**: Allow setting `timeout` of `RealtimeClient`. ([#932](https://github.com/supabase/supabase-flutter/issues/932)). ([dba8bae0](https://github.com/supabase/supabase-flutter/commit/dba8bae0c87209c8f900d753a1e15be7557a07dc))

## 2.0.4

 - **FIX**(realtime_client): Accept an error on track when the server returns an error ([#888](https://github.com/supabase/supabase-flutter/issues/888)). ([f829be58](https://github.com/supabase/supabase-flutter/commit/f829be584bab5af51256bbc8c176e95d52008ebe))

## 2.0.3

 - **FIX**: Don't send access token  in rest broadcast ([#881](https://github.com/supabase/supabase-flutter/issues/881)). ([01a10c97](https://github.com/supabase/supabase-flutter/commit/01a10c9708f6a9d4d2d2b0756009aa895c7238f6))

## 2.0.2

 - **FIX**(realtime_client): Fix issue where `null` `timestamp` type column becomes `"null"` string on realtime ([#855](https://github.com/supabase/supabase-flutter/issues/855)). ([c59bdbbf](https://github.com/supabase/supabase-flutter/commit/c59bdbbf2b098f83d81d189cb36fd822787a880a))

## 2.0.1

 - **REFACTOR**: Deprecate `eventsPerSecond` on Realtime ([#838](https://github.com/supabase/supabase-flutter/issues/838)). ([42383873](https://github.com/supabase/supabase-flutter/commit/42383873a71bbfbecb971e752806241bfdcaa0c2))

## 2.0.0

 - Graduate package to a stable release. See pre-releases prior to this version for changelog entries.

## 2.0.0-dev.3

- **BREAKING** **FEAT**(realtime_client): Introduce type safe realtime methods ([#725](https://github.com/supabase/supabase-flutter/pull/725)).
- **BREAKING** **FEAT**(realtime_client): Provide better typing for realtime presence. ([#747](https://github.com/supabase/supabase-flutter/pull/747)).

## 2.0.0-dev.2

- **BREAKING** **REFACTOR**(realtime_client): make channel methods private and add @internal label ([#724](https://github.com/supabase/supabase-flutter/pull/724)).


## 2.0.0-dev.1

 - fix: a but that prevents SupabaseClient to be used in Dart Edge

## 2.0.0-dev.0

> Note: This release has breaking changes.

 - **FIX**: Remove error parameter on `_triggerChanError` ([#637](https://github.com/supabase/supabase-flutter/issues/637)). ([c4291c97](https://github.com/supabase/supabase-flutter/commit/c4291c97c87342cbd84795297c046b7ababef5ac))
 - **BREAKING** **REFACTOR**: use Dart 3 ([#598](https://github.com/supabase/supabase-flutter/issues/598)). ([02c4071a](https://github.com/supabase/supabase-flutter/commit/02c4071aaf2792d365792eed18ec65d09af4c247))
 
## 1.4.0

 - **FIX**: make Supabase client work in Dart Edge again ([#675](https://github.com/supabase/supabase-flutter/issues/675)). ([53530f22](https://github.com/supabase/supabase-flutter/commit/53530f222b1430debf40d0beb95f75f279d1830f))
 - **FIX**: Remove error parameter on `_triggerChanError` ([#637](https://github.com/supabase/supabase-flutter/issues/637)). ([c4291c97](https://github.com/supabase/supabase-flutter/commit/c4291c97c87342cbd84795297c046b7ababef5ac))
 - **FEAT**: send messages via broadcast endpoint ([#654](https://github.com/supabase/supabase-flutter/issues/654)). ([2ff950d7](https://github.com/supabase/supabase-flutter/commit/2ff950d7b228fd377ba0da2c45f4803d90b3368d))

## 1.3.0

 - **FEAT**: send messages via broadcast endpoint ([#654](https://github.com/supabase/supabase-flutter/issues/654)). ([2ff950d7](https://github.com/supabase/supabase-flutter/commit/2ff950d7b228fd377ba0da2c45f4803d90b3368d))

## 1.2.3

 - **FIX**: Remove error parameter on `_triggerChanError` ([#637](https://github.com/supabase/supabase-flutter/issues/637)). ([c4291c97](https://github.com/supabase/supabase-flutter/commit/c4291c97c87342cbd84795297c046b7ababef5ac))

## 1.2.2

 - **FIX**(realtime_client): No exception is thrown when connection is closed.  ([#620](https://github.com/supabase/supabase-flutter/issues/620)). ([64b8b968](https://github.com/supabase/supabase-flutter/commit/64b8b9689d089c056e1f1665df749aa21b893aad))

## 1.2.1

 - **FIX**(realtime_client,supabase): pass apikey as the initial access token for realtime client ([#596](https://github.com/supabase/supabase-flutter/issues/596)). ([af8e368b](https://github.com/supabase/supabase-flutter/commit/af8e368bdb0b2a07f9cf9806c854456f8e9d198e))

## 1.2.0

 - **FEAT**: add `logLevel` parameter to `RealtimeClientOptions` ([#592](https://github.com/supabase/supabase-flutter/issues/592)). ([76e9fc20](https://github.com/supabase/supabase-flutter/commit/76e9fc2067cc36e67c7bbaaed1fcad6281426f82))

## 1.1.3

 - **FIX**: Add join_ref, comment docs and @internal annotations. ([#570](https://github.com/supabase/supabase-flutter/issues/570)). ([a28de337](https://github.com/supabase/supabase-flutter/commit/a28de3377cd5dcd1e176ffbe7de68bf23cd50cfd))

## 1.1.2

 - **FIX**(realtime_client): correct channel error data ([#566](https://github.com/supabase/supabase-flutter/issues/566)). ([7fbd94c6](https://github.com/supabase/supabase-flutter/commit/7fbd94c6282bdae50f28b8277d56db23ec49aa58))
 - **FIX**(realtime): use access token from headers ([#558](https://github.com/supabase/supabase-flutter/issues/558)). ([b46bf0f0](https://github.com/supabase/supabase-flutter/commit/b46bf0f0254176ded35345f7144641c7ba327b9e))

## 1.1.1

 - **REFACTOR**: bump minimum Dart SDK version to 2.17.0 ([#510](https://github.com/supabase/supabase-flutter/issues/510)). ([ed927ee0](https://github.com/supabase/supabase-flutter/commit/ed927ee061272f61c84ee3ee145bb4e8c0eae59a))
 - **REFACTOR**(realtime_client): Add docs on `.subscribe()` and give callback parameters names ([#507](https://github.com/supabase/supabase-flutter/issues/507)). ([7f9b310e](https://github.com/supabase/supabase-flutter/commit/7f9b310ea1ad643faf81dcb33add806dc21ba031))

## 1.1.0

 - **FIX**: Format the files to adjust to Flutter 3.10.1 ([#475](https://github.com/supabase/supabase-flutter/issues/475)). ([eb0bcd95](https://github.com/supabase/supabase-flutter/commit/eb0bcd954d1691a28a659dc367c4562c7f16b301))
 - **FEAT**: update dependency constraints to sdk < 4.0.0 ([#474](https://github.com/supabase/supabase-flutter/issues/474)). ([7894bc70](https://github.com/supabase/supabase-flutter/commit/7894bc70a154b68cb62507262470504188f32c06))

## 1.0.4

 - chore: move the repo into supabase-flutter monorepo

## [1.0.3]

- fix: catch `SocketException` [#62](https://github.com/supabase/realtime-dart/pull/62)

## [1.0.2]

- fix: export realtime presence [#60](https://github.com/supabase/realtime-dart/pull/60)

## [1.0.1]

- fix: bug where leaving existing topic throws [#58](https://github.com/supabase/realtime-dart/pull/58)

## [1.0.0]

- chore: v1.0.0 release 🚀
- fix: set minimum Dart SDK to 2.14.0 [#56](https://github.com/supabase-community/realtime-dart/pull/56)

## [1.0.0-dev.5]

- fix: sends null for access_token when not signed in [#53](https://github.com/supabase-community/realtime-dart/pull/53)

## [1.0.0-dev.4]

- fix: bug where it throws exception when listening to postgres changes on old version of realtime server
- chore: add mock tests for listening to postgres changes

## [1.0.0-dev.3]

- BREAKING: fix payload shape on old version of realtime server to match the new version

## [1.0.0-dev.2]

- fix: bug where presence sync of other clients causes exception

## [1.0.0-dev.1]

- feat: add support for broadcast and presence
- BREAKING: `.on()` no longer takes a event string (e.g. INSERT, UPDATE or DELETE), but takes `RealtimeListenTypes` and a `ChannelFilter`
```dart
final socket = RealtimeClient('ws://SUPABASE_API_ENDPOINT/realtime/v1');
final channel = socket.channel('can_be_any_string');

// listen to insert events on public.messages table
channel.on(
    RealtimeListenTypes.postgresChanges,
    ChannelFilter(
      event: 'INSERT',
      schema: 'public',
      table: 'messages',
    ), (payload, [ref]) {
  print('database insert payload: $payload');
});

// listen to `location` broadcast events
channel.on(
    RealtimeListenTypes.broadcast,
    ChannelFilter(
      event: 'location',
    ), (payload, [ref]) {
  print(payload);
});

// send `location` broadcast events
channel.send(
  type: RealtimeListenTypes.broadcast,
  event: 'location',
  payload: {'lat': 1.3521, 'lng': 103.8198},
);

// listen to presence states
channel.on(RealtimeListenTypes.presence, ChannelFilter(event: 'sync'),
    (payload, [ref]) {
  print(payload);
  print(channel.presenceState());
});

// subscribe to the above changes
channel.subscribe((status) async {
  if (status == 'SUBSCRIBED') {
    // if subscribed successfully, send presence event
    final status = await channel.track({'user_id': myUserId});
  }
});
```

## [0.1.15+1]

- fix: allow null access token to be passed

## [0.1.15]

- fix: use toString() instead of type cast error response

## [0.1.14]

- fix: number transformers

## [0.1.13]

- feat: add setAuth to send user Access Token to Realtime Server
- fix: don't apply toString() to json

## [0.1.12+1]

- fix: parsing bug of boolean values on WALRUS

## [0.1.12]

- feat: update transformers to accept already transformed walrus changes

## [0.1.11]

- chore: added X-Client-Info header

## [0.1.10]

- fix: converted `Callback` from typedef` to function types

## [0.1.9]

- fix: bug where array value is not properly emitted

## [0.1.8]

- fix: add strict typing to `convertChangeData()`

## [0.1.7]

- fix: heartbeatTimer not cancelled upon calling `socket.disconnect()`

## [0.1.6]

- fix: getting value from received response map

## [0.1.5]

- fix: bug where unsubscribe from '\*' type subscription throws exception

## [0.1.4]

- fix: timeout timer not starting

## [0.1.3]

- refactor: rename Column class to PostgresColumn

## [0.1.2]

- fix: subscription type '\*' does not fire callback bug

## [0.1.1]

- fix: converted typedefs in `RealtimeClient` to function types

## [0.1.0]

- fix: heartbeat event name

## [0.0.9]

- fix: default reconnectAfterMs function throws RangeError
- chore: update mocktail version

## [0.0.8]

- feature: Null-Safety

## [0.0.7]

- fix: Web compatibility

## [0.0.6]

- fix: RetryTimer `_tries` is not initialized

## [0.0.5]

- fix: transformers.convertColumn method

## [0.0.4]

- fix: convertChangeData.columns type to List<Map<String, dynamic>>

## [0.0.3]

- fix: binding filter bug on realtimeSubscription trigger method

## [0.0.2]

- chore: replace `Map` with `Map<String, dyanmic>`
- tidy up

## [0.0.1]

- chore: update README
- fix: convertChangeData columns param type

## [0.0.1-dev.5]

- fix: transformers convertChangeData method

## [0.0.1-dev.4]

- Improve docs

#### BREAKING CHANGES

- Rename `socket` to `RealtimeClient`
- Rename `channel` to `RealtimeSubscription`

## [0.0.1-dev.3]

- Update README Usage with more examples
- Update package description

## [0.0.1-dev.2]

- Update README

## [0.0.1-dev.1]

- Initial pre-release.
