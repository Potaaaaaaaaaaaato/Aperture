# Inventaire des dépendances et sources

MPVKit 0.41.0-av5, reconstruit en GPLv3 sans `--enable-nonfree`, conserve les
options du fork et ses six correctifs de lecteur. uavs3d et libdovi sont reconstruits depuis
leurs sources figées, avec le compilateur Rust nightly-2025-12-22 et son runtime source. Les autres bibliothèques précompilées sont identifiées par
URL et SHA-256 dans `Scripts/Distribution/engine.lock.json`.

Les révisions ci-dessous sont figées dans `Scripts/Distribution/sources.lock.json`.
L’archive des sources correspondantes inclut leurs fichiers complets, sous-modules,
recettes, correctifs et les archives source Rust vérifiées par empreinte.
Le tableau comprend aussi les sources d’outils et de tests conservées dans les
projets amont ; toutes ne sont pas liées à l’exécutable final.
Les copyrights et conditions détaillées sont conservés dans `Licenses/ThirdParty/`.
Le package Swift local ApertureCore n’a aucune dépendance Swift externe.

## Projets, sous-modules et recettes

| Source | Dépôt | Révision exacte |
| --- | --- | --- |
| libraries/FFmpeg | [https://github.com/FFmpeg/FFmpeg](https://github.com/FFmpeg/FFmpeg) | `9047fa1b084f76b1b4d065af2d743df1b40dfb56` |
| libraries/LuaJIT | [https://github.com/LuaJIT/LuaJIT](https://github.com/LuaJIT/LuaJIT) | `eba91fceb67a0a0163a9222869bf254c988c48c4` |
| libraries/MoltenVK | [https://github.com/KhronosGroup/MoltenVK](https://github.com/KhronosGroup/MoltenVK) | `db445ff2042d9ce348c439ad8451112f354b8d2a` |
| libraries/MoltenVK/External/SPIRV-Cross | [https://github.com/KhronosGroup/SPIRV-Cross.git](https://github.com/KhronosGroup/SPIRV-Cross.git) | `adec7acbf41a988713cdb85f93f26c8ca5ea863e` |
| libraries/MoltenVK/External/SPIRV-Tools | [https://github.com/KhronosGroup/SPIRV-Tools.git](https://github.com/KhronosGroup/SPIRV-Tools.git) | `262bdab48146c937467f826699a40da0fdfc0f1a` |
| libraries/MoltenVK/External/SPIRV-Tools/external/spirv-headers | [https://github.com/KhronosGroup/SPIRV-Headers.git](https://github.com/KhronosGroup/SPIRV-Headers.git) | `b824a462d4256d720bebb40e78b9eb8f78bbb305` |
| libraries/MoltenVK/External/Volk | [https://github.com/zeux/Volk.git](https://github.com/zeux/Volk.git) | `59660878571aa99e3c9a366bb1d19fdcd701f0e7` |
| libraries/MoltenVK/External/Vulkan-Headers | [https://github.com/KhronosGroup/Vulkan-Headers.git](https://github.com/KhronosGroup/Vulkan-Headers.git) | `6aefb8eb95c8e170d0805fd0f2d02832ec1e099a` |
| libraries/MoltenVK/External/Vulkan-Tools | [https://github.com/KhronosGroup/Vulkan-Tools.git](https://github.com/KhronosGroup/Vulkan-Tools.git) | `013058f74e2356347f8d9317233bc769816c9dfb` |
| libraries/MoltenVK/External/cereal | [https://github.com/USCiLab/cereal.git](https://github.com/USCiLab/cereal.git) | `a56bad8bbb770ee266e930c95d37fff2a5be7fea` |
| libraries/SPIRV-Cross-placebo | [https://github.com/KhronosGroup/SPIRV-Cross](https://github.com/KhronosGroup/SPIRV-Cross) | `2c32b6bf86f3c4a5539aa1f0bacbd59fe61759cf` |
| libraries/dav1d | [https://github.com/videolan/dav1d](https://github.com/videolan/dav1d) | `c720f4d3556a01916324aea155555d3efba842e8` |
| libraries/dovi_tool | [https://github.com/quietvoid/dovi_tool](https://github.com/quietvoid/dovi_tool) | `4fd2b2235c9f93582dd4a00e65ee34a07800afd7` |
| libraries/freetype | [https://github.com/freetype/freetype](https://github.com/freetype/freetype) | `e8ebfe988b5f57bfb9a3ecb13c70d9791bce9ecf` |
| libraries/freetype/subprojects/dlg | [https://github.com/nyorain/dlg.git](https://github.com/nyorain/dlg.git) | `d142e646e263c89f93663e027c2f0d03739ab42d` |
| libraries/fribidi | [https://github.com/fribidi/fribidi](https://github.com/fribidi/fribidi) | `6428d8469e536bcbb6e12c7b79ba6659371c435a` |
| libraries/gmp | [https://github.com/alisw/GMP](https://github.com/alisw/GMP) | `2bbd52703e5af82509773264bfbd20ff8464804f` |
| libraries/gnutls | [https://github.com/gnutls/gnutls](https://github.com/gnutls/gnutls) | `b841c70e101311f5711ad9fd5d24d33684c2c76d` |
| libraries/gnutls/cligen | [https://gitlab.com/gnutls/cligen.git](https://gitlab.com/gnutls/cligen.git) | `59911854af60377b045ec8db88ae969b5bad1f66` |
| libraries/gnutls/devel/abi-dump | [https://gitlab.com/gnutls/abi-dump.git](https://gitlab.com/gnutls/abi-dump.git) | `b847a0ff4dcd9be6ab6decdeb342431256d09888` |
| libraries/gnutls/devel/libtasn1 | [https://gitlab.com/gnutls/libtasn1.git](https://gitlab.com/gnutls/libtasn1.git) | `6b45b25e94ea538192cc0f97e9ad57171d1c6374` |
| libraries/gnutls/devel/nettle | [https://gitlab.com/gnutls/nettle.git](https://gitlab.com/gnutls/nettle.git) | `40178e78ae73ec2a8cda8cd53664df9c73ac1961` |
| libraries/gnutls/devel/openssl | [https://github.com/openssl/openssl.git](https://github.com/openssl/openssl.git) | `a7e992847de83aa36be0c399c89db3fb827b0be2` |
| libraries/gnutls/devel/openssl/cloudflare-quiche | [https://github.com/cloudflare/quiche](https://github.com/cloudflare/quiche) | `7ab6a55cfe471267d61e4d28ba43d41defcd87e0` |
| libraries/gnutls/devel/openssl/cloudflare-quiche/quiche/deps/boringssl | [https://github.com/google/boringssl.git](https://github.com/google/boringssl.git) | `f1c75347daa2ea81a941e953f2263e0a4d970c8d` |
| libraries/gnutls/devel/openssl/fuzz/corpora | [https://github.com/openssl/fuzz-corpora](https://github.com/openssl/fuzz-corpora) | `8663e2d71fa934e7846fa4c5fb6de7cb3afc53fd` |
| libraries/gnutls/devel/openssl/gost-engine | [https://github.com/gost-engine/engine](https://github.com/gost-engine/engine) | `2a8a5e0ecaa3e3d6f4ec722a49aa72476755c2b7` |
| libraries/gnutls/devel/openssl/gost-engine/libprov | [https://github.com/provider-corner/libprov.git](https://github.com/provider-corner/libprov.git) | `8a126e09547630ef900177625626b6156052f0ee` |
| libraries/gnutls/devel/openssl/krb5 | [https://github.com/krb5/krb5](https://github.com/krb5/krb5) | `aa9b4a2a64046afd2fab7cb49c346295874a5fb6` |
| libraries/gnutls/devel/openssl/oqs-provider | [https://github.com/open-quantum-safe/oqs-provider.git](https://github.com/open-quantum-safe/oqs-provider.git) | `8c746d7e294d6948c2f361a8f2fa376a63a2db30` |
| libraries/gnutls/devel/openssl/pyca-cryptography | [https://github.com/pyca/cryptography.git](https://github.com/pyca/cryptography.git) | `7e33b0e7739d633c77b8c478620167f693ed13f4` |
| libraries/gnutls/devel/openssl/python-ecdsa | [https://github.com/tlsfuzzer/python-ecdsa](https://github.com/tlsfuzzer/python-ecdsa) | `4de8d5bf89089d1140eb99aa5d7eb2dc8e6337b6` |
| libraries/gnutls/devel/openssl/tlsfuzzer | [https://github.com/tlsfuzzer/tlsfuzzer](https://github.com/tlsfuzzer/tlsfuzzer) | `dbd56c149072e656ca8d6a43a59588f3e7513da2` |
| libraries/gnutls/devel/openssl/tlslite-ng | [https://github.com/tlsfuzzer/tlslite-ng](https://github.com/tlsfuzzer/tlslite-ng) | `771e9f59d639dbb0e2fa8e646c8e588405d3903e` |
| libraries/gnutls/devel/openssl/wycheproof | [https://github.com/google/wycheproof](https://github.com/google/wycheproof) | `2196000605e45d91097147c9c71f26b72af58003` |
| libraries/gnutls/gnulib | [https://gitlab.com/libidn/gnulib-mirror.git](https://gitlab.com/libidn/gnulib-mirror.git) | `05c63bc908a67a316fea29ddf4c702d89cf5bdec` |
| libraries/gnutls/tests/suite/tls-fuzzer/python-ecdsa | [https://github.com/warner/python-ecdsa](https://github.com/warner/python-ecdsa) | `c8802e5c4f20557b674ef3d724985d40b5ff0537` |
| libraries/gnutls/tests/suite/tls-fuzzer/tlsfuzzer | [https://github.com/tomato42/tlsfuzzer.git](https://github.com/tomato42/tlsfuzzer.git) | `4216d2ca4b017a893cc7681c2baa1635dbdf3f0f` |
| libraries/gnutls/tests/suite/tls-fuzzer/tlslite-ng | [https://github.com/tomato42/tlslite-ng.git](https://github.com/tomato42/tlslite-ng.git) | `b6dd1c2bd3b3dc05bf1d794344ad4c2e4a0e20d9` |
| libraries/gnutls/tests/suite/tls-interoperability | [https://gitlab.com/redhat-crypto/tests/interop.git](https://gitlab.com/redhat-crypto/tests/interop.git) | `20233dc815b05a10f34e5f67850d4d83f8409cab` |
| libraries/harfbuzz | [https://github.com/harfbuzz/harfbuzz](https://github.com/harfbuzz/harfbuzz) | `1d665c2b521512cdd56964138fc601debd1f1177` |
| libraries/lcms2 | [https://github.com/mm2/Little-CMS](https://github.com/mm2/Little-CMS) | `5176347635785e53ee5cee92328f76fda766ecc6` |
| libraries/libass | [https://github.com/libass/libass](https://github.com/libass/libass) | `bbb3c7f1570a4a021e52683f3fbdf74fe492ae84` |
| libraries/libbluray | [https://code.videolan.org/videolan/libbluray.git](https://code.videolan.org/videolan/libbluray.git) | `9f07fbb2077be7a40b062bcf2463a9941c2a3b13` |
| libraries/libplacebo | [https://github.com/haasn/libplacebo](https://github.com/haasn/libplacebo) | `cee9b076f2c63104ccfd497fa79c39a867293ec4` |
| libraries/libplacebo/3rdparty/Vulkan-Headers | [https://github.com/KhronosGroup/Vulkan-Headers](https://github.com/KhronosGroup/Vulkan-Headers) | `450bd2232225d6c7728a4108055ac2e37cef6475` |
| libraries/libplacebo/3rdparty/fast_float | [https://github.com/fastfloat/fast_float.git](https://github.com/fastfloat/fast_float.git) | `97b54ca9e75f5303507699d27c6b4f4efe4641a1` |
| libraries/libplacebo/3rdparty/glad | [https://github.com/Dav1dde/glad](https://github.com/Dav1dde/glad) | `73db193f853e2ee079bf3ca8a64aa2eaf6459043` |
| libraries/libplacebo/3rdparty/jinja | [https://github.com/pallets/jinja](https://github.com/pallets/jinja) | `15206881c006c79667fe5154fe80c01c65410679` |
| libraries/libplacebo/3rdparty/markupsafe | [https://github.com/pallets/markupsafe](https://github.com/pallets/markupsafe) | `297fc8e356e6836a62087949245d09a28e9f1b13` |
| libraries/libplacebo/demos/3rdparty/nuklear | [https://github.com/Immediate-Mode-UI/Nuklear.git](https://github.com/Immediate-Mode-UI/Nuklear.git) | `242f35efa067a46c595645eeda7b1771ea1f83b1` |
| libraries/libunibreak | [https://github.com/adah1972/libunibreak](https://github.com/adah1972/libunibreak) | `304585d8e2d63187507368d612c3d5fff1486368` |
| libraries/mpv | [https://github.com/mpv-player/mpv](https://github.com/mpv-player/mpv) | `41f6a645068483470267271e1d09966ca3b9f413` |
| libraries/nettle | [https://git.lysator.liu.se/nettle/nettle](https://git.lysator.liu.se/nettle/nettle) | `b8c841dc3278dec0812365f02370b41ea9d4ddee` |
| libraries/openssl | [https://github.com/openssl/openssl](https://github.com/openssl/openssl) | `f10934c46fef092d04788f01fd0a4eafe3ef715f` |
| libraries/readline | [https://git.savannah.gnu.org/git/readline.git](https://git.savannah.gnu.org/git/readline.git) | `447b8290b3e2e2d117dc8e9cdb83b0dc6448a638` |
| libraries/samba | [https://github.com/samba-team/samba](https://github.com/samba-team/samba) | `861b4f9fde0128609abcb4eafce6192fbf0a959a` |
| libraries/shaderc | [https://github.com/google/shaderc](https://github.com/google/shaderc) | `c4b0af6c3664cd8b33ffddf452514e02a173b4d6` |
| libraries/shaderc/third_party/abseil_cpp | [https://github.com/abseil/abseil-cpp.git](https://github.com/abseil/abseil-cpp.git) | `1315c900e1ddbb08a23e06eeb9a06450052ccb5e` |
| libraries/shaderc/third_party/effcee | [https://github.com/google/effcee.git](https://github.com/google/effcee.git) | `08da24ec245a274fea3a128ba50068f163390565` |
| libraries/shaderc/third_party/glslang | [https://github.com/KhronosGroup/glslang.git](https://github.com/KhronosGroup/glslang.git) | `7a47e2531cb334982b2a2dd8513dca0a3de4373d` |
| libraries/shaderc/third_party/googletest | [https://github.com/google/googletest.git](https://github.com/google/googletest.git) | `1d17ea141d2c11b8917d2c7d029f1c4e2b9769b2` |
| libraries/shaderc/third_party/re2 | [https://github.com/google/re2.git](https://github.com/google/re2.git) | `4a8cee3dd3c3d81b6fe8b867811e193d5819df07` |
| libraries/shaderc/third_party/spirv-headers | [https://github.com/KhronosGroup/SPIRV-Headers.git](https://github.com/KhronosGroup/SPIRV-Headers.git) | `b824a462d4256d720bebb40e78b9eb8f78bbb305` |
| libraries/shaderc/third_party/spirv-tools | [https://github.com/KhronosGroup/SPIRV-Tools.git](https://github.com/KhronosGroup/SPIRV-Tools.git) | `262bdab48146c937467f826699a40da0fdfc0f1a` |
| libraries/uavs3d | [https://github.com/uavs3/uavs3d](https://github.com/uavs3/uavs3d) | `0e20d2c291853f196c68922a264bcd8471d75b68` |
| libraries/uchardet | [https://gitlab.freedesktop.org/uchardet/uchardet](https://gitlab.freedesktop.org/uchardet/uchardet) | `ae6302a016088ad07177f86d417b20010053632b` |
| recipes/BuildShared | [https://github.com/mpvkit/BuildShared](https://github.com/mpvkit/BuildShared) | `7650d0ed10152776e3c79c778e2ee4f6c03afb26` |
| recipes/MPVKit | [https://github.com/streamyfin/MPVKit](https://github.com/streamyfin/MPVKit) | `09331943dddcd51f75f70cdca535a7bc29be4fcf` |
| recipes/gnutls-build | [https://github.com/mpvkit/gnutls-build](https://github.com/mpvkit/gnutls-build) | `e766d4e9a38b8360fc8bb61a523e7ab71b1c2303` |
| recipes/lcms2-build | [https://github.com/mpvkit/lcms2-build](https://github.com/mpvkit/lcms2-build) | `9ffcc2ea5588d9f9bc32ed9350d2a6f7394a19c8` |
| recipes/libass-build | [https://github.com/mpvkit/libass-build](https://github.com/mpvkit/libass-build) | `392f59146f1e043401126abb385678180f6ae8ef` |
| recipes/libbluray-build | [https://github.com/mpvkit/libbluray-build](https://github.com/mpvkit/libbluray-build) | `a25a5f013ac647a168716e26b0d4e03dae35b070` |
| recipes/libdav1d-build | [https://github.com/mpvkit/libdav1d-build](https://github.com/mpvkit/libdav1d-build) | `d88140f9660e56d07bd3c2aa89e0e0dea7af0a95` |
| recipes/libdovi-build | [https://github.com/mpvkit/libdovi-build](https://github.com/mpvkit/libdovi-build) | `c08af75cb3e8e8fe93f123c5dd81085fbc7ddb9e` |
| recipes/libluajit-build | [https://github.com/mpvkit/libluajit-build](https://github.com/mpvkit/libluajit-build) | `a88556210c1720317aab7f5f016801d153b6fd15` |
| recipes/libplacebo-build | [https://github.com/mpvkit/libplacebo-build](https://github.com/mpvkit/libplacebo-build) | `2e695206593508ce3429ab0807d1962d39a6fc9b` |
| recipes/libshaderc-build | [https://github.com/mpvkit/libshaderc-build](https://github.com/mpvkit/libshaderc-build) | `ed375d782f39ea47d218bbf6bd4ef8ab9081a9d8` |
| recipes/libsmbclient-build | [https://github.com/mpvkit/libsmbclient-build](https://github.com/mpvkit/libsmbclient-build) | `0ede154198cae8f16a2a9f390608fac52e075bac` |
| recipes/libuavs3d-build | [https://github.com/mpvkit/libuavs3d-build](https://github.com/mpvkit/libuavs3d-build) | `49c90b98698277373a144087dd0876474347de9e` |
| recipes/libuchardet-build | [https://github.com/mpvkit/libuchardet-build](https://github.com/mpvkit/libuchardet-build) | `153d8f6a9fbca73d1f6b61dbae89141e536e5680` |
| recipes/moltenvk-build | [https://github.com/mpvkit/moltenvk-build](https://github.com/mpvkit/moltenvk-build) | `c8bdb96a7bb436e1b42a149d5c8588d99483ff17` |
| recipes/openssl-build | [https://github.com/mpvkit/openssl-build](https://github.com/mpvkit/openssl-build) | `5634c15217b3a457f55923e5aa62c8c0f891c8d8` |
| recipes/readline-build | [https://github.com/mpvkit/readline-build](https://github.com/mpvkit/readline-build) | `b59f7d52ee860a867245e705329f118026083ca1` |

## Dépendances Rust de libdovi / dovi_tool

Sources des Cargo.lock amont (dovi_tool, dolby_vision et runtime Rust), y compris les dépendances des outils et tests ; archive source du runtime officiel daté.

| Archive source | SHA-256 |
| --- | --- |
| [ab_glyph-0.2.29.crate](https://static.crates.io/crates/ab_glyph/ab_glyph-0.2.29.crate) | `ec3672c180e71eeaaac3a541fbbc5f5ad4def8b747c595ad30d674e43049f7b0` |
| [ab_glyph_rasterizer-0.1.8.crate](https://static.crates.io/crates/ab_glyph_rasterizer/ab_glyph_rasterizer-0.1.8.crate) | `c71b1793ee61086797f5c80b6efa2b8ffa6d5dd703f118545808a7f2e27f7046` |
| [adler2-2.0.0.crate](https://static.crates.io/crates/adler2/adler2-2.0.0.crate) | `512761e0bb2578dd7380c6baaa0f4ce03e84f95e960231d1dec8bf4d7d6e2627` |
| [aho-corasick-1.1.3.crate](https://static.crates.io/crates/aho-corasick/aho-corasick-1.1.3.crate) | `8e60d3430d3a69478ad0993f19238d2df97c507009a52b3c10addcd7f6bcb916` |
| [anstream-0.6.18.crate](https://static.crates.io/crates/anstream/anstream-0.6.18.crate) | `8acc5369981196006228e28809f761875c0327210a891e941f4c683b3a99529b` |
| [anstyle-1.0.10.crate](https://static.crates.io/crates/anstyle/anstyle-1.0.10.crate) | `55cc3b69f167a1ef2e161439aa98aed94e6028e5f9a59be9a6ffb47aef1651f9` |
| [anstyle-parse-0.2.6.crate](https://static.crates.io/crates/anstyle-parse/anstyle-parse-0.2.6.crate) | `3b2d16507662817a6a20a9ea92df6652ee4f94f914589377d69f3b21bc5798a9` |
| [anstyle-query-1.1.2.crate](https://static.crates.io/crates/anstyle-query/anstyle-query-1.1.2.crate) | `79947af37f4177cfead1110013d678905c37501914fba0efea834c3fe9a8d60c` |
| [anstyle-wincon-3.0.8.crate](https://static.crates.io/crates/anstyle-wincon/anstyle-wincon-3.0.8.crate) | `6680de5231bd6ee4c6191b8a1325daa282b415391ec9d3a37bd34f2060dc73fa` |
| [anyhow-1.0.98.crate](https://static.crates.io/crates/anyhow/anyhow-1.0.98.crate) | `e16d2d3311acee920a9eb8d33b8cbc1787ce4a264e85f964c2404b969bdcd487` |
| [assert_cmd-2.0.17.crate](https://static.crates.io/crates/assert_cmd/assert_cmd-2.0.17.crate) | `2bd389a4b2970a01282ee455294913c0a43724daedcd1a24c3eb0ec1c1320b66` |
| [assert_fs-1.1.3.crate](https://static.crates.io/crates/assert_fs/assert_fs-1.1.3.crate) | `a652f6cb1f516886fcfee5e7a5c078b9ade62cfcb889524efe5a64d682dd27a9` |
| [autocfg-1.4.0.crate](https://static.crates.io/crates/autocfg/autocfg-1.4.0.crate) | `ace50bade8e6234aa140d9a2f552bbee1db4d353f69b8217bc503490fc1a9f26` |
| [bitflags-1.3.2.crate](https://static.crates.io/crates/bitflags/bitflags-1.3.2.crate) | `bef38d45163c2f1dde094a7dfd33ccf595c92905c8f8f4fdc18d06fb1037718a` |
| [bitflags-2.9.1.crate](https://static.crates.io/crates/bitflags/bitflags-2.9.1.crate) | `1b8e56985ec62d17e9c1001dc89c88ecd7dc08e47eba5ec7c29c7b5eeecde967` |
| [bitstream-io-2.6.0.crate](https://static.crates.io/crates/bitstream-io/bitstream-io-2.6.0.crate) | `6099cdc01846bc367c4e7dd630dc5966dccf36b652fae7a74e17b640411a91b2` |
| [bitvec-1.0.1.crate](https://static.crates.io/crates/bitvec/bitvec-1.0.1.crate) | `1bc2832c24239b0141d5674bb9174f9d68a8b5b3f2753311927c172ca46f7e9c` |
| [bitvec_helpers-3.1.6.crate](https://static.crates.io/crates/bitvec_helpers/bitvec_helpers-3.1.6.crate) | `d9a6aff977a34114f146bd3379c9d170a8eafcffcdeecbb7cc3bd2470a39709a` |
| [bstr-1.12.0.crate](https://static.crates.io/crates/bstr/bstr-1.12.0.crate) | `234113d19d0d7d613b40e86fb654acf958910802bcceab913a4f9e7cda03b1a4` |
| [bumpalo-3.17.0.crate](https://static.crates.io/crates/bumpalo/bumpalo-3.17.0.crate) | `1628fb46dfa0b37568d12e5edd512553eccf6a22a78e8bde00bb4aed84d5bdbf` |
| [bytemuck-1.23.0.crate](https://static.crates.io/crates/bytemuck/bytemuck-1.23.0.crate) | `9134a6ef01ce4b366b50689c94f82c14bc72bc5d0386829828a2e2752ef7958c` |
| [byteorder-1.5.0.crate](https://static.crates.io/crates/byteorder/byteorder-1.5.0.crate) | `1fd0f2584146f6f2ef48085050886acf353beff7305ebd1ae69500e27c67f64b` |
| [cc-1.2.25.crate](https://static.crates.io/crates/cc/cc-1.2.25.crate) | `d0fc897dc1e865cc67c0e05a836d9d3f1df3cbe442aa4a9473b18e12624a4951` |
| [cfg-if-1.0.0.crate](https://static.crates.io/crates/cfg-if/cfg-if-1.0.0.crate) | `baf1de4339761588bc0619e3cbc0120ee582ebb74b53b4efbf79117bd2da40fd` |
| [clap-4.5.39.crate](https://static.crates.io/crates/clap/clap-4.5.39.crate) | `fd60e63e9be68e5fb56422e397cf9baddded06dae1d2e523401542383bc72a9f` |
| [clap_builder-4.5.39.crate](https://static.crates.io/crates/clap_builder/clap_builder-4.5.39.crate) | `89cc6392a1f72bbeb820d71f32108f61fdaf18bc526e1d23954168a67759ef51` |
| [clap_derive-4.5.32.crate](https://static.crates.io/crates/clap_derive/clap_derive-4.5.32.crate) | `09176aae279615badda0765c0c0b3f6ed53f4709118af73cf4655d85d1530cd7` |
| [clap_lex-0.7.4.crate](https://static.crates.io/crates/clap_lex/clap_lex-0.7.4.crate) | `f46ad14479a25103f283c0f10005961cf086d8dc42205bb44c46ac563475dca6` |
| [color_quant-1.1.0.crate](https://static.crates.io/crates/color_quant/color_quant-1.1.0.crate) | `3d7b894f5411737b7867f4827955924d7c254fc9f4d91a6aad6b097804b1018b` |
| [colorchoice-1.0.3.crate](https://static.crates.io/crates/colorchoice/colorchoice-1.0.3.crate) | `5b63caa9aa9397e2d9480a9b13673856c78d8ac123288526c37d7839f2a86990` |
| [console-0.15.11.crate](https://static.crates.io/crates/console/console-0.15.11.crate) | `054ccb5b10f9f2cbf51eb355ca1d05c2d279ce1804688d0db74b4733a5aeafd8` |
| [core-foundation-0.9.4.crate](https://static.crates.io/crates/core-foundation/core-foundation-0.9.4.crate) | `91e195e091a93c46f7102ec7818a2aa394e1e1771c3ab4825963fa03e45afb8f` |
| [core-foundation-sys-0.8.7.crate](https://static.crates.io/crates/core-foundation-sys/core-foundation-sys-0.8.7.crate) | `773648b94d0e5d620f64f280777445740e61fe701025087ec8b57f45c791888b` |
| [core-graphics-0.23.2.crate](https://static.crates.io/crates/core-graphics/core-graphics-0.23.2.crate) | `c07782be35f9e1140080c6b96f0d44b739e2278479f64e02fdab4e32dfd8b081` |
| [core-graphics-types-0.1.3.crate](https://static.crates.io/crates/core-graphics-types/core-graphics-types-0.1.3.crate) | `45390e6114f68f718cc7a830514a96f903cccd70d02a8f6d9f643ac4ba45afaf` |
| [core-text-20.1.0.crate](https://static.crates.io/crates/core-text/core-text-20.1.0.crate) | `c9d2790b5c08465d49f8dc05c8bcae9fea467855947db39b0f8145c091aaced5` |
| [crc-3.3.0.crate](https://static.crates.io/crates/crc/crc-3.3.0.crate) | `9710d3b3739c2e349eb44fe848ad0b7c8cb1e42bd87ee49371df2f7acaf3e675` |
| [crc-catalog-2.4.0.crate](https://static.crates.io/crates/crc-catalog/crc-catalog-2.4.0.crate) | `19d374276b40fb8bbdee95aef7c7fa6b5316ec764510eb64b8dd0e2ed0d7e7f5` |
| [crc32fast-1.4.2.crate](https://static.crates.io/crates/crc32fast/crc32fast-1.4.2.crate) | `a97769d94ddab943e4510d138150169a2758b5ef3eb191a9ee688de3e23ef7b3` |
| [crossbeam-deque-0.8.6.crate](https://static.crates.io/crates/crossbeam-deque/crossbeam-deque-0.8.6.crate) | `9dd111b7b7f7d55b72c0a6ae361660ee5853c9af73f70c3c2ef6858b950e2e51` |
| [crossbeam-epoch-0.9.18.crate](https://static.crates.io/crates/crossbeam-epoch/crossbeam-epoch-0.9.18.crate) | `5b82ac4a3c2ca9c3460964f020e1402edd5753411d7737aa39c3714ad1b5420e` |
| [crossbeam-utils-0.8.21.crate](https://static.crates.io/crates/crossbeam-utils/crossbeam-utils-0.8.21.crate) | `d0a5c400df2834b80a4c3327b3aad3a4c4cd4de0629063962b03235697506a28` |
| [darling-0.20.11.crate](https://static.crates.io/crates/darling/darling-0.20.11.crate) | `fc7f46116c46ff9ab3eb1597a45688b6715c6e628b5c133e288e709a29bcb4ee` |
| [darling_core-0.20.11.crate](https://static.crates.io/crates/darling_core/darling_core-0.20.11.crate) | `0d00b9596d185e565c2207a0b01f8bd1a135483d02d9b7b0a54b11da8d53412e` |
| [darling_macro-0.20.11.crate](https://static.crates.io/crates/darling_macro/darling_macro-0.20.11.crate) | `fc34b93ccb385b40dc71c6fceac4b2ad23662c7eeb248cf10d529b7e055b6ead` |
| [deranged-0.4.0.crate](https://static.crates.io/crates/deranged/deranged-0.4.0.crate) | `9c9e6a11ca8224451684bc0d7d5a7adbf8f2fd6887261a1cfc3c0432f9d4068e` |
| [derive_builder-0.20.2.crate](https://static.crates.io/crates/derive_builder/derive_builder-0.20.2.crate) | `507dfb09ea8b7fa618fcf76e953f4f5e192547945816d5358edffe39f6f94947` |
| [derive_builder_core-0.20.2.crate](https://static.crates.io/crates/derive_builder_core/derive_builder_core-0.20.2.crate) | `2d5bcf7b024d6835cfb3d473887cd966994907effbe9227e8c8219824d06c4e8` |
| [derive_builder_macro-0.20.2.crate](https://static.crates.io/crates/derive_builder_macro/derive_builder_macro-0.20.2.crate) | `ab63b0e2bf4d5928aff72e83a7dace85d7bba5fe12dcc3c5a572d78caffd3f3c` |
| [difflib-0.4.0.crate](https://static.crates.io/crates/difflib/difflib-0.4.0.crate) | `6184e33543162437515c2e2b48714794e37845ec9851711914eec9d308f6ebe8` |
| [dirs-6.0.0.crate](https://static.crates.io/crates/dirs/dirs-6.0.0.crate) | `c3e8aa94d75141228480295a7d0e7feb620b1a5ad9f12bc40be62411e38cce4e` |
| [dirs-sys-0.5.0.crate](https://static.crates.io/crates/dirs-sys/dirs-sys-0.5.0.crate) | `e01a3366d27ee9890022452ee61b2b63a67e6f13f58900b651ff5665f0bb1fab` |
| [dlib-0.5.2.crate](https://static.crates.io/crates/dlib/dlib-0.5.2.crate) | `330c60081dcc4c72131f8eb70510f1ac07223e5d4163db481a04a0befcffa412` |
| [doc-comment-0.3.3.crate](https://static.crates.io/crates/doc-comment/doc-comment-0.3.3.crate) | `fea41bba32d969b513997752735605054bc0dfa92b4c56bf1189f2e174be7a10` |
| [dwrote-0.11.3.crate](https://static.crates.io/crates/dwrote/dwrote-0.11.3.crate) | `bfe1f192fcce01590bd8d839aca53ce0d11d803bf291b2a6c4ad925a8f0024be` |
| [either-1.15.0.crate](https://static.crates.io/crates/either/either-1.15.0.crate) | `48c757948c5ede0e46177b7add2e67155f70e33c07fea8284df6576da70b3719` |
| [encode_unicode-1.0.0.crate](https://static.crates.io/crates/encode_unicode/encode_unicode-1.0.0.crate) | `34aa73646ffb006b8f5147f3dc182bd4bcb190227ce861fc4a4844bf8e3cb2c0` |
| [equivalent-1.0.2.crate](https://static.crates.io/crates/equivalent/equivalent-1.0.2.crate) | `877a4ace8713b0bcf2a4e7eec82529c029f1d0619886d18145fea96c3ffe5c0f` |
| [errno-0.3.12.crate](https://static.crates.io/crates/errno/errno-0.3.12.crate) | `cea14ef9355e3beab063703aa9dab15afd25f0667c341310c1e5274bb1d0da18` |
| [fastrand-2.3.0.crate](https://static.crates.io/crates/fastrand/fastrand-2.3.0.crate) | `37909eebbb50d72f9059c3b6d82c0463f2ff062c9e95845c43a6c9c0355411be` |
| [fdeflate-0.3.7.crate](https://static.crates.io/crates/fdeflate/fdeflate-0.3.7.crate) | `1e6853b52649d4ac5c0bd02320cddc5ba956bdb407c4b75a2c6b75bf51500f8c` |
| [flate2-1.1.1.crate](https://static.crates.io/crates/flate2/flate2-1.1.1.crate) | `7ced92e76e966ca2fd84c8f7aa01a4aea65b0eb6648d72f7c8f3e2764a67fece` |
| [float-cmp-0.10.0.crate](https://static.crates.io/crates/float-cmp/float-cmp-0.10.0.crate) | `b09cf3155332e944990140d967ff5eceb70df778b34f77d8075db46e4704e6d8` |
| [float-ord-0.3.2.crate](https://static.crates.io/crates/float-ord/float-ord-0.3.2.crate) | `8ce81f49ae8a0482e4c55ea62ebbd7e5a686af544c00b9d090bba3ff9be97b3d` |
| [fnv-1.0.7.crate](https://static.crates.io/crates/fnv/fnv-1.0.7.crate) | `3f9eec918d3f24069decb9af1554cad7c880e2da24a9afd88aca000531ab82c1` |
| [font-kit-0.14.3.crate](https://static.crates.io/crates/font-kit/font-kit-0.14.3.crate) | `2c7e611d49285d4c4b2e1727b72cf05353558885cc5252f93707b845dfcaf3d3` |
| [foreign-types-0.5.0.crate](https://static.crates.io/crates/foreign-types/foreign-types-0.5.0.crate) | `d737d9aa519fb7b749cbc3b962edcf310a8dd1f4b67c91c4f83975dbdd17d965` |
| [foreign-types-macros-0.2.3.crate](https://static.crates.io/crates/foreign-types-macros/foreign-types-macros-0.2.3.crate) | `1a5c6c585bc94aaf2c7b51dd4c2ba22680844aba4c687be581871a6f518c5742` |
| [foreign-types-shared-0.3.1.crate](https://static.crates.io/crates/foreign-types-shared/foreign-types-shared-0.3.1.crate) | `aa9a19cbb55df58761df49b23516a86d432839add4af60fc256da840f66ed35b` |
| [freetype-sys-0.20.1.crate](https://static.crates.io/crates/freetype-sys/freetype-sys-0.20.1.crate) | `0e7edc5b9669349acfda99533e9e0bcf26a51862ab43b08ee7745c55d28eb134` |
| [funty-2.0.0.crate](https://static.crates.io/crates/funty/funty-2.0.0.crate) | `e6d5a32815ae3f33302d95fdcb2ce17862f8c65363dcfd29360480ba1001fc9c` |
| [getrandom-0.2.16.crate](https://static.crates.io/crates/getrandom/getrandom-0.2.16.crate) | `335ff9f135e4384c8150d6f27c6daed433577f86b4750418338c01a1a2528592` |
| [getrandom-0.3.3.crate](https://static.crates.io/crates/getrandom/getrandom-0.3.3.crate) | `26145e563e54f2cadc477553f1ec5ee650b00862f0a58bcd12cbdc5f0ea2d2f4` |
| [globset-0.4.16.crate](https://static.crates.io/crates/globset/globset-0.4.16.crate) | `54a1028dfc5f5df5da8a56a73e6c153c9a9708ec57232470703592a3f18e49f5` |
| [globwalk-0.9.1.crate](https://static.crates.io/crates/globwalk/globwalk-0.9.1.crate) | `0bf760ebf69878d9fd8f110c89703d90ce35095324d1f1edcb595c63945ee757` |
| [hashbrown-0.15.3.crate](https://static.crates.io/crates/hashbrown/hashbrown-0.15.3.crate) | `84b26c544d002229e640969970a2e74021aadf6e2f96372b9c58eff97de08eb3` |
| [hdr10plus-2.1.3.crate](https://static.crates.io/crates/hdr10plus/hdr10plus-2.1.3.crate) | `309e1e59f7c103e4fcae85bf15ebc59923d4a4f1a2e68ebee525e44c9ff4f4e4` |
| [heck-0.5.0.crate](https://static.crates.io/crates/heck/heck-0.5.0.crate) | `2304e00983f87ffb38b55b444b5e3b60a884b5d30c0fca7d82fe33449bbe55ea` |
| [hevc_parser-0.6.8.crate](https://static.crates.io/crates/hevc_parser/hevc_parser-0.6.8.crate) | `1e98d088d307c457bf32a9f47495217701144269230f677797585208ff8a7828` |
| [ident_case-1.0.1.crate](https://static.crates.io/crates/ident_case/ident_case-1.0.1.crate) | `b9e0384b61958566e926dc50660321d12159025e767c18e043daf26b70104c39` |
| [ignore-0.4.23.crate](https://static.crates.io/crates/ignore/ignore-0.4.23.crate) | `6d89fd380afde86567dfba715db065673989d6253f42b88179abd3eae47bda4b` |
| [image-0.24.9.crate](https://static.crates.io/crates/image/image-0.24.9.crate) | `5690139d2f55868e080017335e4b94cb7414274c74f1669c84fb5feba2c9f69d` |
| [indexmap-2.9.0.crate](https://static.crates.io/crates/indexmap/indexmap-2.9.0.crate) | `cea70ddb795996207ad57735b50c5982d8844f38ba9ee5f1aedcfb708a2aa11e` |
| [indicatif-0.17.11.crate](https://static.crates.io/crates/indicatif/indicatif-0.17.11.crate) | `183b3088984b400f4cfac3620d5e076c84da5364016b4f49473de574b2586235` |
| [is_terminal_polyfill-1.70.1.crate](https://static.crates.io/crates/is_terminal_polyfill/is_terminal_polyfill-1.70.1.crate) | `7943c866cc5cd64cbc25b2e01621d07fa8eb2a1a23160ee81ce38704e97b8ecf` |
| [itertools-0.14.0.crate](https://static.crates.io/crates/itertools/itertools-0.14.0.crate) | `2b192c782037fadd9cfa75548310488aabdbf3d2da73885b31bd0abd03351285` |
| [itoa-1.0.15.crate](https://static.crates.io/crates/itoa/itoa-1.0.15.crate) | `4a5f13b858c8d314ee3e8f639011f7ccefe71f97f96e50151fb991f267928e2c` |
| [jpeg-decoder-0.3.1.crate](https://static.crates.io/crates/jpeg-decoder/jpeg-decoder-0.3.1.crate) | `f5d4a7da358eff58addd2877a45865158f0d78c911d43a5784ceb7bbf52833b0` |
| [js-sys-0.3.77.crate](https://static.crates.io/crates/js-sys/js-sys-0.3.77.crate) | `1cfaf33c695fc6e08064efbc1f72ec937429614f25eef83af942d0e227c3a28f` |
| [lazy_static-1.5.0.crate](https://static.crates.io/crates/lazy_static/lazy_static-1.5.0.crate) | `bbd2bcb4c963f2ddae06a2efc7e9f3591312473c50c6685e1f298068316e66fe` |
| [libc-0.2.172.crate](https://static.crates.io/crates/libc/libc-0.2.172.crate) | `d750af042f7ef4f724306de029d18836c26c1765a54a6a3f094cbd23a7267ffa` |
| [libloading-0.8.8.crate](https://static.crates.io/crates/libloading/libloading-0.8.8.crate) | `07033963ba89ebaf1584d767badaa2e8fcec21aedea6b8c0346d487d49c28667` |
| [libredox-0.1.3.crate](https://static.crates.io/crates/libredox/libredox-0.1.3.crate) | `c0ff37bd590ca25063e35af745c343cb7a0271906fb7b37e4813e8f79f00268d` |
| [linux-raw-sys-0.9.4.crate](https://static.crates.io/crates/linux-raw-sys/linux-raw-sys-0.9.4.crate) | `cd945864f07fe9f5371a27ad7b52a172b4b499999f1d97574c9fa68373937e12` |
| [log-0.4.27.crate](https://static.crates.io/crates/log/log-0.4.27.crate) | `13dc2df351e3202783a1fe0d44375f7295ffb4049267b0f3018346dc122a1d94` |
| [madvr_parse-1.0.2.crate](https://static.crates.io/crates/madvr_parse/madvr_parse-1.0.2.crate) | `bfd617bf0a5c2748e2e3226c74601a1279a77ada3308cdd7ae26c955b7c42ee6` |
| [matroska-demuxer-0.6.1.crate](https://static.crates.io/crates/matroska-demuxer/matroska-demuxer-0.6.1.crate) | `dd68bc2fedd44f3d60d15fdbabe62ac7c33d4073d8db7c365fba9d72cfe6e5f6` |
| [memchr-2.7.4.crate](https://static.crates.io/crates/memchr/memchr-2.7.4.crate) | `78ca9ab1a0babb1e7d5695e3530886289c18cf2f87ec19a575a0abdce112e3a3` |
| [miniz_oxide-0.8.8.crate](https://static.crates.io/crates/miniz_oxide/miniz_oxide-0.8.8.crate) | `3be647b768db090acb35d5ec5db2b0e1f1de11133ca123b9eacf5137868f892a` |
| [nom-8.0.0.crate](https://static.crates.io/crates/nom/nom-8.0.0.crate) | `df9761775871bdef83bee530e60050f7e54b1105350d6884eb0fb4f46c2f9405` |
| [normalize-line-endings-0.3.0.crate](https://static.crates.io/crates/normalize-line-endings/normalize-line-endings-0.3.0.crate) | `61807f77802ff30975e01f4f071c8ba10c022052f98b3294119f3e615d13e5be` |
| [num-conv-0.1.0.crate](https://static.crates.io/crates/num-conv/num-conv-0.1.0.crate) | `51d515d32fb182ee37cda2ccdcb92950d6a3c2893aa280e540671c2cd0f3b1d9` |
| [num-traits-0.2.19.crate](https://static.crates.io/crates/num-traits/num-traits-0.2.19.crate) | `071dfc062690e90b734c0b2273ce72ad0ffa95f0c74596bc250dcfd960262841` |
| [num_threads-0.1.7.crate](https://static.crates.io/crates/num_threads/num_threads-0.1.7.crate) | `5c7398b9c8b70908f6371f47ed36737907c87c52af34c268fed0bf0ceb92ead9` |
| [number_prefix-0.4.0.crate](https://static.crates.io/crates/number_prefix/number_prefix-0.4.0.crate) | `830b246a0e5f20af87141b25c173cd1b609bd7779a4617d6ec582abaf90870f3` |
| [once_cell-1.21.3.crate](https://static.crates.io/crates/once_cell/once_cell-1.21.3.crate) | `42f5e15c9953c5e4ccceeb2e7382a716482c34515315f7b03532b8b4e8393d2d` |
| [once_cell_polyfill-1.70.1.crate](https://static.crates.io/crates/once_cell_polyfill/once_cell_polyfill-1.70.1.crate) | `a4895175b425cb1f87721b59f0f286c2092bd4af812243672510e1ac53e2e0ad` |
| [option-ext-0.2.0.crate](https://static.crates.io/crates/option-ext/option-ext-0.2.0.crate) | `04744f49eae99ab78e0d5c0b603ab218f515ea8cfe5a456d7629ad883a3b6e7d` |
| [owned_ttf_parser-0.25.0.crate](https://static.crates.io/crates/owned_ttf_parser/owned_ttf_parser-0.25.0.crate) | `22ec719bbf3b2a81c109a4e20b1f129b5566b7dce654bc3872f6a05abf82b2c4` |
| [pathfinder_geometry-0.5.1.crate](https://static.crates.io/crates/pathfinder_geometry/pathfinder_geometry-0.5.1.crate) | `0b7b7e7b4ea703700ce73ebf128e1450eb69c3a8329199ffbfb9b2a0418e5ad3` |
| [pathfinder_simd-0.5.5.crate](https://static.crates.io/crates/pathfinder_simd/pathfinder_simd-0.5.5.crate) | `bf9027960355bf3afff9841918474a81a5f972ac6d226d518060bba758b5ad57` |
| [pkg-config-0.3.32.crate](https://static.crates.io/crates/pkg-config/pkg-config-0.3.32.crate) | `7edddbd0b52d732b21ad9a5fab5c704c14cd949e5e9a1ec5929a24fded1b904c` |
| [plotters-0.3.7.crate](https://static.crates.io/crates/plotters/plotters-0.3.7.crate) | `5aeb6f403d7a4911efb1e33402027fc44f29b5bf6def3effcc22d7bb75f2b747` |
| [plotters-backend-0.3.7.crate](https://static.crates.io/crates/plotters-backend/plotters-backend-0.3.7.crate) | `df42e13c12958a16b3f7f4386b9ab1f3e7933914ecea48da7139435263a4172a` |
| [plotters-bitmap-0.3.7.crate](https://static.crates.io/crates/plotters-bitmap/plotters-bitmap-0.3.7.crate) | `72ce181e3f6bf82d6c1dc569103ca7b1bd964c60ba03d7e6cdfbb3e3eb7f7405` |
| [png-0.17.16.crate](https://static.crates.io/crates/png/png-0.17.16.crate) | `82151a2fc869e011c153adc57cf2789ccb8d9906ce52c0b39a6b5697749d7526` |
| [portable-atomic-1.11.0.crate](https://static.crates.io/crates/portable-atomic/portable-atomic-1.11.0.crate) | `350e9b48cbc6b0e028b0473b114454c6316e57336ee184ceab6e53f72c178b3e` |
| [powerfmt-0.2.0.crate](https://static.crates.io/crates/powerfmt/powerfmt-0.2.0.crate) | `439ee305def115ba05938db6eb1644ff94165c5ab5e9420d1c1bcedbba909391` |
| [predicates-3.1.3.crate](https://static.crates.io/crates/predicates/predicates-3.1.3.crate) | `a5d19ee57562043d37e82899fade9a22ebab7be9cef5026b07fda9cdd4293573` |
| [predicates-core-1.0.9.crate](https://static.crates.io/crates/predicates-core/predicates-core-1.0.9.crate) | `727e462b119fe9c93fd0eb1429a5f7647394014cf3c04ab2c0350eeb09095ffa` |
| [predicates-tree-1.0.12.crate](https://static.crates.io/crates/predicates-tree/predicates-tree-1.0.12.crate) | `72dd2d6d381dfb73a193c7fca536518d7caee39fc8503f74e7dc0be0531b425c` |
| [proc-macro2-1.0.95.crate](https://static.crates.io/crates/proc-macro2/proc-macro2-1.0.95.crate) | `02b3e5e68a3a1a02aad3ec490a98007cbc13c37cbe84a3cd7b8e406d76e7f778` |
| [quote-1.0.40.crate](https://static.crates.io/crates/quote/quote-1.0.40.crate) | `1885c039570dc00dcb4ff087a89e185fd56bae234ddc7f056a945bf36467248d` |
| [r-efi-5.2.0.crate](https://static.crates.io/crates/r-efi/r-efi-5.2.0.crate) | `74765f6d916ee2faa39bc8e68e4f3ed8949b48cccdac59983d287a7cb71ce9c5` |
| [radium-0.7.0.crate](https://static.crates.io/crates/radium/radium-0.7.0.crate) | `dc33ff2d4973d518d823d61aa239014831e521c75da58e3df4840d3f47749d09` |
| [redox_users-0.5.0.crate](https://static.crates.io/crates/redox_users/redox_users-0.5.0.crate) | `dd6f9d3d47bdd2ad6945c5015a226ec6155d0bcdfd8f7cd29f86b71f8de99d2b` |
| [regex-1.11.1.crate](https://static.crates.io/crates/regex/regex-1.11.1.crate) | `b544ef1b4eac5dc2db33ea63606ae9ffcfac26c1416a2806ae0bf5f56b201191` |
| [regex-automata-0.4.9.crate](https://static.crates.io/crates/regex-automata/regex-automata-0.4.9.crate) | `809e8dc61f6de73b46c85f4c96486310fe304c434cfa43669d7b40f711150908` |
| [regex-syntax-0.8.5.crate](https://static.crates.io/crates/regex-syntax/regex-syntax-0.8.5.crate) | `2b15c43186be67a4fd63bee50d0303afffcef381492ebe2c5d87f324e1b8815c` |
| [roxmltree-0.20.0.crate](https://static.crates.io/crates/roxmltree/roxmltree-0.20.0.crate) | `6c20b6793b5c2fa6553b250154b78d6d0db37e72700ae35fad9387a46f487c97` |
| [rustc_version-0.4.1.crate](https://static.crates.io/crates/rustc_version/rustc_version-0.4.1.crate) | `cfcb3a22ef46e85b45de6ee7e79d063319ebb6594faafcf1c225ea92ab6e9b92` |
| [rustix-1.0.7.crate](https://static.crates.io/crates/rustix/rustix-1.0.7.crate) | `c71e83d6afe7ff64890ec6b71d6a69bb8a610ab78ce364b3352876bb4c801266` |
| [rustversion-1.0.21.crate](https://static.crates.io/crates/rustversion/rustversion-1.0.21.crate) | `8a0d197bd2c9dc6e53b84da9556a69ba4cdfab8619eb41a8bd1cc2027a0f6b1d` |
| [ryu-1.0.20.crate](https://static.crates.io/crates/ryu/ryu-1.0.20.crate) | `28d3b2b1366ec20994f1fd18c3c594f05c5dd4bc44d8bb0c1c632c8d6829481f` |
| [same-file-1.0.6.crate](https://static.crates.io/crates/same-file/same-file-1.0.6.crate) | `93fc1dc3aaa9bfed95e02e6eadabb4baf7e3078b0bd1b4d7b6b0b68378900502` |
| [semver-1.0.26.crate](https://static.crates.io/crates/semver/semver-1.0.26.crate) | `56e6fa9c48d24d85fb3de5ad847117517440f6beceb7798af16b4a87d616b8d0` |
| [serde-1.0.219.crate](https://static.crates.io/crates/serde/serde-1.0.219.crate) | `5f0e2c6ed6606019b4e29e69dbaba95b11854410e5347d525002456dbbb786b6` |
| [serde_derive-1.0.219.crate](https://static.crates.io/crates/serde_derive/serde_derive-1.0.219.crate) | `5b0276cf7f2c73365f7157c8123c21cd9a50fbbd844757af28ca1f5925fc2a00` |
| [serde_json-1.0.140.crate](https://static.crates.io/crates/serde_json/serde_json-1.0.140.crate) | `20068b6e96dc6c9bd23e01df8827e6c7e1f2fddd43c21810382803c136b99373` |
| [shlex-1.3.0.crate](https://static.crates.io/crates/shlex/shlex-1.3.0.crate) | `0fda2ff0d084019ba4d7c6f371c95d8fd75ce3524c3cb8fb653a3023f6323e64` |
| [simd-adler32-0.3.7.crate](https://static.crates.io/crates/simd-adler32/simd-adler32-0.3.7.crate) | `d66dc143e6b11c1eddc06d5c423cfc97062865baf299914ab64caa38182078fe` |
| [strsim-0.11.1.crate](https://static.crates.io/crates/strsim/strsim-0.11.1.crate) | `7da8b5736845d9f2fcb837ea5d9e2628564b3b043a70948a3f0b778838c5fb4f` |
| [syn-2.0.101.crate](https://static.crates.io/crates/syn/syn-2.0.101.crate) | `8ce2b7fc941b3a24138a0a7cf8e858bfc6a992e7978a068a5c760deb0ed43caf` |
| [tap-1.0.1.crate](https://static.crates.io/crates/tap/tap-1.0.1.crate) | `55937e1799185b12863d447f42597ed69d9928686b8d88a1df17376a097d8369` |
| [tempfile-3.20.0.crate](https://static.crates.io/crates/tempfile/tempfile-3.20.0.crate) | `e8a64e3985349f2441a1a9ef0b853f869006c3855f2cda6862a94d26ebb9d6a1` |
| [terminal_size-0.4.2.crate](https://static.crates.io/crates/terminal_size/terminal_size-0.4.2.crate) | `45c6481c4829e4cc63825e62c49186a34538b7b2750b73b266581ffb612fb5ed` |
| [termtree-0.5.1.crate](https://static.crates.io/crates/termtree/termtree-0.5.1.crate) | `8f50febec83f5ee1df3015341d8bd429f2d1cc62bcba7ea2076759d315084683` |
| [thiserror-2.0.12.crate](https://static.crates.io/crates/thiserror/thiserror-2.0.12.crate) | `567b8a2dae586314f7be2a752ec7474332959c6460e02bde30d702a66d488708` |
| [thiserror-impl-2.0.12.crate](https://static.crates.io/crates/thiserror-impl/thiserror-impl-2.0.12.crate) | `7f7cf42b4507d8ea322120659672cf1b9dbb93f8f2d4ecfd6e51350ff5b17a1d` |
| [time-0.3.41.crate](https://static.crates.io/crates/time/time-0.3.41.crate) | `8a7619e19bc266e0f9c5e6686659d394bc57973859340060a69221e57dbc0c40` |
| [time-core-0.1.4.crate](https://static.crates.io/crates/time-core/time-core-0.1.4.crate) | `c9e9a38711f559d9e3ce1cdb06dd7c5b8ea546bc90052da6d06bb76da74bb07c` |
| [time-macros-0.2.22.crate](https://static.crates.io/crates/time-macros/time-macros-0.2.22.crate) | `3526739392ec93fd8b359c8e98514cb3e8e021beb4e5f597b00a0221f8ed8a49` |
| [tinyvec-1.9.0.crate](https://static.crates.io/crates/tinyvec/tinyvec-1.9.0.crate) | `09b3661f17e86524eccd4371ab0429194e0d7c008abb45f7a7495b1719463c71` |
| [ttf-parser-0.20.0.crate](https://static.crates.io/crates/ttf-parser/ttf-parser-0.20.0.crate) | `17f77d76d837a7830fe1d4f12b7b4ba4192c1888001c7164257e4bc6d21d96b4` |
| [ttf-parser-0.25.1.crate](https://static.crates.io/crates/ttf-parser/ttf-parser-0.25.1.crate) | `d2df906b07856748fa3f6e0ad0cbaa047052d4a7dd609e231c4f72cee8c36f31` |
| [unicode-ident-1.0.18.crate](https://static.crates.io/crates/unicode-ident/unicode-ident-1.0.18.crate) | `5a5f39404a5da50712a4c1eecf25e90dd62b613502b7e925fd4e4d19b5c96512` |
| [unicode-width-0.2.0.crate](https://static.crates.io/crates/unicode-width/unicode-width-0.2.0.crate) | `1fc81956842c57dac11422a97c3b8195a1ff727f06e85c84ed2e8aa277c9a0fd` |
| [utf8parse-0.2.2.crate](https://static.crates.io/crates/utf8parse/utf8parse-0.2.2.crate) | `06abde3611657adf66d383f00b093d7faecc7fa57071cce2578660c9f1010821` |
| [vergen-9.0.6.crate](https://static.crates.io/crates/vergen/vergen-9.0.6.crate) | `6b2bf58be11fc9414104c6d3a2e464163db5ef74b12296bda593cac37b6e4777` |
| [vergen-gitcl-1.0.8.crate](https://static.crates.io/crates/vergen-gitcl/vergen-gitcl-1.0.8.crate) | `b9dfc1de6eb2e08a4ddf152f1b179529638bedc0ea95e6d667c014506377aefe` |
| [vergen-lib-0.1.6.crate](https://static.crates.io/crates/vergen-lib/vergen-lib-0.1.6.crate) | `9b07e6010c0f3e59fcb164e0163834597da68d1f864e2b8ca49f74de01e9c166` |
| [wait-timeout-0.2.1.crate](https://static.crates.io/crates/wait-timeout/wait-timeout-0.2.1.crate) | `09ac3b126d3914f9849036f826e054cbabdc8519970b8998ddaf3b5bd3c65f11` |
| [walkdir-2.5.0.crate](https://static.crates.io/crates/walkdir/walkdir-2.5.0.crate) | `29790946404f91d9c5d06f9874efddea1dc06c5efe94541a7d6863108e3a5e4b` |
| [wasi-0.11.0+wasi-snapshot-preview1.crate](https://static.crates.io/crates/wasi/wasi-0.11.0+wasi-snapshot-preview1.crate) | `9c8d87e72b64a3b4db28d11ce29237c246188f4f51057d65a7eab63b7987e423` |
| [wasi-0.14.2+wasi-0.2.4.crate](https://static.crates.io/crates/wasi/wasi-0.14.2+wasi-0.2.4.crate) | `9683f9a5a998d873c0d21fcbe3c083009670149a8fab228644b8bd36b2c48cb3` |
| [wasm-bindgen-0.2.100.crate](https://static.crates.io/crates/wasm-bindgen/wasm-bindgen-0.2.100.crate) | `1edc8929d7499fc4e8f0be2262a241556cfc54a0bea223790e71446f2aab1ef5` |
| [wasm-bindgen-backend-0.2.100.crate](https://static.crates.io/crates/wasm-bindgen-backend/wasm-bindgen-backend-0.2.100.crate) | `2f0a0651a5c2bc21487bde11ee802ccaf4c51935d0d3d42a6101f98161700bc6` |
| [wasm-bindgen-macro-0.2.100.crate](https://static.crates.io/crates/wasm-bindgen-macro/wasm-bindgen-macro-0.2.100.crate) | `7fe63fc6d09ed3792bd0897b314f53de8e16568c2b3f7982f468c0bf9bd0b407` |
| [wasm-bindgen-macro-support-0.2.100.crate](https://static.crates.io/crates/wasm-bindgen-macro-support/wasm-bindgen-macro-support-0.2.100.crate) | `8ae87ea40c9f689fc23f209965b6fb8a99ad69aeeb0231408be24920604395de` |
| [wasm-bindgen-shared-0.2.100.crate](https://static.crates.io/crates/wasm-bindgen-shared/wasm-bindgen-shared-0.2.100.crate) | `1a05d73b933a847d6cccdda8f838a22ff101ad9bf93e33684f39c1f5f0eece3d` |
| [web-sys-0.3.77.crate](https://static.crates.io/crates/web-sys/web-sys-0.3.77.crate) | `33b6dd2ef9186f1f2072e409e99cd22a975331a6b3591b12c764e0e55c60d5d2` |
| [web-time-1.1.0.crate](https://static.crates.io/crates/web-time/web-time-1.1.0.crate) | `5a6580f308b1fad9207618087a65c04e7a10bc77e02c8e84e9b00dd4b12fa0bb` |
| [winapi-0.3.9.crate](https://static.crates.io/crates/winapi/winapi-0.3.9.crate) | `5c839a674fcd7a98952e593242ea400abe93992746761e38641405d28b00f419` |
| [winapi-i686-pc-windows-gnu-0.4.0.crate](https://static.crates.io/crates/winapi-i686-pc-windows-gnu/winapi-i686-pc-windows-gnu-0.4.0.crate) | `ac3b87c63620426dd9b991e5ce0329eff545bccbbb34f3be09ff6fb6ab51b7b6` |
| [winapi-util-0.1.9.crate](https://static.crates.io/crates/winapi-util/winapi-util-0.1.9.crate) | `cf221c93e13a30d793f7645a0e7762c55d169dbb0a49671918a2319d289b10bb` |
| [winapi-x86_64-pc-windows-gnu-0.4.0.crate](https://static.crates.io/crates/winapi-x86_64-pc-windows-gnu/winapi-x86_64-pc-windows-gnu-0.4.0.crate) | `712e227841d057c1ee1cd2fb22fa7e5a5461ae8e48fa2ca79ec42cfc1931183f` |
| [windows-sys-0.59.0.crate](https://static.crates.io/crates/windows-sys/windows-sys-0.59.0.crate) | `1e38bc4d79ed67fd075bcc251a1c39b32a1776bbe92e5bef1f0bf1f8c531853b` |
| [windows-targets-0.52.6.crate](https://static.crates.io/crates/windows-targets/windows-targets-0.52.6.crate) | `9b724f72796e036ab90c1021d4780d4d3d648aca59e491e6b98e725b84e99973` |
| [windows-targets-0.53.0.crate](https://static.crates.io/crates/windows-targets/windows-targets-0.53.0.crate) | `b1e4c7e8ceaaf9cb7d7507c974735728ab453b67ef8f18febdd7c11fe59dca8b` |
| [windows_aarch64_gnullvm-0.52.6.crate](https://static.crates.io/crates/windows_aarch64_gnullvm/windows_aarch64_gnullvm-0.52.6.crate) | `32a4622180e7a0ec044bb555404c800bc9fd9ec262ec147edd5989ccd0c02cd3` |
| [windows_aarch64_gnullvm-0.53.0.crate](https://static.crates.io/crates/windows_aarch64_gnullvm/windows_aarch64_gnullvm-0.53.0.crate) | `86b8d5f90ddd19cb4a147a5fa63ca848db3df085e25fee3cc10b39b6eebae764` |
| [windows_aarch64_msvc-0.52.6.crate](https://static.crates.io/crates/windows_aarch64_msvc/windows_aarch64_msvc-0.52.6.crate) | `09ec2a7bb152e2252b53fa7803150007879548bc709c039df7627cabbd05d469` |
| [windows_aarch64_msvc-0.53.0.crate](https://static.crates.io/crates/windows_aarch64_msvc/windows_aarch64_msvc-0.53.0.crate) | `c7651a1f62a11b8cbd5e0d42526e55f2c99886c77e007179efff86c2b137e66c` |
| [windows_i686_gnu-0.52.6.crate](https://static.crates.io/crates/windows_i686_gnu/windows_i686_gnu-0.52.6.crate) | `8e9b5ad5ab802e97eb8e295ac6720e509ee4c243f69d781394014ebfe8bbfa0b` |
| [windows_i686_gnu-0.53.0.crate](https://static.crates.io/crates/windows_i686_gnu/windows_i686_gnu-0.53.0.crate) | `c1dc67659d35f387f5f6c479dc4e28f1d4bb90ddd1a5d3da2e5d97b42d6272c3` |
| [windows_i686_gnullvm-0.52.6.crate](https://static.crates.io/crates/windows_i686_gnullvm/windows_i686_gnullvm-0.52.6.crate) | `0eee52d38c090b3caa76c563b86c3a4bd71ef1a819287c19d586d7334ae8ed66` |
| [windows_i686_gnullvm-0.53.0.crate](https://static.crates.io/crates/windows_i686_gnullvm/windows_i686_gnullvm-0.53.0.crate) | `9ce6ccbdedbf6d6354471319e781c0dfef054c81fbc7cf83f338a4296c0cae11` |
| [windows_i686_msvc-0.52.6.crate](https://static.crates.io/crates/windows_i686_msvc/windows_i686_msvc-0.52.6.crate) | `240948bc05c5e7c6dabba28bf89d89ffce3e303022809e73deaefe4f6ec56c66` |
| [windows_i686_msvc-0.53.0.crate](https://static.crates.io/crates/windows_i686_msvc/windows_i686_msvc-0.53.0.crate) | `581fee95406bb13382d2f65cd4a908ca7b1e4c2f1917f143ba16efe98a589b5d` |
| [windows_x86_64_gnu-0.52.6.crate](https://static.crates.io/crates/windows_x86_64_gnu/windows_x86_64_gnu-0.52.6.crate) | `147a5c80aabfbf0c7d901cb5895d1de30ef2907eb21fbbab29ca94c5b08b1a78` |
| [windows_x86_64_gnu-0.53.0.crate](https://static.crates.io/crates/windows_x86_64_gnu/windows_x86_64_gnu-0.53.0.crate) | `2e55b5ac9ea33f2fc1716d1742db15574fd6fc8dadc51caab1c16a3d3b4190ba` |
| [windows_x86_64_gnullvm-0.52.6.crate](https://static.crates.io/crates/windows_x86_64_gnullvm/windows_x86_64_gnullvm-0.52.6.crate) | `24d5b23dc417412679681396f2b49f3de8c1473deb516bd34410872eff51ed0d` |
| [windows_x86_64_gnullvm-0.53.0.crate](https://static.crates.io/crates/windows_x86_64_gnullvm/windows_x86_64_gnullvm-0.53.0.crate) | `0a6e035dd0599267ce1ee132e51c27dd29437f63325753051e71dd9e42406c57` |
| [windows_x86_64_msvc-0.52.6.crate](https://static.crates.io/crates/windows_x86_64_msvc/windows_x86_64_msvc-0.52.6.crate) | `589f6da84c646204747d1270a2a5661ea66ed1cced2631d546fdfb155959f9ec` |
| [windows_x86_64_msvc-0.53.0.crate](https://static.crates.io/crates/windows_x86_64_msvc/windows_x86_64_msvc-0.53.0.crate) | `271414315aff87387382ec3d271b52d7ae78726f5d44ac98b4f4030c91880486` |
| [wio-0.2.2.crate](https://static.crates.io/crates/wio/wio-0.2.2.crate) | `5d129932f4644ac2396cb456385cbf9e63b5b30c6e8dc4820bdca4eb082037a5` |
| [wit-bindgen-rt-0.39.0.crate](https://static.crates.io/crates/wit-bindgen-rt/wit-bindgen-rt-0.39.0.crate) | `6f42320e61fe2cfd34354ecb597f86f413484a798ba44a8ca1165c58d42da6c1` |
| [wyz-0.5.1.crate](https://static.crates.io/crates/wyz/wyz-0.5.1.crate) | `05f360fc0b24296329c78fda852a1e9ae82de9cf7b27dae4b7f62f118f77b9ed` |
| [yeslogic-fontconfig-sys-6.0.0.crate](https://static.crates.io/crates/yeslogic-fontconfig-sys/yeslogic-fontconfig-sys-6.0.0.crate) | `503a066b4c037c440169d995b869046827dbc71263f6e8f3be6d77d4f3229dbd` |
| [anes-0.1.6.crate](https://static.crates.io/crates/anes/anes-0.1.6.crate) | `4b46cbb362ab8752921c97e041f5e366ee6297bd428a31275b9fcf1e380f7299` |
| [cast-0.3.0.crate](https://static.crates.io/crates/cast/cast-0.3.0.crate) | `37b2a672a2cb129a2e41c10b1224bb368f9f37a2b16b612598138befd7b37eb5` |
| [ciborium-0.2.2.crate](https://static.crates.io/crates/ciborium/ciborium-0.2.2.crate) | `42e69ffd6f0917f5c029256a24d0161db17cea3997d185db0d35926308770f0e` |
| [ciborium-io-0.2.2.crate](https://static.crates.io/crates/ciborium-io/ciborium-io-0.2.2.crate) | `05afea1e0a06c9be33d539b876f1ce3692f4afea2cb41f740e7743225ed1c757` |
| [ciborium-ll-0.2.2.crate](https://static.crates.io/crates/ciborium-ll/ciborium-ll-0.2.2.crate) | `57663b653d948a338bfb3eeba9bb2fd5fcfaecb9e199e87e1eda4d9e8b240fd9` |
| [criterion-0.6.0.crate](https://static.crates.io/crates/criterion/criterion-0.6.0.crate) | `3bf7af66b0989381bd0be551bd7cc91912a655a58c6918420c9527b1fd8b4679` |
| [criterion-plot-0.5.0.crate](https://static.crates.io/crates/criterion-plot/criterion-plot-0.5.0.crate) | `6b50826342786a51a89e2da3a28f1c32b06e387201bc2d19791f622c673706b1` |
| [crunchy-0.2.3.crate](https://static.crates.io/crates/crunchy/crunchy-0.2.3.crate) | `43da5946c66ffcc7745f48db692ffbb10a83bfe0afd96235c5c2a4fb23994929` |
| [half-2.6.0.crate](https://static.crates.io/crates/half/half-2.6.0.crate) | `459196ed295495a68f7d7fe1d84f6c4b7ff0e21fe3017b2f283c6fac3ad803c9` |
| [itertools-0.10.5.crate](https://static.crates.io/crates/itertools/itertools-0.10.5.crate) | `b0fd2260e829bddf4cb6ea802289de2f86d6a7a690192fbe91b3f46e0f2c8473` |
| [itertools-0.13.0.crate](https://static.crates.io/crates/itertools/itertools-0.13.0.crate) | `413ee7dfc52ee1a4949ceeb7dbc8a33f2d6c088194d9f922fb8318faf1f01186` |
| [oorandom-11.1.5.crate](https://static.crates.io/crates/oorandom/oorandom-11.1.5.crate) | `d6790f58c7ff633d8771f42965289203411a5e5c68388703c06e14f24770b41e` |
| [plotters-svg-0.3.7.crate](https://static.crates.io/crates/plotters-svg/plotters-svg-0.3.7.crate) | `51bae2ac328883f7acdfea3d66a7c35751187f870bc81f94563733a154d7a670` |
| [rayon-1.10.0.crate](https://static.crates.io/crates/rayon/rayon-1.10.0.crate) | `b418a60154510ca1a002a752ca9714984e21e4241e804d32555251faf8b78ffa` |
| [rayon-core-1.12.1.crate](https://static.crates.io/crates/rayon-core/rayon-core-1.12.1.crate) | `1465873a3dfdaa8ae7cb14b4383657caab0b3e8a0aa9ae8e04b044854c8dfce2` |
| [tinytemplate-1.2.1.crate](https://static.crates.io/crates/tinytemplate/tinytemplate-1.2.1.crate) | `be4d6b5f19ff7664e8c98d03e2139cb510db9b0a60b55f8e8709b689d939b6bc` |
| [rust-src-nightly-2025-12-22.tar.xz](https://static.rust-lang.org/dist/2025-12-22/rust-src-nightly.tar.xz) | `548d78b43e5cab86a793267ffe756b99737d7f0397acf1181acc7d939b34d2a7` |
| [addr2line-0.25.1.crate](https://static.crates.io/crates/addr2line/addr2line-0.25.1.crate) | `1b5d307320b3181d6d7954e663bd7c774a838b8220fe0593c86d9fb09f498b4b` |
| [adler2-2.0.1.crate](https://static.crates.io/crates/adler2/adler2-2.0.1.crate) | `320119579fcad9c21884f5c4861d16174d0e06250625266f50fe6898340abefa` |
| [cc-1.2.0.crate](https://static.crates.io/crates/cc/cc-1.2.0.crate) | `1aeb932158bd710538c73702db6945cb68a8fb08c519e6e12706b94263b36db8` |
| [cfg-if-1.0.4.crate](https://static.crates.io/crates/cfg-if/cfg-if-1.0.4.crate) | `9330f8b2ff13f34540b44e946ef35111825727b38d33286ef986142615121801` |
| [dlmalloc-0.2.11.crate](https://static.crates.io/crates/dlmalloc/dlmalloc-0.2.11.crate) | `06cdfe340b16dd990c54cce79743613fa09fbb16774f33a77c9fd196f8f3fa30` |
| [foldhash-0.2.0.crate](https://static.crates.io/crates/foldhash/foldhash-0.2.0.crate) | `77ce24cb58228fbb8aa041425bb1050850ac19177686ea6e0f41a70416f56fdb` |
| [fortanix-sgx-abi-0.6.1.crate](https://static.crates.io/crates/fortanix-sgx-abi/fortanix-sgx-abi-0.6.1.crate) | `5efc85edd5b83e8394f4371dd0da6859dff63dd387dab8568fece6af4cde6f84` |
| [getopts-0.2.24.crate](https://static.crates.io/crates/getopts/getopts-0.2.24.crate) | `cfe4fbac503b8d1f88e6676011885f34b7174f46e59956bba534ba83abded4df` |
| [gimli-0.32.3.crate](https://static.crates.io/crates/gimli/gimli-0.32.3.crate) | `e629b9b98ef3dd8afe6ca2bd0f89306cec16d43d907889945bc5d6687f2f13c7` |
| [hashbrown-0.16.1.crate](https://static.crates.io/crates/hashbrown/hashbrown-0.16.1.crate) | `841d1cc9bed7f9236f321df977030373f4a4163ae1a7dbfe1a51a2c1a51d9100` |
| [hermit-abi-0.5.2.crate](https://static.crates.io/crates/hermit-abi/hermit-abi-0.5.2.crate) | `fc0fef456e4baa96da950455cd02c081ca953b141298e41db3fc7e36b1da849c` |
| [libc-0.2.178.crate](https://static.crates.io/crates/libc/libc-0.2.178.crate) | `37c93d8daa9d8a012fd8ab92f088405fb202ea0b6ab73ee2482ae66af4f42091` |
| [memchr-2.7.6.crate](https://static.crates.io/crates/memchr/memchr-2.7.6.crate) | `f52b00d39961fc5b2736ea853c9cc86238e165017a493d1d5c8eac6bdc4cc273` |
| [miniz_oxide-0.8.9.crate](https://static.crates.io/crates/miniz_oxide/miniz_oxide-0.8.9.crate) | `1fa76a2c86f704bdb222d66965fb3d63269ce38518b83cb0575fca855ebb6316` |
| [moto-rt-0.15.2.crate](https://static.crates.io/crates/moto-rt/moto-rt-0.15.2.crate) | `0bf4bc387d3b3502cb92c09ec980cca909b94978e144c61da8319ecf4bc8d031` |
| [object-0.37.3.crate](https://static.crates.io/crates/object/object-0.37.3.crate) | `ff76201f031d8863c38aa7f905eca4f53abbfa15f609db4277d44cd8938f33fe` |
| [r-efi-5.3.0.crate](https://static.crates.io/crates/r-efi/r-efi-5.3.0.crate) | `69cdb34c158ceb288df11e18b4bd39de994f6657d83847bdffdbd7f346754b0f` |
| [r-efi-alloc-2.1.0.crate](https://static.crates.io/crates/r-efi-alloc/r-efi-alloc-2.1.0.crate) | `dc2f58ef3ca9bb0f9c44d9aa8537601bcd3df94cc9314a40178cadf7d4466354` |
| [rand-0.9.2.crate](https://static.crates.io/crates/rand/rand-0.9.2.crate) | `6db2770f06117d490610c7488547d543617b21bfa07796d7a12f6f1bd53850d1` |
| [rand_core-0.9.3.crate](https://static.crates.io/crates/rand_core/rand_core-0.9.3.crate) | `99d9a13982dcf210057a8a78572b2217b667c3beacbf3a0d8b454f6f82837d38` |
| [rand_xorshift-0.4.0.crate](https://static.crates.io/crates/rand_xorshift/rand_xorshift-0.4.0.crate) | `513962919efc330f829edb2535844d1b912b0fbe2ca165d613e4e8788bb05a5a` |
| [rustc-demangle-0.1.26.crate](https://static.crates.io/crates/rustc-demangle/rustc-demangle-0.1.26.crate) | `56f7d92ca342cea22a06f2121d944b4fd82af56988c270852495420f961d4ace` |
| [rustc-literal-escaper-0.0.5.crate](https://static.crates.io/crates/rustc-literal-escaper/rustc-literal-escaper-0.0.5.crate) | `e4ee29da77c5a54f42697493cd4c9b9f31b74df666a6c04dfc4fde77abe0438b` |
| [unwinding-0.2.8.crate](https://static.crates.io/crates/unwinding/unwinding-0.2.8.crate) | `60612c845ef41699f39dc8c5391f252942c0a88b7d15da672eff0d14101bbd6d` |
| [vex-sdk-0.27.1.crate](https://static.crates.io/crates/vex-sdk/vex-sdk-0.27.1.crate) | `79e5fe15afde1305478b35e2cb717fff59f485428534cf49cfdbfa4723379bf6` |
| [wasi-0.11.1+wasi-snapshot-preview1.crate](https://static.crates.io/crates/wasi/wasi-0.11.1+wasi-snapshot-preview1.crate) | `ccf3ec651a847eb01de73ccad15eb7d99f80485de043efb2f370cd654f4ea44b` |
| [wasi-0.14.4+wasi-0.2.4.crate](https://static.crates.io/crates/wasi/wasi-0.14.4+wasi-0.2.4.crate) | `88a5f4a424faf49c3c2c344f166f0662341d470ea185e939657aaff130f0ec4a` |
| [windows-link-0.2.1.crate](https://static.crates.io/crates/windows-link/windows-link-0.2.1.crate) | `f0805222e57f7521d6a62e36fa9163bc891acd422f971defe97d64e70d0a4fe5` |
| [windows-sys-0.60.2.crate](https://static.crates.io/crates/windows-sys/windows-sys-0.60.2.crate) | `f2f500e4d28234f72040990ec9d39e3a6b950f9f22d3dba18416c35882612bcb` |
| [windows-targets-0.53.5.crate](https://static.crates.io/crates/windows-targets/windows-targets-0.53.5.crate) | `4945f9f551b88e0d65f3db0bc25c33b8acea4d9e41163edf90dcd0b19f9069f3` |
| [windows_aarch64_gnullvm-0.53.1.crate](https://static.crates.io/crates/windows_aarch64_gnullvm/windows_aarch64_gnullvm-0.53.1.crate) | `a9d8416fa8b42f5c947f8482c43e7d89e73a173cead56d044f6a56104a6d1b53` |
| [windows_aarch64_msvc-0.53.1.crate](https://static.crates.io/crates/windows_aarch64_msvc/windows_aarch64_msvc-0.53.1.crate) | `b9d782e804c2f632e395708e99a94275910eb9100b2114651e04744e9b125006` |
| [windows_i686_gnu-0.53.1.crate](https://static.crates.io/crates/windows_i686_gnu/windows_i686_gnu-0.53.1.crate) | `960e6da069d81e09becb0ca57a65220ddff016ff2d6af6a223cf372a506593a3` |
| [windows_i686_gnullvm-0.53.1.crate](https://static.crates.io/crates/windows_i686_gnullvm/windows_i686_gnullvm-0.53.1.crate) | `fa7359d10048f68ab8b09fa71c3daccfb0e9b559aed648a8f95469c27057180c` |
| [windows_i686_msvc-0.53.1.crate](https://static.crates.io/crates/windows_i686_msvc/windows_i686_msvc-0.53.1.crate) | `1e7ac75179f18232fe9c285163565a57ef8d3c89254a30685b57d83a38d326c2` |
| [windows_x86_64_gnu-0.53.1.crate](https://static.crates.io/crates/windows_x86_64_gnu/windows_x86_64_gnu-0.53.1.crate) | `9c3842cdd74a865a8066ab39c8a7a473c0778a3f29370b5fd6b4b9aa7df4a499` |
| [windows_x86_64_gnullvm-0.53.1.crate](https://static.crates.io/crates/windows_x86_64_gnullvm/windows_x86_64_gnullvm-0.53.1.crate) | `0ffa179e2d07eee8ad8f57493436566c7cc30ac536a3379fdf008f47f6bb7ae1` |
| [windows_x86_64_msvc-0.53.1.crate](https://static.crates.io/crates/windows_x86_64_msvc/windows_x86_64_msvc-0.53.1.crate) | `d6bbff5f0aada427a1e5a6da5f1f98158182f26556f345ac9e04d36d0ebed650` |
| [wit-bindgen-0.45.1.crate](https://static.crates.io/crates/wit-bindgen/wit-bindgen-0.45.1.crate) | `5c573471f125075647d03df72e026074b7203790d41351cd6edc96f46bcccd36` |

## Polices et démonstration embarquées

| Fichier | SHA-256 |
| --- | --- |
| NotoSans-Regular.ttf | `478c558ea716033cd60c03438f628dfa75694dcf6b5f6d505a2f05fd2b4f3823` |
| NotoSansArabic-Regular.ttf | `bdff3e5659d67e67def05b33f749683b9376ae819d65d3dd62ac4640b3aaef48` |
| NotoSansCJKsc-Regular.otf | `2c76254f6fc379fddfce0a7e84fb5385bb135d3e399294f6eeb6680d0365b74b` |
| NotoSansHebrew-Regular.ttf | `cdefaf8efd47045f6820928eba84db5bed7557539328952b5f828315485e02ee` |
| sample.mp4 | `729d898a8ec27dd7fc607b728d6bbc36b0591d23bf1915dfb04cb9e1c18d40c5` |

Les frameworks système Apple proviennent du SDK. Les sources d’Aperture et du générateur de démonstration accompagnent également les binaires. Voir `THIRD_PARTY_NOTICES.md` et `docs/DISTRIBUTION.md`.
