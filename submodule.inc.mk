# sibuild: initialize git submodules on demand.
ifeq "$(origin submodule_inc_mk)" "undefined"
submodule_inc_mk := defined

# Pass optional flags using target variables e.g.
# $(DEP_DIR)/.git: SUBMODULE_UPDATE_FLAGS += --recursive
# By default submodules are pulled without history. Override per target
SUBMODULE_UPDATE_FLAGS ?= --depth=1
%/.git: $(shell git rev-parse --absolute-git-dir)/index
	$(call log,GIT,$(@D))
	@git submodule update --init --quiet $(SUBMODULE_UPDATE_FLAGS) -- $(@D)
	@touch $@

# Git of the tree itself, never of an enclosing repository.
# safe.directory passed to ignore ownership changes when mounted in a container
tree_git = $(if $(wildcard $(1)/.git),$(shell git -c safe.directory='*' -C $(1) $(2) 2>/dev/null))

# $(call git_epoch,DIR): DIR's last commit time in seconds
git_epoch = $(or $(call tree_git,$(1),log -1 --format=%ct),$(error git_epoch: $(1) is not a git checkout))

# $(call git_rev,DIR): DIR's HEAD reflog, can be used a prerequisite to rebuild independent content
git_rev = $(wildcard $(addsuffix /logs/HEAD,$(call tree_git,$(1),rev-parse --absolute-git-dir)))

endif # ifeq "$(origin submodule_inc_mk)" "undefined"
