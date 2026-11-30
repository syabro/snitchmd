# Build and CI

A no-change rebuild does not measure LLVM optimization time after a browser source edit. Do not assume `-fincremental --watch` provides the same speedup on macOS and Linux.

# Tasks

- [ ] BLD-012 Measure a local rebuild with no source changes
  A baseline separates time spent rebuilding from time saved by cache hits.

  Run `ZIGFLAGS="--summary all" just dev` twice on the same commit. Do not use `--time-report`: it forces a rebuild.

  DoD: record elapsed time, step timings, and cache hits for both runs. Repeat the measurement after switching the dev build path.

- [x] BLD-013 Use `make build-dev` for `just dev`
  Local development uses the dev build while releases keep the optimized build.

  DoD: a clean checkout with build dependencies installed produces a working `dist/snitchmd` through `just dev` without relying on a snapshot from an earlier build. The release build remains unchanged.

  **Implemented:**
  - `just dev` builds the debug executable without generating a V8 snapshot.
  - The recipe creates `dist/` when needed and writes `dist/snitchmd` there.

- [x] BLD-014 Respect the Zig cache directory set by CI
  CI builds write to the cache that `setup-zig` saves; local builds keep their fallback.

  Use `export ZIG_GLOBAL_CACHE_DIR="${ZIG_GLOBAL_CACHE_DIR:-$BUILD/zig-global}"` in `scripts/build.sh`.

  DoD: verify that a configured path is preserved and an unset variable resolves to `$BUILD/zig-global`.

- [ ] BLD-015 Warm the release build cache on `master`
  Release tags can reuse build artifacts cached by the default branch for the same platform.

  Check whether manual runs already populate this cache.

  DoD: a tag build restores a cache created on `master` for the same platform, and the `master` run does not publish a release.

- [x] BLD-016 Cache the V8 download and check Zig cache eviction
  Repeat CI builds reuse the V8 archive, and cleanup logs show whether the Zig cache limit needs to change.

  Check the pinned `setup-zig` action’s size limit and cleanup logs before changing the limit; eviction has not been confirmed.

  DoD: a second CI run restores the V8 archive from `.lp-cache` without downloading it again. Record the configured Zig cache limit and what the logs show about eviction.

  **Verified:**
  - The [second run](https://github.com/syabro/snitchmd/actions/runs/46267371821) restored the V8 archives on all four platforms and built without downloading V8 again.
  - At its default 2048 MiB limit, `setup-zig` cleared the Zig compiler cache on both Linux runners in the [first run](https://github.com/syabro/snitchmd/actions/runs/46263715533). Both macOS caches survived. All four were under the limit in the second run.
