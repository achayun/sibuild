# sibuild: initialize git submodules on demand.
ifeq "$(origin submodule_inc_mk)" "undefined"
submodule_inc_mk := defined

# Pass optional flags using target variables e.g.
# $(DEP_DIR)/.git: SUBMODULE_UPDATE_FLAGS += --recursive
%/.git: $(shell git rev-parse --absolute-git-dir)/index
	$(call log,GIT,$(@D))
	@git submodule update --init --quiet $(SUBMODULE_UPDATE_FLAGS) -- $(@D)
	@touch $@

endif # ifeq "$(origin submodule_inc_mk)" "undefined"
