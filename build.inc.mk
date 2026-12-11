# sibuild: general build definitions and lifecycle targets
ifeq "$(origin build_inc_mk)" "undefined"
build_inc_mk := defined

# SIBUILD_DIR locates the sibuild makefiles. A project may set it before including (e.g. SIBUILD_DIR := $(PROJ_DIR)/sibuild);
# Defaults to the absolute directory this file lives in. Set once using `ifndef/:=` rather than `?=:`
# ?= is recursively expanded, so $(lastword ...) would be re-evaluated later and point at the wrong file
# := captures value once, conditionally with ifndef
ifndef SIBUILD_DIR
    SIBUILD_DIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
endif

# PROJ_DIR - Project root is the anchor for the source tree; by default the top level repo path of the main Makefile,
# even if invoked from a submodule or a different path.
ifndef PROJ_DIR
    PROJ_DIR := $(shell git -C $(abspath $(dir $(firstword $(MAKEFILE_LIST)))) rev-parse --show-toplevel 2>/dev/null)
endif
# Normalize given / set path
override PROJ_DIR := $(abspath $(PROJ_DIR))
export PROJ_DIR

ifeq ($(strip $(PROJ_DIR)),)
    $(error sibuild: PROJ_DIR is empty -- not a git repository? Set PROJ_DIR explicitly before including sibuild, e.g. PROJ_DIR := $$(CURDIR))
endif

# BUILD_DIR - Output and intermediate artifacts directory.
ifndef BUILD_DIR
    BUILD_DIR := $(PROJ_DIR)/build
endif
# Normalize given / set path
override BUILD_DIR := $(abspath $(BUILD_DIR))
export BUILD_DIR


# GNU Make 4.4 references GNUMAKEFLAGS while rebuilding MAKEFLAGS. Define to prevent warning.
GNUMAKEFLAGS ?=

# Strict make run with minimal assumptions
MAKEFLAGS += --warn-undefined-variables --no-builtin-rules --no-builtin-variables --no-print-directory
.SUFFIXES:			# Delete all default suffixes
.SECONDARY:			# Do not delete intermediate targets, trust me, I am an engineer
.DELETE_ON_ERROR:	# If a recipe fails, delete its (possibly half-written) target. Use .PRECIOUS to protect specific targets

# Measure build time and identify this build. Conditional one-time with ifndef/:= rather than ?=:
ifndef START_TIME
START_TIME := $(shell date +%s)
endif
export START_TIME

# Force a predictable UTF-8 locale so tools (sort, sed, etc.) behave consistently
# regardless of user's environment. C.UTF-8 ships on macOS and on glibc >= 2.35;
# if absent tools warn and fall back to the plain C locale.
LOCALE := C.UTF-8
export LANG := $(LOCALE)
export LANGUAGE := $(LOCALE)
export LC_ALL := $(LOCALE)

# Reproducible builds: SOURCE_DATE_EPOCH for __DATE__/__TIME__ and other tools
# respecting it (https://reproducible-builds.org/docs/source-date-epoch/#makefile).
# Set to the date of the last commit.
ifndef SOURCE_DATE_EPOCH
SOURCE_DATE_EPOCH := $(or $(shell git -C $(PROJ_DIR) log -1 --pretty=%ct 2>/dev/null),0)
endif
export SOURCE_DATE_EPOCH

# Shell tools behavior. '--' guards against paths starting with '-'.
MKDIR = mkdir -p --
RM = rm -rf --

# Convert an absolute path relative to project, by stripping PROJ_DIR or BUILD_DIR prefix.
# patsubst is anchored at the start and must match whole word.
rel = $(patsubst $(PROJ_DIR)/%,%,$(patsubst $(BUILD_DIR)/%,%,$(abspath $(1))))

# Resolve path under PROJ_DIR
# Lets source lists be shorthanded project-relative (src/main.c) rather than $(PROJ_DIR)/src/main.c
# Absolute paths outside the project are unchanged (e.g. /usr/include/... )
at_proj = $(foreach f,$(1),$(if $(filter /%,$(f)),$(f),$(PROJ_DIR)/$(f)))

# Map source files in the project to targets under BUILD_DIR, appending suffix such as .c -> .c.o
# The translation always appends to prevent collision on identically named files
# (e.g. util.c -> util.c.o, util.cxx -> util.cxx.o).
to_build_target = $(addprefix $(BUILD_DIR)/,$(call rel,$(addsuffix $(1),$(call at_proj,$(2)))))

# log: Kbuild-style terse progress line: $(call log,TAG,msg).
# Uses printf rather than $(info) so lines appear in execution order with parallel (-j) builds.
log = @printf '  %-4s %s\n' '$(strip $(1))' '$(call rel,$(2))'

# Shell fragments to run after the build command in build_cmd.
# Extend with statement ending with ';' i.e: build_cmd_post += <command>;
build_cmd_post ?=

# Wrapper to run a build command:
#     $(call build_cmd,$(1)=log tag, $(2)=log message (usually path), $(3)=command)
# Logs the command, makes the output directory, executes the command quietly, runs build_cmd_post,
# and prints the full command on failure.
# Weak define (ifndef) to allow override
ifndef build_cmd
define build_cmd
	$(call log,$(1),$(2))
	@$(MKDIR) $(dir $@)
	@$(3); build_status=$$?; \
	$(build_cmd_post) \
	[ $$build_status -eq 0 ] || { printf '[FAILED] %s\n' "$(3)" >&2; exit $$build_status; }
endef
endif


$(BUILD_DIR):
	@$(MKDIR) $@

# Build lifecycle PHASES
PHASES = configure generate_sources collect_objects targets post_build
.PHONY: build $(PHASES)

# The top-level makefile, so each phase sub-make re-enters this same build.
sibuild_makefile := $(firstword $(MAKEFILE_LIST))

# PHASES are extensible (default empty) double-colon targets.
$(PHASES):: | $(BUILD_DIR)
	@:

# Each phase runs as a sequential sub-makes to prevent race with earlier one. Each phase can be parallelized with -j.
build::
	@for phase in $(PHASES); do \
		$(MAKE) --no-print-directory -f '$(sibuild_makefile)' $$phase || exit $$?; \
	done

# Delegating independent sub `make` runs: $(call submake,DIR,ARGS)
submake = env -u MAKEFLAGS -u MAKEOVERRIDES TZ=UTC $(MAKE) --no-print-directory -C $(1) $(2)

.DEFAULT_GOAL = build

endif # ifeq "$(origin build_inc_mk)" "undefined"
