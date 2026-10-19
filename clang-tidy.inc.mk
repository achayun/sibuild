# sibuild: clang-tidy linting driven by compile_commands.json.
#
# include this Makefile for an optional clang-tidy linting step. Linting is slow,
# memory intensive, and requires clang-tools-extra installed.
ifeq "$(origin clang_tidy_inc_mk)" "undefined"
clang_tidy_inc_mk := defined

ifndef SIBUILD_DIR
SIBUILD_DIR := $(patsubst %/,%,$(dir $(lastword $(MAKEFILE_LIST))))
endif
include $(SIBUILD_DIR)/clangd.inc.mk

CLANG_TIDY         ?= clang-tidy
RUN_CLANG_TIDY     ?= run-clang-tidy
CLANG_TIDY_CONFIG  ?= $(PROJ_DIR)/.clang-tidy
# Only lint first-party headers by default; override per project as needed.
#Extend with flags e.g. -export-fixes=$(BUILD_DIR)/clang-tidy-report.yaml etc.
CLANG_TIDY_EXTRA_ARGS ?=

.PHONY: clang-tidy clang-tidy-verify

clang-tidy-verify: $(CLANG_TIDY_CONFIG)
	@$(CLANG_TIDY) --config-file="$(CLANG_TIDY_CONFIG)" --verify-config

clang-tidy: clang-tidy-verify $(COMPILE_COMMANDS_JSON)
	@$(RUN_CLANG_TIDY) \
		-clang-tidy-binary="$(CLANG_TIDY)" \
		-quiet \
		-p "$(dir $(COMPILE_COMMANDS_JSON))" \
		-config-file="$(CLANG_TIDY_CONFIG)" \
		$(CLANG_TIDY_EXTRA_ARGS)

post_build:: clang-tidy

endif # ifeq "$(origin clang_tidy_inc_mk)" "undefined"
