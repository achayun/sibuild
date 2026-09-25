# sibuild: clangd integration.
#
# Exports a compile_commands.json (https://clang.llvm.org/docs/JSONCompilationDatabase.html)
# from the build journal $(BUILD_DIR)/build.db (see builddb.inc.mk).
ifeq "$(origin clangd_inc_mk)" "undefined"
clangd_inc_mk := defined

ifndef SIBUILD_DIR
SIBUILD_DIR := $(patsubst %/,%,$(dir $(lastword $(MAKEFILE_LIST))))
endif
include $(SIBUILD_DIR)/builddb.inc.mk

COMPILE_COMMANDS_JSON := $(BUILD_DIR)/compile_commands.json

# `compile_commands` view: the latest command per TU (translation unit), i.e. only .o outputs.
$(BUILD_DB): BUILD_DB_SCHEMA += CREATE VIEW IF NOT EXISTS compile_commands AS SELECT * FROM build_commands WHERE id IN (SELECT MAX(id) FROM build_commands WHERE output LIKE '%.o' GROUP BY file);

$(COMPILE_COMMANDS_JSON): $(BUILD_DB)
	$(call log,JSON,$@)
	@$(SQLITE) -readonly -json $(BUILD_DB) "SELECT command,directory,file,output FROM compile_commands;" > $@

post_build:: $(COMPILE_COMMANDS_JSON)

# dot-clangd: scaffold .clangd at the project root:
#   CompilationDatabase - point clangd at BUILD_DIR (clangd already finds ./ and ./build). Useful for custom BUILD_DIR
#   QueryDriver         - specify $(CC)/$(CXX) paths, useful for cross-compilation.
# Run: make dot-clangd
DOT_CLANGD ?= $(PROJ_DIR)/.clangd
$(DOT_CLANGD):
	$(call log,GEN,$@)
	@{ \
	  printf 'CompileFlags:\n'; \
	  printf '  CompilationDatabase: %s\n' '$(call rel,$(BUILD_DIR))'; \
	  drivers=$$({ command -v $(CC); command -v $(CXX); } 2>/dev/null | sort -u | paste -sd, -); \
	  if [ -n "$$drivers" ]; then printf '  QueryDriver: [%s]\n' "$$drivers"; fi; \
	} > $@

.PHONY: dot-clangd
dot-clangd: $(DOT_CLANGD)

endif # ifeq "$(origin clangd_inc_mk)" "undefined"
