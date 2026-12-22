## 3.0.0-dev.20

 - **FIX**(storage): accept any Cache-Control value in FileOptions.cacheControl ([#2415](https://github.com/supabase/supabase-flutter/issues/2415)). ([a975c044](https://github.com/supabase/supabase-flutter/commit/a975c044c774c3991bfc47949abd2dacddea2064))
 - **FEAT**(storage): support the abortIncompleteMultipartUpload lifecycle action ([#2402](https://github.com/supabase/supabase-flutter/issues/2402)). ([f773a869](https://github.com/supabase/supabase-flutter/commit/f773a869908fe2af1dc8d495240488cee29ce938))

## 3.0.0-dev.19

> Note: This release has breaking changes.

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))
 - **DOCS**(storage): describe list key as the last path segment and note FeatureNotEnabled ([#2368](https://github.com/supabase/supabase-flutter/issues/2368)). ([a5e314d4](https://github.com/supabase/supabase-flutter/commit/a5e314d42c8bff63aaa603386f7d4b86064ab845))
 - **BREAKING** **FEAT**: align PostgREST and Storage automatic retry with the auto_retry specs ([#2379](https://github.com/supabase/supabase-flutter/issues/2379)). ([0d4ea14e](https://github.com/supabase/supabase-flutter/commit/0d4ea14eed98e256bee3e0b4ffff0b49c1d0038f))

## 3.0.0-dev.18

 - **FIX**: let a custom X-Client-Info in any casing replace the default ([#2337](https://github.com/supabase/supabase-flutter/issues/2337)). ([c1a5b413](https://github.com/supabase/supabase-flutter/commit/c1a5b413276cdd5684a3159776ff6aacf654b289))

## 3.0.0-dev.17

> Note: This release has breaking changes.

 - **FIX**(storage): report only the confirmed bytes once a resumable chunk fails ([#2311](https://github.com/supabase/supabase-flutter/issues/2311)). ([183d7b76](https://github.com/supabase/supabase-flutter/commit/183d7b769e7f489b93a5658b15fa0917aba90acb))
 - **FIX**(storage): keep the trace of a resumable upload request across retries and errors ([#2315](https://github.com/supabase/supabase-flutter/issues/2315)). ([4f15ada1](https://github.com/supabase/supabase-flutter/commit/4f15ada1a678f717ea4f2e146bf54070b44f2074))
 - **FIX**(storage): drop client-side checks the storage service already enforces ([#2312](https://github.com/supabase/supabase-flutter/issues/2312)). ([3a8810c7](https://github.com/supabase/supabase-flutter/commit/3a8810c74f2c79cbe5405ea65207ba627b77978b))
 - **FIX**(storage): report a resumable upload over an existing object as KeyAlreadyExists ([#2299](https://github.com/supabase/supabase-flutter/issues/2299)). ([cba2fc34](https://github.com/supabase/supabase-flutter/commit/cba2fc342c556607e790b4cd0a9da995a56c7353))
 - **FIX**(storage): make StorageFileApi.bucketId non-nullable ([#2286](https://github.com/supabase/supabase-flutter/issues/2286)). ([5d676a90](https://github.com/supabase/supabase-flutter/commit/5d676a909a8ae4564dda51a5ae99231a8c241f0c))
 - **BREAKING** **FIX**: dispose and await every service client from SupabaseClient.dispose ([#2292](https://github.com/supabase/supabase-flutter/issues/2292)). ([439093b6](https://github.com/supabase/supabase-flutter/commit/439093b6b819c4406d1083c2783307cd41ebeb1c))

## 3.0.0-dev.16

> Note: This release has breaking changes.

 - **FIX**(storage): cancel the download when writeToFile fails before reading ([#2225](https://github.com/supabase/supabase-flutter/issues/2225)). ([be178a89](https://github.com/supabase/supabase-flutter/commit/be178a8952c34b1d8b29c22feebb0e5ce5ff3a13))
 - **FIX**(storage): reject dot segments in object keys ([#2205](https://github.com/supabase/supabase-flutter/issues/2205)). ([cb3e12da](https://github.com/supabase/supabase-flutter/commit/cb3e12da63dce387efde3a0bda456011b75c9009))
 - **FIX**(storage): read the Iceberg error envelope of analytics bucket errors ([#2202](https://github.com/supabase/supabase-flutter/issues/2202)). ([3ea91301](https://github.com/supabase/supabase-flutter/commit/3ea9130181c80210ecb3007181d091653c472190))
 - **BREAKING** **FIX**(storage): require topK in vector index queryVectors ([#2210](https://github.com/supabase/supabase-flutter/issues/2210)). ([4b0ef22e](https://github.com/supabase/supabase-flutter/commit/4b0ef22ea4e12e6ecf6532c974df4c97cdbb7e8d))
 - **BREAKING** **FEAT**(supabase): originate a trace context when no trace is active ([#1978](https://github.com/supabase/supabase-flutter/issues/1978)). ([dab9836c](https://github.com/supabase/supabase-flutter/commit/dab9836c3eb62b195e2c6cdd8f6ce76cd6c8fdaa))

## 3.0.0-dev.15

> Note: This release has breaking changes.

 - **FIX**(storage): keep resumable upload requests on the storage origin ([#2163](https://github.com/supabase/supabase-flutter/issues/2163)). ([ea15518c](https://github.com/supabase/supabase-flutter/commit/ea15518c76ad45501178912a7463c5b8411bed57))
 - **DOCS**: remove constructor dartdocs that only restate the class ([#2153](https://github.com/supabase/supabase-flutter/issues/2153)). ([395a49b6](https://github.com/supabase/supabase-flutter/commit/395a49b66d478f2c17b440979ed9de4f0417b235))
 - **BREAKING** **REFACTOR**: name the remaining auth and storage serializers fromJson and toJson ([#2165](https://github.com/supabase/supabase-flutter/issues/2165)). ([6efdfb92](https://github.com/supabase/supabase-flutter/commit/6efdfb92e0e22ef4716c61ee178b468493bfe9f7))
 - **BREAKING** **FIX**: keep request queries out of exception text and personal data out of toString ([#2166](https://github.com/supabase/supabase-flutter/issues/2166)). ([fa447c92](https://github.com/supabase/supabase-flutter/commit/fa447c9291f2e038c8e9e41a71cfc257d04792c6))
 - **BREAKING** **FIX**(supabase): remove the channels and resumable uploads of a user on sign-out ([#2162](https://github.com/supabase/supabase-flutter/issues/2162)). ([87dfe23d](https://github.com/supabase/supabase-flutter/commit/87dfe23dc24058141fc7572e084b0fe9d020bb3c))
 - **BREAKING** **FIX**(realtime): make RealtimeChannel type safe, including its broadcast and Postgres change API ([#2161](https://github.com/supabase/supabase-flutter/issues/2161)). ([9881a389](https://github.com/supabase/supabase-flutter/commit/9881a38922040b8764da55681bb05f996f078439))
 - **BREAKING** **FIX**: keep caller values inside their URL path segment ([#2164](https://github.com/supabase/supabase-flutter/issues/2164)). ([cfe0939f](https://github.com/supabase/supabase-flutter/commit/cfe0939f3f847852e71276bd0ebd7a28439c5096))

## 3.0.0-dev.14

> Note: This release has breaking changes.

 - **BREAKING** **FEAT**(storage): make list the cursor-based listing and drop the legacy list endpoint ([#2150](https://github.com/supabase/supabase-flutter/issues/2150)). ([11e1d189](https://github.com/supabase/supabase-flutter/commit/11e1d1890146c4efe2fd6702a93744c5055388ce))

## 3.0.0-dev.13

> Note: This release has breaking changes.

 - **FIX**(storage): find Content-Encoding in any casing when sizing a download ([#2109](https://github.com/supabase/supabase-flutter/issues/2109)). ([ed2c8748](https://github.com/supabase/supabase-flutter/commit/ed2c8748601788c47d21e91ba2174683cee88721))
 - **BREAKING** **FEAT**(storage): return the response head from downloadStream before the body ([#2105](https://github.com/supabase/supabase-flutter/issues/2105)). ([cdfd66cb](https://github.com/supabase/supabase-flutter/commit/cdfd66cb225d2a8a9fc8b334eaba3375b506da0d))

## 3.0.0-dev.12

 - **REFACTOR**: name the description argument of jsonObject and jsonObjectList ([#2097](https://github.com/supabase/supabase-flutter/issues/2097)). ([659cf76b](https://github.com/supabase/supabase-flutter/commit/659cf76b59a0ba7c4f3c91d67a1d181864fa9797))
 - **FIX**: build per request log messages lazily and lower redundant log records to fine ([#2101](https://github.com/supabase/supabase-flutter/issues/2101)). ([b7ccb177](https://github.com/supabase/supabase-flutter/commit/b7ccb177101b0f5564b32a9493d8bdc7e8a18b4d))
 - **FIX**(storage): align resumable upload errors, legacy list defaults and compliance entries with the spec ([#2098](https://github.com/supabase/supabase-flutter/issues/2098)). ([39cc36ab](https://github.com/supabase/supabase-flutter/commit/39cc36abcd684e77cb76e83dc029cebaf5398a95))
 - **FIX**: keep query strings, header values, payloads and user objects out of diagnostic logs ([#2095](https://github.com/supabase/supabase-flutter/issues/2095)). ([75d21fdc](https://github.com/supabase/supabase-flutter/commit/75d21fdc70651df26ba461d4b91f678a236c5e54))
 - **FIX**(realtime): read decoded JSON through JsonFields ([#2085](https://github.com/supabase/supabase-flutter/issues/2085)). ([84e18263](https://github.com/supabase/supabase-flutter/commit/84e182632087c852214dd1c03fd645fbf8af3e29))
 - **FIX**(storage): read decoded JSON through JsonFields ([#2083](https://github.com/supabase/supabase-flutter/issues/2083)). ([16884b1a](https://github.com/supabase/supabase-flutter/commit/16884b1addee942aaf4b0bf9cda04bcbd5f948c9))
 - **FEAT**(storage): add byte-capped collect and atomic write-to-file for streamed downloads ([#2103](https://github.com/supabase/supabase-flutter/issues/2103)). ([b7ec9e6a](https://github.com/supabase/supabase-flutter/commit/b7ec9e6ad7479fdbe4d07f6e63c174436a4debb5))
 - **FEAT**(storage): report download progress through an optional onProgress callback ([#2102](https://github.com/supabase/supabase-flutter/issues/2102)). ([c489fd47](https://github.com/supabase/supabase-flutter/commit/c489fd4755f6908b3a90c84effb5a2ddc3cce2e0))
 - **DOCS**: document SDK compatibility with Supabase services ([#2074](https://github.com/supabase/supabase-flutter/issues/2074)). ([072eee45](https://github.com/supabase/supabase-flutter/commit/072eee4561eea35ad9dc49886497fbec402ed848))

## 3.0.0-dev.11

 - **FIX**(storage): no retry after a fully sent upload times out, encode bucket ids, send client headers with signed uploads ([#2065](https://github.com/supabase/supabase-flutter/issues/2065)). ([54e705ec](https://github.com/supabase/supabase-flutter/commit/54e705ecbc7a4641223091fd4feae739af3a7e5e))

## 3.0.0-dev.10

> Note: This release has breaking changes.

 - **FIX**(supabase_common): cancel the retry backoff on abort and honour long Retry-After and jitter at the cap ([#2043](https://github.com/supabase/supabase-flutter/issues/2043)). ([63dfd112](https://github.com/supabase/supabase-flutter/commit/63dfd1127fcef3c923913e5ed30542b595348f84))
 - **FIX**(postgrest): buffer the untyped asStream result and correct dartdocs that disagree with behavior ([#2042](https://github.com/supabase/supabase-flutter/issues/2042)). ([ed797335](https://github.com/supabase/supabase-flutter/commit/ed797335edae3026cd00b2ad1642b6b92d78a7b0))
 - **BREAKING** **REFACTOR**(storage): consistent bucket option types, return shapes and hidden wire helpers ([#2019](https://github.com/supabase/supabase-flutter/issues/2019)). ([362f8f85](https://github.com/supabase/supabase-flutter/commit/362f8f85dc2e4b6607afa76d6e1617ee3c3e3985))
 - **BREAKING** **REFACTOR**(supabase_test): take HttpMethod for method matching and align names with supabase_flutter's testing helpers ([#2025](https://github.com/supabase/supabase-flutter/issues/2025)). ([941320dd](https://github.com/supabase/supabase-flutter/commit/941320dd1180e82feec5bd9ff0021c3774d88f57))
 - **BREAKING** **FIX**(iceberg): parse Supabase error bodies, add timeout and abort, and stop swallowing config errors ([#2038](https://github.com/supabase/supabase-flutter/issues/2038)). ([6ea556d3](https://github.com/supabase/supabase-flutter/commit/6ea556d3fd980021d5fd16414de7de19f76299c9))

## 3.0.0-dev.9

> Note: This release has breaking changes.

 - **FIX**(storage): harden resumable upload failure, cancel and record handling ([#1985](https://github.com/supabase/supabase-flutter/issues/1985)). ([bec2d2db](https://github.com/supabase/supabase-flutter/commit/bec2d2db418844dc12a69349ec4ad091d3aa6cd1))
 - **FIX**(storage): omit an empty transform when signing a URL ([#1979](https://github.com/supabase/supabase-flutter/issues/1979)). ([e22a8cde](https://github.com/supabase/supabase-flutter/commit/e22a8cdebc23c9b261ddd3a8f4f615fa987acbaf))
 - **FEAT**(storage): purge the CDN cache for the whole project ([#1987](https://github.com/supabase/supabase-flutter/issues/1987)). ([760cdb62](https://github.com/supabase/supabase-flutter/commit/760cdb62d5f89a52cef57407c1982c8ad4ee124f))
 - **FEAT**(storage): resumable uploads with pause, resume and cancel ([#1984](https://github.com/supabase/supabase-flutter/issues/1984)). ([23f25e2b](https://github.com/supabase/supabase-flutter/commit/23f25e2bd8507c5c202d99824ed1c0b43d6f0668))
 - **DOCS**(storage): say that a purge without transformations also drops the variants ([#1980](https://github.com/supabase/supabase-flutter/issues/1980)). ([eb621d29](https://github.com/supabase/supabase-flutter/commit/eb621d297f0fda74ac7b64659b6115d8464279b9))
 - **BREAKING** **FIX**: throw AccessTokenException when the accessToken callback fails ([#1989](https://github.com/supabase/supabase-flutter/issues/1989)). ([069478cd](https://github.com/supabase/supabase-flutter/commit/069478cdb44bb9493b7e54652588e4255b960500))
 - **BREAKING** **FEAT**(storage): report upload progress and download byte ranges ([#1981](https://github.com/supabase/supabase-flutter/issues/1981)). ([fc76df7d](https://github.com/supabase/supabase-flutter/commit/fc76df7d34f9332cede7f49371c9d4f7db624ff2))

## 3.0.0-dev.8

> Note: This release has breaking changes.

 - **FIX**(storage): exists reads the object info and is false only for a missing key ([#1947](https://github.com/supabase/supabase-flutter/issues/1947)). ([7c3f187f](https://github.com/supabase/supabase-flutter/commit/7c3f187fbac6ef3ce24418952ae387a744afb5c6))
 - **FIX**(storage): keep the trailing slash of the listPaginated prefix ([#1943](https://github.com/supabase/supabase-flutter/issues/1943)). ([76e3c0a8](https://github.com/supabase/supabase-flutter/commit/76e3c0a83cc08ce65ff854934354efe3b2ea59c2))
 - **BREAKING** **FIX**: decode unknown server values for open-set enums instead of throwing ([#1953](https://github.com/supabase/supabase-flutter/issues/1953)). ([7d22a986](https://github.com/supabase/supabase-flutter/commit/7d22a9861ee1a8aabdc1e834280c8233e24cc5f3))
 - **BREAKING** **FEAT**: make the request timeout an idle timeout and add it to auth, storage and functions ([#1938](https://github.com/supabase/supabase-flutter/issues/1938)). ([e312f31a](https://github.com/supabase/supabase-flutter/commit/e312f31a5e5d013b334c941bd66804521d783e41))
 - **BREAKING** **FEAT**: wrap transport failures and bring realtime into the SupabaseException hierarchy ([#1928](https://github.com/supabase/supabase-flutter/issues/1928)). ([c090fc98](https://github.com/supabase/supabase-flutter/commit/c090fc98bcb96bc9019df2ffbe3d3c40b8f3f759))

## 3.0.0-dev.7

> Note: This release has breaking changes.

 - **REFACTOR**: define shared HTTP header names in supabase_common ([#1917](https://github.com/supabase/supabase-flutter/issues/1917)). ([625d7c7c](https://github.com/supabase/supabase-flutter/commit/625d7c7c15c4c8ceb670e5ff7e9c5d18b42daa4f))
 - **BREAKING** **FEAT**(storage): upload the raw file body and stream files from disk ([#1911](https://github.com/supabase/supabase-flutter/issues/1911)). ([e1d18f8c](https://github.com/supabase/supabase-flutter/commit/e1d18f8c57ae19d4849862bb20d23e925bb459d4))

## 3.0.0-dev.6

 - **FEAT**(supabase): surface the server request id on exceptions ([#1885](https://github.com/supabase/supabase-flutter/issues/1885)). ([e28a6ad3](https://github.com/supabase/supabase-flutter/commit/e28a6ad3db192a186e427724d1b50a8ffdaa51bc))

## 3.0.0-dev.5

 - **REFACTOR**: prune redundant comments that restate the code below them ([#1852](https://github.com/supabase/supabase-flutter/issues/1852)). ([465b18ea](https://github.com/supabase/supabase-flutter/commit/465b18ea11bd6128e548cb9a55c35757feb6f041))

## 3.0.0-dev.4

> Note: This release has breaking changes.

 - **FIX**(storage): require a hostname label boundary before rewriting to the storage host ([#1838](https://github.com/supabase/supabase-flutter/issues/1838)). ([8ecbc4b2](https://github.com/supabase/supabase-flutter/commit/8ecbc4b2b6ee9376d3508d92b5428111d2705a89))
 - **FEAT**(storage): add file versioning and bucket lifecycle policies ([#1834](https://github.com/supabase/supabase-flutter/issues/1834)). ([564576ad](https://github.com/supabase/supabase-flutter/commit/564576adb75ada73b2f68573a0dfa82b5a91c3f1))
 - **BREAKING** **FEAT**(storage): abort in-flight uploads and downloads via abortSignal ([#1831](https://github.com/supabase/supabase-flutter/issues/1831)). ([3c9d92e3](https://github.com/supabase/supabase-flutter/commit/3c9d92e31b29f16eca51b7bb1e1528436367c3eb))

## 3.0.0-dev.3

 - **REFACTOR**: rename supabase_testing to supabase_test ([#1812](https://github.com/supabase/supabase-flutter/issues/1812)). ([1e15663d](https://github.com/supabase/supabase-flutter/commit/1e15663dbe8c673866f2e23191e185297dd4ae01))

## 3.0.0-dev.2

> Note: This release has breaking changes.

 - **FIX**(storage): normalize object paths consistently across all file operations ([#1761](https://github.com/supabase/supabase-flutter/issues/1761)). ([f58c3d1f](https://github.com/supabase/supabase-flutter/commit/f58c3d1f60fe102cd0d9235505241d1aeccb7075))
 - **DOCS**(storage_client): enable public_member_api_docs ([#1776](https://github.com/supabase/supabase-flutter/issues/1776)). ([6122a170](https://github.com/supabase/supabase-flutter/commit/6122a17070afc64db0c770496cdfb970cf55de17))
 - **BREAKING** **FIX**: return unmodifiable header views with controlled replacement ([#1764](https://github.com/supabase/supabase-flutter/issues/1764)). ([8343a9a8](https://github.com/supabase/supabase-flutter/commit/8343a9a8163610ea7bd4b157b6176f7a149512e8))

## 3.0.0-dev.1

> Note: This release has breaking changes.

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

## 2.8.0

 - **REFACTOR**(supabase_common): share the local stack test configuration ([#1640](https://github.com/supabase/supabase-flutter/issues/1640)). ([a08f06d3](https://github.com/supabase/supabase-flutter/commit/a08f06d3b746d1fa5e3cd17c3370fe10466cb69b))
 - **FEAT**(storage): add purgeCache to invalidate CDN cache for a single object ([#1607](https://github.com/supabase/supabase-flutter/issues/1607)). ([4acd0a01](https://github.com/supabase/supabase-flutter/commit/4acd0a01eadc2671c3f9446f323cab84e943aaeb))

## 2.7.0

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

## 2.6.0

 - **FEAT**(storage): add download option to signed and public URLs ([#1514](https://github.com/supabase/supabase-flutter/issues/1514)). ([2c0370c1](https://github.com/supabase/supabase-flutter/commit/2c0370c19ac08f6d9e5b09fd2025cbee0f6f3ec2))
 - **FEAT**(storage): add upsert option to createSignedUploadUrl ([#1515](https://github.com/supabase/supabase-flutter/issues/1515)). ([6f6ea5cd](https://github.com/supabase/supabase-flutter/commit/6f6ea5cd947a8b86fc5b7f8356f8e3db2ea08d36))

## 2.5.9

 - **FIX**(storage): percent-encode object paths in request URLs ([#1479](https://github.com/supabase/supabase-flutter/issues/1479)). ([ffe4c256](https://github.com/supabase/supabase-flutter/commit/ffe4c2562cd12aa11969ba4298a7f266caf771c0))

## 2.5.8

 - **REFACTOR**(storage_client): dedupe retry assertion and fetch options ([#1462](https://github.com/supabase/supabase-flutter/issues/1462)). ([ba4363ed](https://github.com/supabase/supabase-flutter/commit/ba4363ed7f55bb91ef7d4eac16118d139a83d4ae))
 - **REFACTOR**: dedupe bucket payload and OAuth launch logic ([#1463](https://github.com/supabase/supabase-flutter/issues/1463)). ([c5f9b247](https://github.com/supabase/supabase-flutter/commit/c5f9b2471c64d65b604802cbda36221cca0a6506))
 - **FIX**(storage): preserve sortBy defaults when list receives a partial sortBy ([#1490](https://github.com/supabase/supabase-flutter/issues/1490)). ([c68a9645](https://github.com/supabase/supabase-flutter/commit/c68a9645e22c9b7f3b148e7156a3c78394ceca96))
 - **FIX**: correctness fixes across gotrue, postgrest, storage, supabase and supabase_flutter ([#1445](https://github.com/supabase/supabase-flutter/issues/1445)). ([bf31389d](https://github.com/supabase/supabase-flutter/commit/bf31389d4adb64bad92205015224882ccd75d48a))

## 2.5.7

 - **FIX**: raise min Dart SDK to 3.4.0 across all packages ([#1409](https://github.com/supabase/supabase-flutter/issues/1409)). ([311f883f](https://github.com/supabase/supabase-flutter/commit/311f883f73406b60a0e95ea05e3444a4bab80c5a))

## 2.5.6

 - **FIX**(storage): handle null signedURL in createSignedUrls response ([#1385](https://github.com/supabase/supabase-flutter/issues/1385)). ([dd566b3b](https://github.com/supabase/supabase-flutter/commit/dd566b3bc82dac24c50084289867e80e9117cdf3))

## 2.5.5

 - **FIX**(storage): use toString() for statusCode to handle non-string types ([#1323](https://github.com/supabase/supabase-flutter/issues/1323)). ([b8583642](https://github.com/supabase/supabase-flutter/commit/b858364271144899f38e033c74437d0f1c52c6b4))

## 2.5.4

 - **FIX**: mark lastAccessedAt field as deprecated ([#1279](https://github.com/supabase/supabase-flutter/issues/1279)). ([cdf24dbc](https://github.com/supabase/supabase-flutter/commit/cdf24dbc075e263b69d508594b7e7150f18cd6d9))

## 2.5.3

 - **FIX**(storage): avoid duplicate Content-Type headers and header mutation ([#1359](https://github.com/supabase/supabase-flutter/issues/1359)). ([99d91367](https://github.com/supabase/supabase-flutter/commit/99d913673525cabdcf8c2466e58dcd406ab680e7))

## 2.5.2

 - **FIX**(types): improve JSON decoding resilience ([#1301](https://github.com/supabase/supabase-flutter/issues/1301)). ([1523f5d6](https://github.com/supabase/supabase-flutter/commit/1523f5d6dedb2f59af33f9783db84d27369ef10a))

## 2.5.1

 - **FIX**(storage): make dedicated storage host opt-in via useNewHostname flag ([#1329](https://github.com/supabase/supabase-flutter/issues/1329)). ([a6640823](https://github.com/supabase/supabase-flutter/commit/a66408231ac3451c7b761425d3609908fa9394bd))

## 2.5.0

 - **FEAT**(storage): add setHeader method for custom HTTP headers ([#1313](https://github.com/supabase/supabase-flutter/issues/1313)). ([99231538](https://github.com/supabase/supabase-flutter/commit/9923153836438c35e47482658f3156e997c8be1f))
 - **FEAT**(storage): add queryParams support to download method ([#1291](https://github.com/supabase/supabase-flutter/issues/1291)). ([6f56c193](https://github.com/supabase/supabase-flutter/commit/6f56c193c51d165ec23b4a31de7f2fce632529e8))
 - **FEAT**(storage_client): use dedicated storage host for storage lib (allows >50GB uploads) ([#1285](https://github.com/supabase/supabase-flutter/issues/1285)). ([8e0993c6](https://github.com/supabase/supabase-flutter/commit/8e0993c64cbb7f7aaaa6b989c85a26ac7249f884))

## 2.4.1

 - **REFACTOR**: Remove unnecessary parentheses in Bucket.fromJson ([#1201](https://github.com/supabase/supabase-flutter/issues/1201)). ([d729fa46](https://github.com/supabase/supabase-flutter/commit/d729fa46c7a914e2705048b1e490adcc0270143c))
 - **FIX**(storage): Resolve MultipartRequest finalization error in retry mechanism ([#1208](https://github.com/supabase/supabase-flutter/issues/1208)). ([2b818e08](https://github.com/supabase/supabase-flutter/commit/2b818e08e0f946bef21f0e8e9462f8122d3aa997))

## 2.4.0

 - **FEAT**(storage_client): Custom-metadata, exists, info methods ([#1023](https://github.com/supabase/supabase-flutter/issues/1023)). ([4d3f4bf5](https://github.com/supabase/supabase-flutter/commit/4d3f4bf5aee3216e76c063400b80de4aad0d3644))

## 2.3.1

 - **DOCS**: Fix typos ([#1108](https://github.com/supabase/supabase-flutter/issues/1108)). ([46b483f8](https://github.com/supabase/supabase-flutter/commit/46b483f83a70fb7785ef3bccca6849fa6b07852c))

## 2.3.0

 - **FEAT**: Support mime 2.0.0 ([#1079](https://github.com/supabase/supabase-flutter/pull/1079)).

## 2.2.0

 - **FEAT**: Add logging ([#1042](https://github.com/supabase/supabase-flutter/issues/1042)). ([d1ecabd7](https://github.com/supabase/supabase-flutter/commit/d1ecabd77881a0488d2d4b41ea5ee5abda6c5c35))

## 2.1.0

 - **FEAT**(storage_client): Support copy/move to different bucket ([#1043](https://github.com/supabase/supabase-flutter/issues/1043)). ([e095c14e](https://github.com/supabase/supabase-flutter/commit/e095c14e29e82cceb96220b5d73e67d991909478))

## 2.0.3

 - **FIX**: Upgrade `web_socket_channel` for supporting `web: ^1.0.0` and therefore WASM compilation on web ([#992](https://github.com/supabase/supabase-flutter/issues/992)). ([7da68565](https://github.com/supabase/supabase-flutter/commit/7da68565a7aa578305b099d7af755a7b0bcaca46))

## 2.0.2

 - **CHORE**: Add some comments on storage symbols ([#938](https://github.com/supabase/supabase-flutter/issues/938)).

## 2.0.1

 - **FIX**: Use per client fetch instance ([#818](https://github.com/supabase/supabase-flutter/issues/818)). ([0f3182c4](https://github.com/supabase/supabase-flutter/commit/0f3182c4f34ca5096b6dd747edf6ade0d1ec1c9e))

## 2.0.0

 - Graduate package to a stable release. See pre-releases prior to this version for changelog entries.

## 2.0.0-dev.0

> Note: This release has breaking changes.

 - **BREAKING** **REFACTOR**: use Dart 3 ([#598](https://github.com/supabase/supabase-flutter/issues/598)). ([02c4071a](https://github.com/supabase/supabase-flutter/commit/02c4071aaf2792d365792eed18ec65d09af4c247))
 
## 1.5.4

 - **FIX**: compile with webdev ([#653](https://github.com/supabase/supabase-flutter/issues/653)). ([23242287](https://github.com/supabase/supabase-flutter/commit/232422874df7f09fcf76ab5879822741a7272245))

## 1.5.3

 - **FIX**: compile with webdev ([#653](https://github.com/supabase/supabase-flutter/issues/653)). ([23242287](https://github.com/supabase/supabase-flutter/commit/232422874df7f09fcf76ab5879822741a7272245))

## 1.5.2

 - **FIX**(storage_client): prevent the SDK from throwing when null path was returned from calling `createSignedUrls()` ([#599](https://github.com/supabase/supabase-flutter/issues/599)). ([e25a70d6](https://github.com/supabase/supabase-flutter/commit/e25a70d67aeaa8844a0a8dca8385a3637b4ffd42))

## 1.5.1

 - **REFACTOR**: bump minimum Dart SDK version to 2.17.0 ([#510](https://github.com/supabase/supabase-flutter/issues/510)). ([ed927ee0](https://github.com/supabase/supabase-flutter/commit/ed927ee061272f61c84ee3ee145bb4e8c0eae59a))

## 1.5.0

 - **FEAT**(storage_client): upload signed URL ([#495](https://github.com/supabase/supabase-flutter/issues/495)). ([f330d19b](https://github.com/supabase/supabase-flutter/commit/f330d19b6c15aeb2748952164619e4486f2012ac))

## 1.4.1

 - **FIX**: Update http dependency constraints ([#491](https://github.com/supabase/supabase-flutter/issues/491)). ([825d0737](https://github.com/supabase/supabase-flutter/commit/825d07375d873b2a56b31c7cc881cb3a4226a8fd))

## 1.4.0

 - **FEAT**: update dependency constraints to sdk < 4.0.0 ([#474](https://github.com/supabase/supabase-flutter/issues/474)). ([7894bc70](https://github.com/supabase/supabase-flutter/commit/7894bc70a154b68cb62507262470504188f32c06))

## 1.3.1

 - chore: move the repo into supabase-flutter monorepo

## [1.3.0]

- feat: add custom file size limit and mime types restrictions at bucket level [#58](https://github.com/supabase/storage-dart/pull/58)
- feat: add a quality option for image transformation [#59](https://github.com/supabase/storage-dart/pull/59)
- feat: add format option for webp support [#60](https://github.com/supabase/storage-dart/pull/60)
- fix: `copy()` method on storage files [#61](https://github.com/supabase/storage-dart/pull/61)

## [1.2.5]

- chore: Add more description on pubspec.yaml [#55](https://github.com/supabase/storage-dart/pull/55)

## [1.2.4]

- fix: return correct URLs for `createSignedUrls` [#53](https://github.com/supabase/storage-dart/pull/53)

## [1.2.3]

- feat: add setAuth method [#52](https://github.com/supabase/storage-dart/pull/52)

## [1.2.2]

- fix: properly parse content type [#50](https://github.com/supabase/storage-dart/pull/50)

## [1.2.1]

- fix: correct path parameter documentation [#48](https://github.com/supabase/storage-dart/pull/48)

## [1.2.0]

- feat: add transform option to `createSignedUrl()`, `getPublicUrl()`, and `.download()` to transform images on the fly [#46](https://github.com/supabase/storage-dart/pull/46)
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

## [1.1.0]

- feat: add retry on file upload failure when offline ([#44](https://github.com/supabase/storage-dart/pull/44))
  ```dart
  // The following code will instantiate storage client that will retry upload operations up to 10 times.
  final storage = SupabaseStorageClient(url, headers, retryAttempts: 10);
  ```

## [1.0.0]

- chore: v1.0.0 release 🚀
- BREAKING: set minimum Dart SDK to 2.14.0 ([#42](https://github.com/supabase-community/storage-dart/pull/42))

## [1.0.0-dev.4]

- BREAKING: Update type of `metadata` of `FileObject` to `Map<String, dynamic>`

## [1.0.0-dev.3]

- feat: exported `StorageFileApi`

## [1.0.0-dev.2]

- fix: don't export `FetchOptions`
- feat: `StorageException` implements `Exception`

## [1.0.0-dev.1]

- BREAKING: error is now thrown instead of returned within the responses.
Before:
```dart
final response = await ....;
if (response.hasError) {
  final error = response.error!;
  // handle error
} else {
  final data = response.data!;
  // handle data
}
```

Now:
```dart
try {
  final data = await ....;
} on StorageException catch (error) {
  // handle storage errors
} catch (error) {
  // handle other errors
} 
```
- feat: added `createSignedUrls` to create signed URLs in bulk.
- feat: added `copy` method to copy a file to another path.
- feat: added support for custom http client

## [0.0.6+2]

- fix: add status code to `StorageError` within `Fetch`

## [0.0.6+1]

- fix: Bug where `move()` does not work properly

## [0.0.6]

- feat: set custom mime/Content-Type from `FileOptions`
- fix: Move `StorageError` to `types.dart`

## [0.0.5]

- fix: Set `X-Client-Info` header

## [0.0.4]

- fix: Set default meme type to `application/octet-stream` when meme type not found.

## [0.0.3]

- BREAKING CHANGE: rework upload/update binary file methods by removing BinaryFile class and supporting Uint8List directly instead.

## [0.0.2]

- feat: support upload/update binary file
- fix: docker-compose for unit test
- fix: method comment format

## [0.0.1]

- feat: add upsert option to upload
- Initial Release

## [0.0.1-dev.3]

- feat: add public option for createBucket method, and add updateBucket
- feat: add getPublicUrl

## [0.0.1-dev.2]

- fix: replaced dart:io with universal_io
- chore: add example
- chore: update README

## [0.0.1-dev.1]

- Initial pre-release.
