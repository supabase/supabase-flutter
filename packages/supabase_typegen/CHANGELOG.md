## 0.12.0

> Note: This release has breaking changes.

 - **BREAKING** **FIX**(supabase_typegen): give a colliding type name to the object that owns it ([#2413](https://github.com/supabase/supabase-flutter/issues/2413)). ([2581b08d](https://github.com/supabase/supabase-flutter/commit/2581b08d413a236581650505ed174a3f4a8e0e4b))
 - **BREAKING** **FIX**(supabase_typegen): read a JSON column as PostgrestJson on the full row ([#2390](https://github.com/supabase/supabase-flutter/issues/2390)). ([568048fe](https://github.com/supabase/supabase-flutter/commit/568048fe278d9295abc81d97b3a79077688e7555))

## 0.11.0

> Note: This release has breaking changes.

 - **REFACTOR**: remove code comments ([#2386](https://github.com/supabase/supabase-flutter/issues/2386)). ([53dcfa63](https://github.com/supabase/supabase-flutter/commit/53dcfa63a403e7a53a89ba8406696586ecf21281))
 - **DOCS**: bring the package skills up to date with main ([#2381](https://github.com/supabase/supabase-flutter/issues/2381)). ([f07bab53](https://github.com/supabase/supabase-flutter/commit/f07bab53eff5af2297c1880e3c825b4084089eb7))
 - **BREAKING** **FIX**(supabase_typegen): keep contextual keywords such as type as member names ([#2384](https://github.com/supabase/supabase-flutter/issues/2384)). ([0e63cacf](https://github.com/supabase/supabase-flutter/commit/0e63cacf35d349b9814bd32b0544f07262116bef))
 - **BREAKING** **FEAT**: align PostgREST and Storage automatic retry with the auto_retry specs ([#2379](https://github.com/supabase/supabase-flutter/issues/2379)). ([0d4ea14e](https://github.com/supabase/supabase-flutter/commit/0d4ea14eed98e256bee3e0b4ffff0b49c1d0038f))

## 0.10.1

 - Update a dependency to the latest release.

## 0.10.0

> Note: This release has breaking changes.

 - **FIX**(postgrest): send rpc(get: true) as a POST for list, map and not. arguments ([#2273](https://github.com/supabase/supabase-flutter/issues/2273)). ([ef2b5495](https://github.com/supabase/supabase-flutter/commit/ef2b5495af455ad7d5c110446ab1c44da0510c31))
 - **FIX**(postgrest): read NaN and Infinity floats instead of throwing ([#2257](https://github.com/supabase/supabase-flutter/issues/2257)). ([ba643a11](https://github.com/supabase/supabase-flutter/commit/ba643a1186a4c53da1b2bd29ec29fdf66568d753))
 - **BREAKING** **REFACTOR**(postgrest): name the server time value serverTime ([#2264](https://github.com/supabase/supabase-flutter/issues/2264)). ([322c0d5e](https://github.com/supabase/supabase-flutter/commit/322c0d5ec8cb58747ae0e2c071182ea1e7f5b3ef))
 - **BREAKING** **FEAT**(typegen): offer get on generated calls of volatile functions ([#2331](https://github.com/supabase/supabase-flutter/issues/2331)). ([807d4f37](https://github.com/supabase/supabase-flutter/commit/807d4f37c910ae4bb5eb7dddf67c6b3e2df0ed10))

## 0.9.2

 - **FEAT**(postgrest): let generated write types set a column to the server's current time ([#2217](https://github.com/supabase/supabase-flutter/issues/2217)). ([a9d7614e](https://github.com/supabase/supabase-flutter/commit/a9d7614e6cb8d9975691d286192d8b7897e663e6))

## 0.9.1

 - **FIX**(typegen): keep stdin's descriptor taken so dart format does not hang ([#2175](https://github.com/supabase/supabase-flutter/issues/2175)). ([4be78a64](https://github.com/supabase/supabase-flutter/commit/4be78a6426a707f3395b5fcc59226cd72343e56a))
 - **FEAT**(typegen): warn when the project does not depend on supabase_typegen ([#2174](https://github.com/supabase/supabase-flutter/issues/2174)). ([2c39ca7a](https://github.com/supabase/supabase-flutter/commit/2c39ca7acde563bc7f3a769b3a2491f8cee46e6a))
 - **DOCS**: remove constructor dartdocs that only restate the class ([#2153](https://github.com/supabase/supabase-flutter/issues/2153)). ([395a49b6](https://github.com/supabase/supabase-flutter/commit/395a49b66d478f2c17b440979ed9de4f0417b235))
 - **DOCS**(typegen): add an example ([#2155](https://github.com/supabase/supabase-flutter/issues/2155)). ([e64b10c0](https://github.com/supabase/supabase-flutter/commit/e64b10c036f7e47f5cc258b2cf8a666d3989e372))

## 0.9.0

> Note: This release has breaking changes.

 - **FIX**(typegen): type the partial row getter of a column of an unknown type as Object? ([#2148](https://github.com/supabase/supabase-flutter/issues/2148)). ([5b720b51](https://github.com/supabase/supabase-flutter/commit/5b720b516fb00d3484cfaa091c62679abd0d1d67))
 - **FEAT**(typegen): generate typed getters for partial rows ([#2138](https://github.com/supabase/supabase-flutter/issues/2138)). ([48e0e47c](https://github.com/supabase/supabase-flutter/commit/48e0e47c01500a7800f350c2b9e456dbef6d0941))
 - **FEAT**(typegen): name the extensions a show import needs ([#2139](https://github.com/supabase/supabase-flutter/issues/2139)). ([efe9e947](https://github.com/supabase/supabase-flutter/commit/efe9e947baabb316b13fab746e36ceb5ab5dcd13))
 - **FEAT**(typegen): generate toJson and copyWith on the Insert and Update types ([#2137](https://github.com/supabase/supabase-flutter/issues/2137)). ([fcf2739f](https://github.com/supabase/supabase-flutter/commit/fcf2739f523c08bb6d035c59b5412db7048fc5cf))
 - **DOCS**(typegen): document --workdir and --remote=<db-url> for gen types ([#2134](https://github.com/supabase/supabase-flutter/issues/2134)). ([2e7d2f63](https://github.com/supabase/supabase-flutter/commit/2e7d2f636de297b527dc80d62b2bbdf36ead8189))
 - **BREAKING** **FIX**(typegen): make GET opt-in for generated function calls ([#2146](https://github.com/supabase/supabase-flutter/issues/2146)). ([584b48f5](https://github.com/supabase/supabase-flutter/commit/584b48f5036e851d9061c88720b1b5e85d2e0fac))
 - **BREAKING** **FEAT**(typegen): null writes SQL NULL in generated Insert/Update types and RPC arguments ([#2147](https://github.com/supabase/supabase-flutter/issues/2147)). ([53e34797](https://github.com/supabase/supabase-flutter/commit/53e347976ff7768f3926b139a41e6b713b1a12f4))
 - **BREAKING** **FEAT**(typegen): enums from check constraints, JSON Schema types and non-null RETURNS TABLE columns ([#2135](https://github.com/supabase/supabase-flutter/issues/2135)). ([f16172e2](https://github.com/supabase/supabase-flutter/commit/f16172e2a2661f7220778fa67ad13da457313d15))

## 0.8.2

 - **FIX**(typegen): key view columns into hidden-schema tables deterministically ([#2130](https://github.com/supabase/supabase-flutter/issues/2130)). ([c5953f73](https://github.com/supabase/supabase-flutter/commit/c5953f73f3fd5be62e00eb3b8be5b259b3aa6a8a))
 - **DOCS**(supabase_typegen): say when to regenerate the schema in the package skills ([#2115](https://github.com/supabase/supabase-flutter/issues/2115)). ([8bf5f102](https://github.com/supabase/supabase-flutter/commit/8bf5f10226f2f8305ff474660b55722080abf239))

## 0.8.1

 - **REFACTOR**: share the JsonFields helper through supabase_common ([#2082](https://github.com/supabase/supabase-flutter/issues/2082)). ([f45bc196](https://github.com/supabase/supabase-flutter/commit/f45bc19652ba4627e6d951d5a3605e2fa7c41eb6))
 - **FIX**(realtime): read decoded JSON through JsonFields ([#2085](https://github.com/supabase/supabase-flutter/issues/2085)). ([84e18263](https://github.com/supabase/supabase-flutter/commit/84e182632087c852214dd1c03fd645fbf8af3e29))
 - **FIX**: check the shape of auth payloads and onError results instead of catching TypeError ([#2081](https://github.com/supabase/supabase-flutter/issues/2081)). ([48cd29f2](https://github.com/supabase/supabase-flutter/commit/48cd29f2a2c36bc4f12a2b1c3bf6ce7013154881))
 - **FIX**: check input shapes instead of catching TypeError and NoSuchMethodError ([#2080](https://github.com/supabase/supabase-flutter/issues/2080)). ([b4d8fc01](https://github.com/supabase/supabase-flutter/commit/b4d8fc015466c9ba8065cec62963543d6c233108))

## 0.8.0

> Note: This release has breaking changes.

 - **BREAKING** **FEAT**(postgrest): a dedicated type for json and jsonb columns ([#2063](https://github.com/supabase/supabase-flutter/issues/2063)). ([fe3cbec3](https://github.com/supabase/supabase-flutter/commit/fe3cbec34cad3909040d4d471cbf79d13baf9fc1))

## 0.7.0

> Note: This release has breaking changes.

 - **FIX**(typegen): disambiguate embeds of opposite-direction keys and junction tables, alias embeds named like columns ([#2020](https://github.com/supabase/supabase-flutter/issues/2020)). ([587a2535](https://github.com/supabase/supabase-flutter/commit/587a2535f3da4875f3e0961d2e44e7abf38a3f67))
 - **FIX**(typegen): respect formatter settings on stdout and fail loudly on bad input ([#2023](https://github.com/supabase/supabase-flutter/issues/2023)). ([428d3052](https://github.com/supabase/supabase-flutter/commit/428d3052ebe8e2ca38bd90fa1d50f485873c1afd))
 - **FEAT**: ship agent skills with supabase_flutter, supabase, supabase_typegen and supabase_test ([#2011](https://github.com/supabase/supabase-flutter/issues/2011)). ([3f415f4e](https://github.com/supabase/supabase-flutter/commit/3f415f4e88a7d7c328583fb310480bd64d4bea9a))
 - **DOCS**: update every README to the v3 API ([#2008](https://github.com/supabase/supabase-flutter/issues/2008)). ([9357d479](https://github.com/supabase/supabase-flutter/commit/9357d479e5a12a1b72176e2846d714831da6b0f7))
 - **BREAKING** **FIX**(typegen): stop renaming generated types that clash with supabase_flutter and Flutter names ([#2047](https://github.com/supabase/supabase-flutter/issues/2047)). ([3d6a2b87](https://github.com/supabase/supabase-flutter/commit/3d6a2b874bc509f55887f44f4be093981e60c371))
 - **BREAKING** **FIX**(typegen): suffix names that clash with SDK and Flutter types, and decode unknown enum labels and infinite timestamps ([#2044](https://github.com/supabase/supabase-flutter/issues/2044)). ([96e7e88f](https://github.com/supabase/supabase-flutter/commit/96e7e88fcc4b87bbcf75c8579d78933adbe34010))
 - **BREAKING** **FIX**(postgrest): send DateTime filter operands with their offset from UTC ([#2024](https://github.com/supabase/supabase-flutter/issues/2024)). ([5248812b](https://github.com/supabase/supabase-flutter/commit/5248812bae286d9bdf16ccf9b57215db900ba2d8))

## 0.6.0

> Note: This release has breaking changes.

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

## 0.5.2

 - **FEAT**(typegen): generate typed RPC methods from rpcFunctions ([#1959](https://github.com/supabase/supabase-flutter/issues/1959)). ([82e457bb](https://github.com/supabase/supabase-flutter/commit/82e457bb197e698d21796ae1cb5fb6c09de8a6c5))

## 0.5.1

 - **FIX**(typegen): suffix a member named like a generated type ([#1921](https://github.com/supabase/supabase-flutter/issues/1921)). ([cf5624fa](https://github.com/supabase/supabase-flutter/commit/cf5624faff47f50546ce00348afb24cebc6b81ec))
 - **FIX**(typegen): suffix a schema object named function so the generated code compiles ([#1920](https://github.com/supabase/supabase-flutter/issues/1920)). ([9d27de5c](https://github.com/supabase/supabase-flutter/commit/9d27de5c725cbc5ff102bf5f18c274f76dbb0603))
 - **FIX**(typegen): generate a decoder for an enum named without ASCII letters ([#1919](https://github.com/supabase/supabase-flutter/issues/1919)). ([cf0256d9](https://github.com/supabase/supabase-flutter/commit/cf0256d908a935775fc6681a95159d2c31ebb5e1))
 - **FIX**(typegen): suffix members named like a core type so the generated code compiles ([#1914](https://github.com/supabase/supabase-flutter/issues/1914)). ([c885dd74](https://github.com/supabase/supabase-flutter/commit/c885dd7476f057f9444c4f7151f93da214252792))
 - **FEAT**(postgrest): add computed fields and computed relationships to the typed table surface ([#1905](https://github.com/supabase/supabase-flutter/issues/1905)). ([69e46365](https://github.com/supabase/supabase-flutter/commit/69e4636557617f2ea6c85fba1e69fc0f56b5ec76))
 - **FEAT**(supabase_typegen): default the generated import to the Supabase package the project depends on ([#1904](https://github.com/supabase/supabase-flutter/issues/1904)). ([a5c20985](https://github.com/supabase/supabase-flutter/commit/a5c20985d30c8d4ae138c5f4f8d77c68505bb489))

## 0.5.0

> Note: This release has breaking changes.

 - **FIX**(typegen): keep the document order of foreign keys when partitioning relationships ([#1894](https://github.com/supabase/supabase-flutter/issues/1894)). ([e1f4a83b](https://github.com/supabase/supabase-flutter/commit/e1f4a83b58e742067b831ffe0e496ae96ca02c69))
 - **FIX**(typegen): suffix a schema object named ArgumentError so the generated enums compile ([#1893](https://github.com/supabase/supabase-flutter/issues/1893)). ([03783d9e](https://github.com/supabase/supabase-flutter/commit/03783d9e203a4915a57cc6ea161e5fbef636372b))
 - **FIX**(supabase_typegen): order the view copies of a foreign key deterministically ([#1883](https://github.com/supabase/supabase-flutter/issues/1883)). ([6975f620](https://github.com/supabase/supabase-flutter/commit/6975f6205ae69b8c26e083a900dd5ae026f8d057))
 - **FEAT**(postgrest): type the embedded rows of a relation ([#1891](https://github.com/supabase/supabase-flutter/issues/1891)). ([0281f352](https://github.com/supabase/supabase-flutter/commit/0281f3527490df26bf6ae28a5a09566a129e57c9))
 - **BREAKING** **FEAT**(postgrest): type a partial select as a partial row instead of the full row ([#1897](https://github.com/supabase/supabase-flutter/issues/1897)). ([9378ac89](https://github.com/supabase/supabase-flutter/commit/9378ac891afb573f80992cea00dfb0efd73f583e))

## 0.4.0

> Note: This release has breaking changes.

 - **FIX**(supabase_typegen): format generated code for language version 3.8 ([#1874](https://github.com/supabase/supabase-flutter/issues/1874)). ([787b43f9](https://github.com/supabase/supabase-flutter/commit/787b43f911720fecad70964fb1c491ec09e26ace))
 - **BREAKING** **FEAT**(typegen): convert array elements the way their scalar columns are converted ([#1876](https://github.com/supabase/supabase-flutter/issues/1876)). ([727b82cc](https://github.com/supabase/supabase-flutter/commit/727b82ccc9e03a04b168080ffb30e5ad46c318fe))
 - **BREAKING** **FEAT**(typegen): map date, time and interval columns to PostgrestDate, PostgrestTime and PostgrestInterval ([#1875](https://github.com/supabase/supabase-flutter/issues/1875)). ([443190b2](https://github.com/supabase/supabase-flutter/commit/443190b2a0332d09e2eea2cf591d00e89646a1dc))
 - **BREAKING** **FEAT**(typegen): map pgvector columns to List<double> instead of Object? ([#1873](https://github.com/supabase/supabase-flutter/issues/1873)). ([74a957fd](https://github.com/supabase/supabase-flutter/commit/74a957fdf04968a0e7f9bbc43bdeb9f1b5dbca8a))

## 0.3.0

> Note: This release has breaking changes.

 - **FIX**(supabase_typegen): look up the configuration from an explicit directory ([#1867](https://github.com/supabase/supabase-flutter/issues/1867)). ([d0cee6c0](https://github.com/supabase/supabase-flutter/commit/d0cee6c0878ea43170982e6a505f7a422feac5f7))
 - **BREAKING** **FIX**(typegen): map bytea columns to Uint8List instead of String ([#1866](https://github.com/supabase/supabase-flutter/issues/1866)). ([2bb3ff02](https://github.com/supabase/supabase-flutter/commit/2bb3ff027968c4a590182876da03822a4104a375))
 - **BREAKING** **FEAT**(typegen): generate types for every exposed schema and route typed tables to their schema ([#1861](https://github.com/supabase/supabase-flutter/issues/1861)). ([6f9e716b](https://github.com/supabase/supabase-flutter/commit/6f9e716b9a55d8bf64ccad1829ee77bdbfc87caa))
 - **BREAKING** **FEAT**(postgrest): carry primary keys and relation columns on PostgrestTable and emit them from typegen ([#1859](https://github.com/supabase/supabase-flutter/issues/1859)). ([04ce54cf](https://github.com/supabase/supabase-flutter/commit/04ce54cfb96f64d69e1670522f2ef68183a7feb9))

## 0.2.0

> Note: This release has breaking changes.

 - **BREAKING** **FEAT**(postgrest): only accept the table's Insert and Update types on the typed builder ([#1849](https://github.com/supabase/supabase-flutter/issues/1849)). ([333cc5c3](https://github.com/supabase/supabase-flutter/commit/333cc5c3df57c76a40530437f8415b7621b761bd))

## 0.1.4

 - **FEAT**(supabase_typegen): introspect the database through the Supabase CLI ([#1837](https://github.com/supabase/supabase-flutter/issues/1837)). ([78d0f7aa](https://github.com/supabase/supabase-flutter/commit/78d0f7aae4e35799883bd8a4219b6b2e86d166fc))

## 0.1.3

 - **FEAT**(supabase_typegen): emit relation members from foreign key metadata ([#1809](https://github.com/supabase/supabase-flutter/issues/1809)). ([9efd2d19](https://github.com/supabase/supabase-flutter/commit/9efd2d194012868cb85017f89a0b0a465fd81826))
 - **FEAT**(postgrest): add typed ranges to the column-expression surface ([#1808](https://github.com/supabase/supabase-flutter/issues/1808)). ([5ad78b9e](https://github.com/supabase/supabase-flutter/commit/5ad78b9e42afd618b0a67e0bdc0c3f2f203f8df6))
 - **FEAT**(postgrest): route where, order and select through column expressions ([#1795](https://github.com/supabase/supabase-flutter/issues/1795)). ([2c350e5d](https://github.com/supabase/supabase-flutter/commit/2c350e5d29cdfc31370f56850d1a61f8ef10316e))

## 0.1.2

 - **FEAT**: add supabase_typegen package generating typed table definitions ([#1635](https://github.com/supabase/supabase-flutter/issues/1635)). ([6cfea7b1](https://github.com/supabase/supabase-flutter/commit/6cfea7b1cf4d4d7101f5971e4659fb1888e58506))

## 0.1.1

 - **FEAT**(typegen): add supabase_typegen skeleton package ([#1636](https://github.com/supabase/supabase-flutter/issues/1636)). ([91f26da0](https://github.com/supabase/supabase-flutter/commit/91f26da084369e88ad378127632d9326cef863a0))

## 0.1.0

 - Initial placeholder release reserving the `supabase_typegen` package name.
