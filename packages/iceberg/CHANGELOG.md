## 0.6.2

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))

## 0.6.1

 - Update a dependency to the latest release.

## 0.6.0

> Note: This release has breaking changes.

 - **BREAKING** **FIX**: dispose and await every service client from SupabaseClient.dispose ([#2292](https://github.com/supabase/supabase-flutter/issues/2292)). ([439093b6](https://github.com/supabase/supabase-flutter/commit/439093b6b819c4406d1083c2783307cd41ebeb1c))

## 0.5.0

> Note: This release has breaking changes.

 - **DOCS**(iceberg): note operations Supabase analytics buckets do not support ([#2198](https://github.com/supabase/supabase-flutter/issues/2198)). ([7b353af7](https://github.com/supabase/supabase-flutter/commit/7b353af745c70c505d5fbd90fcb43935e40bf609))
 - **BREAKING** **FEAT**(supabase): originate a trace context when no trace is active ([#1978](https://github.com/supabase/supabase-flutter/issues/1978)). ([dab9836c](https://github.com/supabase/supabase-flutter/commit/dab9836c3eb62b195e2c6cdd8f6ce76cd6c8fdaa))

## 0.4.0

> Note: This release has breaking changes.

 - **BREAKING** **FIX**: keep request queries out of exception text and personal data out of toString ([#2166](https://github.com/supabase/supabase-flutter/issues/2166)). ([fa447c92](https://github.com/supabase/supabase-flutter/commit/fa447c9291f2e038c8e9e41a71cfc257d04792c6))
 - **BREAKING** **FIX**(realtime): make RealtimeChannel type safe, including its broadcast and Postgres change API ([#2161](https://github.com/supabase/supabase-flutter/issues/2161)). ([9881a389](https://github.com/supabase/supabase-flutter/commit/9881a38922040b8764da55681bb05f996f078439))
 - **BREAKING** **FIX**: keep caller values inside their URL path segment ([#2164](https://github.com/supabase/supabase-flutter/issues/2164)). ([cfe0939f](https://github.com/supabase/supabase-flutter/commit/cfe0939f3f847852e71276bd0ebd7a28439c5096))

## 0.3.1

 - **FIX**: build per request log messages lazily and lower redundant log records to fine ([#2101](https://github.com/supabase/supabase-flutter/issues/2101)). ([b7ccb177](https://github.com/supabase/supabase-flutter/commit/b7ccb177101b0f5564b32a9493d8bdc7e8a18b4d))
 - **FIX**: keep query strings, header values, payloads and user objects out of diagnostic logs ([#2095](https://github.com/supabase/supabase-flutter/issues/2095)). ([75d21fdc](https://github.com/supabase/supabase-flutter/commit/75d21fdc70651df26ba461d4b91f678a236c5e54))
 - **FIX**(realtime): read decoded JSON through JsonFields ([#2085](https://github.com/supabase/supabase-flutter/issues/2085)). ([84e18263](https://github.com/supabase/supabase-flutter/commit/84e182632087c852214dd1c03fd645fbf8af3e29))
 - **FIX**(iceberg): read decoded JSON through JsonFields ([#2084](https://github.com/supabase/supabase-flutter/issues/2084)). ([607d1514](https://github.com/supabase/supabase-flutter/commit/607d15143a5c68b230d23962f77e1d45973cd52c))

## 0.3.0

> Note: This release has breaking changes.

 - **FIX**(supabase_common): cancel the retry backoff on abort and honour long Retry-After and jitter at the cap ([#2043](https://github.com/supabase/supabase-flutter/issues/2043)). ([63dfd112](https://github.com/supabase/supabase-flutter/commit/63dfd1127fcef3c923913e5ed30542b595348f84))
 - **DOCS**: update every README to the v3 API ([#2008](https://github.com/supabase/supabase-flutter/issues/2008)). ([9357d479](https://github.com/supabase/supabase-flutter/commit/9357d479e5a12a1b72176e2846d714831da6b0f7))
 - **BREAKING** **FIX**(typegen): suffix names that clash with SDK and Flutter types, and decode unknown enum labels and infinite timestamps ([#2044](https://github.com/supabase/supabase-flutter/issues/2044)). ([96e7e88f](https://github.com/supabase/supabase-flutter/commit/96e7e88fcc4b87bbcf75c8579d78933adbe34010))
 - **BREAKING** **FIX**(iceberg): parse Supabase error bodies, add timeout and abort, and stop swallowing config errors ([#2038](https://github.com/supabase/supabase-flutter/issues/2038)). ([6ea556d3](https://github.com/supabase/supabase-flutter/commit/6ea556d3fd980021d5fd16414de7de19f76299c9))

## 0.2.1

 - Update a dependency to the latest release.

## 0.2.0

> Note: This release has breaking changes.

 - **BREAKING** **FIX**: decode unknown server values for open-set enums instead of throwing ([#1953](https://github.com/supabase/supabase-flutter/issues/1953)). ([7d22a986](https://github.com/supabase/supabase-flutter/commit/7d22a9861ee1a8aabdc1e834280c8233e24cc5f3))
 - **BREAKING** **FEAT**: wrap transport failures and bring realtime into the SupabaseException hierarchy ([#1928](https://github.com/supabase/supabase-flutter/issues/1928)). ([c090fc98](https://github.com/supabase/supabase-flutter/commit/c090fc98bcb96bc9019df2ffbe3d3c40b8f3f759))

## 0.1.5

 - **REFACTOR**: define shared HTTP header names in supabase_common ([#1917](https://github.com/supabase/supabase-flutter/issues/1917)). ([625d7c7c](https://github.com/supabase/supabase-flutter/commit/625d7c7c15c4c8ceb670e5ff7e9c5d18b42daa4f))

## 0.1.4

 - Update a dependency to the latest release.

## 0.1.3

 - Update a dependency to the latest release.

## 0.1.2

 - Update a dependency to the latest release.

## 0.1.1

 - **REFACTOR**: rename supabase_testing to supabase_test ([#1812](https://github.com/supabase/supabase-flutter/issues/1812)). ([1e15663d](https://github.com/supabase/supabase-flutter/commit/1e15663dbe8c673866f2e23191e185297dd4ae01))

## 0.1.0

 - Initial release. Apache Iceberg REST Catalog client extracted from storage_client.
 - **REFACTOR**: share the test helpers through supabase_common ([#1745](https://github.com/supabase/supabase-flutter/issues/1745)). ([bcb41fa4](https://github.com/supabase/supabase-flutter/commit/bcb41fa4d9ef840c0380e641d3e45968084090c8))
 - **REFACTOR**: share the auth callback parameters and secure random helpers ([#1744](https://github.com/supabase/supabase-flutter/issues/1744)). ([66ac4901](https://github.com/supabase/supabase-flutter/commit/66ac4901c684b83faae96e13ac560d7efdac158e))
 - **FEAT**: introduce the supabase_testing package ([#1747](https://github.com/supabase/supabase-flutter/issues/1747)). ([5a3aa9b4](https://github.com/supabase/supabase-flutter/commit/5a3aa9b4265385e3d747ca70ad499102fa388ee9))
 - **BREAKING** **REFACTOR**(storage): share one SortDirection enum across the packages ([#1752](https://github.com/supabase/supabase-flutter/issues/1752)). ([38396ed5](https://github.com/supabase/supabase-flutter/commit/38396ed5a40d04f24096a816bfead0d57f440394))
 - **BREAKING** **REFACTOR**: rework logging to emit only through the supabase logger hierarchy ([#1741](https://github.com/supabase/supabase-flutter/issues/1741)). ([d1642c80](https://github.com/supabase/supabase-flutter/commit/d1642c80c60d93cf3bf7919b0cef775470275ed9))
 - **BREAKING** **REFACTOR**(storage): move the Iceberg catalog into its own package ([#1711](https://github.com/supabase/supabase-flutter/issues/1711)). ([26fc503d](https://github.com/supabase/supabase-flutter/commit/26fc503d8a452f2ce6292c55bcee1f32784fb52d))
