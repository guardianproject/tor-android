## UPCOMING 0.4.9.18.2
- BUG: Fix FileObserver constructor crashing on Android APIs 24-28. Credits to @pier-bezuhoff for reporting the issue and @sergchentsov for the elegant fix! https://github.com/guardianproject/tor-android/issues/205
- BUILD: Removed duplicate call to `check_android_dependencies` in `tor-droid-make.sh` when making a release build 
- BUILD: Removed unused variables in `tor-droid-make.sh`'s `build_info` function
- BUILD: Remove `showsetup` Makefile target. Stop assigning now unused `NDK_BIT` in Makefile
- BUILD: Javadoc task is now reproducible, closes longstanding https://github.com/guardianproject/tor-android/issues/66
- BUILD: Ship release builds with isMinifyEnabled=true. Ship consumer proguard rules to prevent mangling of JNI classes. Closes https://github.com/guardianproject/tor-android/issues/70
- BUILD: Modify `tor-droid-make.sh` to **stop** building the sample app. It wastes time when making debug AARs, and will make everything on Tor's GitLab's CI much faster
- BUILD: Remove deprecated JVM `.buildinfo` file from `tor-droid-make.sh`. See: https://reproducible-builds.org/docs/jvm/#buildinfo-file
- BUILD: Remove `sourcesJar` gradle task from debug builds started from `tor-droid-make.sh`. The AAR is unobfuscated.
- BUILD: Remove `bundle` and `release` subcommands in `tor-droid-make.sh` after confirming with @n8fr8 that they havne't been used to make builds in sometime. Also removes antiquated helper functions like `pom` which used to be used for Maven
- BUILD: Remove Guardian Project Maven Repository instruction from `README.md` and from `settings.gradle`. Current (from Guardian Project) and Future Releases (from Tor Project) will be on Maven Central.
- BUILD: No logner define `sourcesJar` and `javadocJar` tasks in `build.gradle.kts` and use them in `tor-droid-make.sh`. They aren't used in that context, and they're generated again with Maven when publishing a release anyway.
- BUILD: Use TPO's podman Container to create/resolve a container for building tor-android. Uplate `.gitlab-ci.yml` to build debug AARs with it.
- BUILD: Add `gradle/verification-keyring.keys` and `gradle/verification-metadata.xml` to enable dependency varification on artifacts sourced through Gradle
- BUILD: Pin JVM Version and Vendor in `gradle/gradle-daemon-jvm.properties`. Use this to ensure proejct is always built with the pinned JVM in `tor-android-binary`'s `build.gradle.kts`
- BUILD: Fixed a minor issue that prevented build repdocubility when running jobs on Gitlab's CI. Verified that a local build and a CI build are byte-for-byte identical.
- BUILD: Update Gradle Wrapper from 9.9.3->9.9.4
- BUILD: Removed very out of date and unused TorService tests, some involve native unit tests compiled from C-tor which we don't even build anymore
- BUILD: Remove Guaridan Project environment variables + publishing config from gradle.properties
- BUILD: Add distributionSha256Sum to gradle-wrapper.properties

## 0.4.9.18.1 - December 3, 2026
- BUG: Fix use-after-free bug when when socket() or connect() fails in prepareFileDescriptor. Causes crashes on devices with MTE enabled (default on GrapheneOS on Pixel8+ https://github.com/guardianproject/tor-android/issues/204
- MISC: Remove GP patch 0015-add-Guardian-Project-FUNDING.yml.patch - it was a funding file on Guardian Project's old Gitlab fork of tor
- MISC: Remove GP patch 0016-disable-gitlab-ci-for-now-so-it-doesn-t-use-2000-min.patch - it just changed GitLab CI's settings on an old GP fork of tor 
- MISC: Renumber GP patches to reflect the 6 that have been removed from tor-android
- MISC: Added back gradle.properties changes so n8fr8 can make maven relesases while Guardian Project still is the canonical home of tor-android 

## 0.4.9.18 - December 2, 2026
- LIB: Update tor to tor-0.4.9.18
- LIB: Update zstd to v1.6.0
- LIB: Update openssl to 3.5.10
- BUG: Fix regression with libevent + openssl 
- ANDROID: Update Android Gradle Plugin to latest release
- ANDROID: Introduce GeoipUtils.kt, package now ships with geoip and geoip6 as R.raw Android resources
- ANDROID: Update gradle wrapper to 9.9.3
- ANDROID: Update to latest Android Gradle Plugin 
- BUILD: Remove fork of bitmold/tor (formerly guardianproject/tor) Instead use canonical tor repo from torproject
- BUILD: Apply GP patches we use onto our fork onto the vanilla tor git clone at build time 
- BUILD: Builds were never proplery parallelized with nprocs, NDK compilation now builds much faster (8 times faster on my machine) 
- BUILD: Remove dependency on Guardian Project's jtorctl library, we now directly build with these java classes and apps using tor-android don't need this dependency
- BUILD: just plain `make` when building while exporting `MAKEFLAGS`. Fixes GH Issue #202
- BUILD: remove obsolete check for 32bit NDK in `external/Makefile`
- BUILD: stop applying 2 Guardian Project commits onto tor. They modify `tor`'s `.gitlab-ci.yml` and cause merge conflicts on tor 0.4.9.18. These only made sense when GP had their own fork of `tor` on its GitLab
- BUILD: stop applying 2 no-op Guaridan Project commits onto tor. These were ancient Android changes to `tor` that have long since been upstreamed. 
- MISC: Create .gitlab-ci.yml, Beginning migration off of Guardian Project's GitHub and to gitlab.torproject.org
- MISC: Remove ancient AUTHORS file, which was from Orbot and from 13 years ago
- MISC: Create `external/guardian-tor-patches/README.md` giving historical context to the GP's forks of tor and explains why of the 20 patches only 16 are present.

## 0.4.9.17 - November 16, 2026
- Exclude x86 ABI from default builds, we only use it when emulating API 24 devices
- Update to gralde 9.9.1
- Update to tor-0.4.9.17
- Update to zlib v1.4

## 0.4.9.14 - October 8, 2026

- Update to [`tor` 0.4.9.14](https://forum.torproject.org/t/security-release-0-4-9-14/22241)
- Update to gradle 9.8.1
- Fully use gradle toolchain resolver, removing old `COMPILE_OPTIONS` blocks from `build.gradle.kts`

## 0.4.9.13.2 - October 5, 2026

- small build update for official public release

## 0.4.9.13.1 - October 2, 2026

- use [`openssl` 3.5.9](https://github.com/openssl/openssl/releases#release-openssl-3.5.9)
- [fix crash on APIs 24 + 25](https://github.com/guardianproject/tor-android/pull/200)
- Update `README.md`, added `CHANGELOG.md`
