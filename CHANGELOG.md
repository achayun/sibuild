# Changelog

All notable changes to sibuild are documented here.
The format is based on [Keep a Changelog](https://keepachangelog.com/).
This project adheres to [Semantic Versioning](https://semver.org/).

## [1.1.3] - 2026-11-29

### Features
- Submake - a single macro to trigger independent sub-`make`s for third party builds
- Git submodule utilities for independent builds

### Fixes
- Fixed the docker timezone. When mounting /etc/localtime as an override, some guests symlink that
  `to /usr/share/zoneinfo/Etc/UTC` and the guest timezone becomes `UTC` skewing time.
- Submodule update now defaults to depth=1 when updating
- Create attic dir on configure step

## [1.1.2] - 2026-11-29

Uniformity and fixed from writing tutorials for `sibuild-wiki`

### Fixes

- `build_cmd` command hook chaining fixed (again)
- Don't use `--recursive` for submodule update, can be done via target specific flags
- Simplified targets in `clangd.inc.mk` `clang-tidy.inc.mk` and `stats.inc.mk`
- Documentation styling changes

## [1.1.1] - 2026-09-13

Fixed shell syntax error in build_cmd when not using build.db

### Features

- Default PROJ_DIR now anchors at the folder of the top level Makefile instead of the folder being run from.

### Fixes

- build_cmd_post was empty rather then nop i.e. `:`, causing a shell syntax error.

## [1.1.0] - 2026-09-06

The artifact attic - journal build outputs in a git repository

### Features

- `attic.inc.mk` - archives successful build artifacts (tracked in build.db) in a git
  repository (default under `BUILD_DIR`).
- `builddb.inc.mk` - the build journal, split out of `clangd.inc.mk`.

### Fixes

- Properly quote shell commands when INSERT into build.db.

## [1.0.7] - 2026-09-02

Reproducible build

**Warning** run_cmd was renamed to build_cmd, so if used outside sibuild this would be a breaking change.
Unpleasant but better to do this early on when there are no still no usages.

### Fixes
- ar .a implicit rule now removes the old archive before creating the new one so removed entries are not kept in the archive.

### Features
In preparation for the attic, several reproducible build concepts were added:
- SOURCE_DATE_EPOCH for deterministic date and time across builds (derived from last git commit)
- GCC only - LTO frandom-seed derived from file path in the project

## [1.0.6] - 2026-08-28
Fixes: Postpone compiler version with lazy evaluation

## [1.0.5] - 2026-08-28

Fix a bug where the pattern matching would skip Dockerfile at the project dir root.

## [1.0.4] - 2026-08-26

Documentation improvements

### Features

- Added bootstrapping documentation in README.md
- Improved build journal to include `pid` and build host name for parallel build containers identification
- Improved docker run and documentation
- Added support for CPP templated .ld.in files for firmware



## [1.0.3] - 2026-07-13

Added docker compatible tooling

### Features
docker.inc.mk is a preliminary implementation of building and running build commands
in docker compatible CLIs (docker,podman,nerdctl). The implementation is derived from
several working examples and may be suitable for only some cases.

## [1.0.2] - 2026-07-02

Minor bugfix release

### Fixes
- Allow extending PHASES

[1.0.2]: https://github.com/achayun/sibuild/releases/tag/v1.0.2

## [1.0.1] - 2026-06-30

Minor bugfix release

### Fixes
- Fixed a dependency issue with the git submodule Makefile. It now depends correctly on the submodule
  index which should change in top repo pull
- Some comments clarifying behavior
- Silence VENV shell

[1.0.1]: https://github.com/achayun/sibuild/releases/tag/v1.0.1

## [1.0.0] - 2026-06-18

First public release: the consolidation of a Makefile collection refined over years
across host and cross-compiled firmware projects into a uniform, documented build foundation.

### Features

- `build.inc.mk` - project anchors (`PROJ_DIR`, `BUILD_DIR`,
  `SIBUILD_DIR`, `GIT_ROOT`), Make hardening (no built-in rules/variables,
  warn on undefined variables), double-colon build lifecycle
  (`configure → generate_sources → collect_objects → targets → post_build`),
  and project path helpers (`rel` / `to_build_target` etc.).
- `ccxx.inc.mk` - C, C++, ASM implicit rules, a strict default warning
  set, static-archives (`%.a`) and host-executable (`%.out`) rules.
- `firmware.inc.mk` - cross-toolchain scaffolding: wires up the toolchain from
  `CROSS_COMPILE` and produces `.elf`+`.map`, `.bin`. Intel `.hex`,
  `.dis` on demand. Stays out of architecture policy (arch flags, `-std`,
  optimization level, freestanding, linker script, startup are the project's).
  Sets firmware good-practice flags defaults - LTO, code elimination and flash/RAM usage report.
- `stats.inc.mk` - sqlite3 build journal per-phase timing. Include and call `make build-report`.
- `clangd.inc.mk` - generate `compile_commands.json` and an include-path file;
  `make clangd-config` writes a `.clangd` (database path + `QueryDriver`, so clangd
  resolves a cross toolchain's system headers).
- `clang-tidy.inc.mk` - clang-tidy targets after the build is done.
- `python.inc.mk` - run Python build tooling in a sandboxed Python venv.
- `submodule.inc.mk` - lazy git submodule checkout.

[1.0.0]: https://github.com/achayun/sibuild/releases/tag/v1.0.0
