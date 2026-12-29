## 3.0.0-dev.15

> Note: This release has breaking changes.

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))
 - **FIX**: read and write BC timestamps ([#2375](https://github.com/supabase/supabase-flutter/issues/2375)). ([fe261df1](https://github.com/supabase/supabase-flutter/commit/fe261df19fa29132be2fb07c444ee612a7e4bdd3))
 - **FEAT**(supabase): let a library add its own X-Client-Info parameters ([#2336](https://github.com/supabase/supabase-flutter/issues/2336)). ([7394f932](https://github.com/supabase/supabase-flutter/commit/7394f9325423c90fef608f8e0d3303f249192bee))
 - **BREAKING** **FEAT**: align PostgREST and Storage automatic retry with the auto_retry specs ([#2379](https://github.com/supabase/supabase-flutter/issues/2379)). ([0d4ea14e](https://github.com/supabase/supabase-flutter/commit/0d4ea14eed98e256bee3e0b4ffff0b49c1d0038f))

## 3.0.0-dev.14

 - **FIX**: let a custom X-Client-Info in any casing replace the default ([#2337](https://github.com/supabase/supabase-flutter/issues/2337)). ([c1a5b413](https://github.com/supabase/supabase-flutter/commit/c1a5b413276cdd5684a3159776ff6aacf654b289))
 - **FIX**(supabase): keep the abort signal on a redirect within the origin ([#2338](https://github.com/supabase/supabase-flutter/issues/2338)). ([2217f991](https://github.com/supabase/supabase-flutter/commit/2217f991db65f46728558634b93758a139c8415b))

## 3.0.0-dev.13

> Note: This release has breaking changes.

 - **FIX**: correct dartdocs that contradict the code ([#2287](https://github.com/supabase/supabase-flutter/issues/2287)). ([c133afcc](https://github.com/supabase/supabase-flutter/commit/c133afcc4c8581bb882266e58c7a6d8947a00f87))
 - **BREAKING** **REFACTOR**(postgrest): name the server time value serverTime ([#2264](https://github.com/supabase/supabase-flutter/issues/2264)). ([322c0d5e](https://github.com/supabase/supabase-flutter/commit/322c0d5ec8cb58747ae0e2c071182ea1e7f5b3ef))
 - **BREAKING** **FEAT**(auth): decide what a session URL holds from its parameters ([#2320](https://github.com/supabase/supabase-flutter/issues/2320)). ([22e8fc44](https://github.com/supabase/supabase-flutter/commit/22e8fc44a1210f0e33b0572c4d23fd0667f5b6db))

## 3.0.0-dev.12

> Note: This release has breaking changes.

 - **FIX**(realtime): read the Authorization header case insensitively ([#2233](https://github.com/supabase/supabase-flutter/issues/2233)). ([02b9524b](https://github.com/supabase/supabase-flutter/commit/02b9524bc9fe8e7828ab0c967050ad73a7387c1b))
 - **FEAT**(postgrest): let generated write types set a column to the server's current time ([#2217](https://github.com/supabase/supabase-flutter/issues/2217)). ([a9d7614e](https://github.com/supabase/supabase-flutter/commit/a9d7614e6cb8d9975691d286192d8b7897e663e6))
 - **BREAKING** **FEAT**(supabase): originate a trace context when no trace is active ([#1978](https://github.com/supabase/supabase-flutter/issues/1978)). ([dab9836c](https://github.com/supabase/supabase-flutter/commit/dab9836c3eb62b195e2c6cdd8f6ce76cd6c8fdaa))

## 3.0.0-dev.11

> Note: This release has breaking changes.

 - **FEAT**: follow the client_info spec in the X-Client-Info header ([#2178](https://github.com/supabase/supabase-flutter/issues/2178)). ([bbed98cb](https://github.com/supabase/supabase-flutter/commit/bbed98cb5d7d7f1b250d25c9dafc5ed03da63eea))
 - **DOCS**: remove constructor dartdocs that only restate the class ([#2153](https://github.com/supabase/supabase-flutter/issues/2153)). ([395a49b6](https://github.com/supabase/supabase-flutter/commit/395a49b66d478f2c17b440979ed9de4f0417b235))
 - **BREAKING** **FIX**: keep request queries out of exception text and personal data out of toString ([#2166](https://github.com/supabase/supabase-flutter/issues/2166)). ([fa447c92](https://github.com/supabase/supabase-flutter/commit/fa447c9291f2e038c8e9e41a71cfc257d04792c6))
 - **BREAKING** **FIX**(realtime): make RealtimeChannel type safe, including its broadcast and Postgres change API ([#2161](https://github.com/supabase/supabase-flutter/issues/2161)). ([9881a389](https://github.com/supabase/supabase-flutter/commit/9881a38922040b8764da55681bb05f996f078439))
 - **BREAKING** **FIX**: keep caller values inside their URL path segment ([#2164](https://github.com/supabase/supabase-flutter/issues/2164)). ([cfe0939f](https://github.com/supabase/supabase-flutter/commit/cfe0939f3f847852e71276bd0ebd7a28439c5096))

## 3.0.0-dev.10

 - **REFACTOR**: name the description argument of jsonObject and jsonObjectList ([#2097](https://github.com/supabase/supabase-flutter/issues/2097)). ([659cf76b](https://github.com/supabase/supabase-flutter/commit/659cf76b59a0ba7c4f3c91d67a1d181864fa9797))
 - **REFACTOR**: share the JsonFields helper through supabase_common ([#2082](https://github.com/supabase/supabase-flutter/issues/2082)). ([f45bc196](https://github.com/supabase/supabase-flutter/commit/f45bc19652ba4627e6d951d5a3605e2fa7c41eb6))
 - **FIX**: keep query strings, header values, payloads and user objects out of diagnostic logs ([#2095](https://github.com/supabase/supabase-flutter/issues/2095)). ([75d21fdc](https://github.com/supabase/supabase-flutter/commit/75d21fdc70651df26ba461d4b91f678a236c5e54))
 - **FIX**(realtime): read decoded JSON through JsonFields ([#2085](https://github.com/supabase/supabase-flutter/issues/2085)). ([84e18263](https://github.com/supabase/supabase-flutter/commit/84e182632087c852214dd1c03fd645fbf8af3e29))
 - **FEAT**(postgrest): send features=typed-api in X-Client-Info for typed API requests ([#2072](https://github.com/supabase/supabase-flutter/issues/2072)). ([a825ebd8](https://github.com/supabase/supabase-flutter/commit/a825ebd8c401da56a59ed6928c99137cf5241158))

## 3.0.0-dev.9

> Note: This release has breaking changes.

 - **FIX**(supabase_common): cancel the retry backoff on abort and honour long Retry-After and jitter at the cap ([#2043](https://github.com/supabase/supabase-flutter/issues/2043)). ([63dfd112](https://github.com/supabase/supabase-flutter/commit/63dfd1127fcef3c923913e5ed30542b595348f84))
 - **DOCS**: fix README, MIGRATION.md and skill content that disagrees with the v3 code ([#2039](https://github.com/supabase/supabase-flutter/issues/2039)). ([26073d57](https://github.com/supabase/supabase-flutter/commit/26073d57936bfc812cd96e7950c2127f2f6c9bbb))
 - **BREAKING** **FIX**(typegen): suffix names that clash with SDK and Flutter types, and decode unknown enum labels and infinite timestamps ([#2044](https://github.com/supabase/supabase-flutter/issues/2044)). ([96e7e88f](https://github.com/supabase/supabase-flutter/commit/96e7e88fcc4b87bbcf75c8579d78933adbe34010))
 - **BREAKING** **FIX**(postgrest): send DateTime filter operands with their offset from UTC ([#2024](https://github.com/supabase/supabase-flutter/issues/2024)). ([5248812b](https://github.com/supabase/supabase-flutter/commit/5248812bae286d9bdf16ccf9b57215db900ba2d8))
 - **BREAKING** **FIX**(supabase): keep the session token off static headers and parse service urls ([#2022](https://github.com/supabase/supabase-flutter/issues/2022)). ([919a940f](https://github.com/supabase/supabase-flutter/commit/919a940f68c026151ede499991963a5acae806e5))

## 3.0.0-dev.8

> Note: This release has breaking changes.

 - **FIX**(storage): harden resumable upload failure, cancel and record handling ([#1985](https://github.com/supabase/supabase-flutter/issues/1985)). ([bec2d2db](https://github.com/supabase/supabase-flutter/commit/bec2d2db418844dc12a69349ec4ad091d3aa6cd1))
 - **BREAKING** **REFACTOR**: move the Postgres value types to supabase_common ([#1993](https://github.com/supabase/supabase-flutter/issues/1993)). ([abd3148a](https://github.com/supabase/supabase-flutter/commit/abd3148ac21a1792412eb767683eaa0541598b0c))
 - **BREAKING** **FIX**: throw AccessTokenException when the accessToken callback fails ([#1989](https://github.com/supabase/supabase-flutter/issues/1989)). ([069478cd](https://github.com/supabase/supabase-flutter/commit/069478cdb44bb9493b7e54652588e4255b960500))
 - **BREAKING** **FEAT**(typegen): read multirange columns into a multirange type ([#1999](https://github.com/supabase/supabase-flutter/issues/1999)). ([e5b8bdeb](https://github.com/supabase/supabase-flutter/commit/e5b8bdebc835d5c7ce8153b623c938980563a064))
 - **BREAKING** **FEAT**(typegen): read geometric columns into value types ([#1998](https://github.com/supabase/supabase-flutter/issues/1998)). ([995cf727](https://github.com/supabase/supabase-flutter/commit/995cf7271ea46dc8530f6a896365a21beca9840a))
 - **BREAKING** **FEAT**(typegen): read inet and cidr columns into a network address type ([#1997](https://github.com/supabase/supabase-flutter/issues/1997)). ([ed69ae31](https://github.com/supabase/supabase-flutter/commit/ed69ae312021cdfdad5f54f9e59f064dd54d6ed3))
 - **BREAKING** **FEAT**(typegen): read pg_lsn and macaddr columns into value types ([#1994](https://github.com/supabase/supabase-flutter/issues/1994)). ([307fe4ad](https://github.com/supabase/supabase-flutter/commit/307fe4adbec1f63506054288512831cdc90b0f8f))
 - **BREAKING** **FEAT**(storage): report upload progress and download byte ranges ([#1981](https://github.com/supabase/supabase-flutter/issues/1981)). ([fc76df7d](https://github.com/supabase/supabase-flutter/commit/fc76df7d34f9332cede7f49371c9d4f7db624ff2))

## 3.0.0-dev.7

> Note: This release has breaking changes.

 - **REFACTOR**(auth): use package:clock for session expiry checks ([#1952](https://github.com/supabase/supabase-flutter/issues/1952)). ([e79ccbc5](https://github.com/supabase/supabase-flutter/commit/e79ccbc5e0de7dfb459eae9a161559d4116dc0e4))
 - **FIX**: honor Retry-After and abort signals in retries, and share one retry loop ([#1929](https://github.com/supabase/supabase-flutter/issues/1929)). ([7b74d7e5](https://github.com/supabase/supabase-flutter/commit/7b74d7e5cd994ecf68d8595b59a5119d049424db))
 - **BREAKING** **FIX**: decode unknown server values for open-set enums instead of throwing ([#1953](https://github.com/supabase/supabase-flutter/issues/1953)). ([7d22a986](https://github.com/supabase/supabase-flutter/commit/7d22a9861ee1a8aabdc1e834280c8233e24cc5f3))
 - **BREAKING** **FEAT**: make the request timeout an idle timeout and add it to auth, storage and functions ([#1938](https://github.com/supabase/supabase-flutter/issues/1938)). ([e312f31a](https://github.com/supabase/supabase-flutter/commit/e312f31a5e5d013b334c941bd66804521d783e41))
 - **BREAKING** **FEAT**: wrap transport failures and bring realtime into the SupabaseException hierarchy ([#1928](https://github.com/supabase/supabase-flutter/issues/1928)). ([c090fc98](https://github.com/supabase/supabase-flutter/commit/c090fc98bcb96bc9019df2ffbe3d3c40b8f3f759))

## 3.0.0-dev.6

 - **REFACTOR**: define shared HTTP header names in supabase_common ([#1917](https://github.com/supabase/supabase-flutter/issues/1917)). ([625d7c7c](https://github.com/supabase/supabase-flutter/commit/625d7c7c15c4c8ceb670e5ff7e9c5d18b42daa4f))

## 3.0.0-dev.5

 - **FEAT**(supabase): surface the server request id on exceptions ([#1885](https://github.com/supabase/supabase-flutter/issues/1885)). ([e28a6ad3](https://github.com/supabase/supabase-flutter/commit/e28a6ad3db192a186e427724d1b50a8ffdaa51bc))

## 3.0.0-dev.4

> Note: This release has breaking changes.

 - **BREAKING** **FEAT**(supabase): keep idle connections open for 60 seconds by default ([#1855](https://github.com/supabase/supabase-flutter/issues/1855)). ([db7f5cc9](https://github.com/supabase/supabase-flutter/commit/db7f5cc954fed323da10ec13030f8d5c26581fe8))

## 3.0.0-dev.3

> Note: This release has breaking changes.

 - **BREAKING** **FEAT**(storage): abort in-flight uploads and downloads via abortSignal ([#1831](https://github.com/supabase/supabase-flutter/issues/1831)). ([3c9d92e3](https://github.com/supabase/supabase-flutter/commit/3c9d92e31b29f16eca51b7bb1e1528436367c3eb))

## 3.0.0-dev.2

> Note: This release has breaking changes.

 - **DOCS**(supabase_common): enable public_member_api_docs ([#1770](https://github.com/supabase/supabase-flutter/issues/1770)). ([f0cda0f0](https://github.com/supabase/supabase-flutter/commit/f0cda0f0278a65c30d741d45b6c26bfc90d81a4c))
 - **BREAKING** **FEAT**(auth): let AuthClient own session persistence through one storage ([#1805](https://github.com/supabase/supabase-flutter/issues/1805)). ([a587f5af](https://github.com/supabase/supabase-flutter/commit/a587f5afbeee19ae069722b6b6a39b6c22dfb2c5))

## 3.0.0-dev.1

> Note: This release has breaking changes.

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

## 0.1.2

 - **REFACTOR**(supabase_common): share the local stack test configuration ([#1640](https://github.com/supabase/supabase-flutter/issues/1640)). ([a08f06d3](https://github.com/supabase/supabase-flutter/commit/a08f06d3b746d1fa5e3cd17c3370fe10466cb69b))

## 0.1.1

 - **REFACTOR**: extract shared code into supabase_common package ([#1573](https://github.com/supabase/supabase-flutter/issues/1573)). ([46601bbb](https://github.com/supabase/supabase-flutter/commit/46601bbb80ca2f52929f8e0c2a6e5456d3e32360))
 - **FIX**(supabase_common): align platform stats casing with other SDKs ([#1596](https://github.com/supabase/supabase-flutter/issues/1596)). ([97a6fa6e](https://github.com/supabase/supabase-flutter/commit/97a6fa6eb1f7d5f58b693a5e175fbfe4fe7d2c17))

## 0.1.0

 - Initial release. Shared internal utilities extracted from the Supabase client packages.
