# sibuild: Docker compatible tooling
#
#   1. $(BUILD_DIR)/%/Dockerfile.docker-image
#      Pattern rule that builds Dockerfile into a container image and
#      writes a stamped image based on the local image's content id.
#   2. docker_run
#      macro that runs a command inside a pre-built image while preserving
#      project layout.
#
# Example:
#   ```
#   include $(SIBUILD_DIR)/docker.inc.mk
#   $(BUILD_DIR)/app/Dockerfile.docker-image: DOCKER_IMAGE_NAME = app_docker_image
#   $(BUILD_DIR)/app/Dockerfile.docker-image: DOCKER_BUILD_OPTS = --build-arg VER=1.0 --platform linux/amd64
#
#   in-docker: | $(BUILD_DIR)/app/Dockerfile.docker-image
#           $(call docker_run,app_docker_image,make -C app,)
#   ```
# It is recommended to invoke `make` inside docker rather than specific commands,
# since it is easy to run shell command in a recipe on the host by mistake, triggering subtle bugs.
#
# Note on nested Docker:
# To call docker_run *inside* a docker image, it is recommended to use Docker-Outside-of-Docker.
# The pattern is tool dependent and for now is left to the caller:
# Example for Docker desktop:
# ```
# $(call docker_run,app_different_docker_image,make -C dep,\
#	-v/var/run/docker.sock:/var/run/docker.sock \	# Mount the docker socket (e.g. podman.sock)
#	--group-add 0 \									# Grant permissions (check the actual group)
#	-e DOCKER_HOST=unix:///var/run/docker.sock)
# ```
# On top of the pattern above, the *parent* Dockerfile should package docker-cli

ifeq "$(origin docker_inc_mk)" "undefined"
docker_inc_mk := defined

ifndef SIBUILD_DIR
SIBUILD_DIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
endif

# The container CLI. Auto detect or override e.g. make DOCKER_CLI=podman
DOCKER_CLI_AUTO := $(firstword $(foreach c,docker podman nerdctl,$(shell command -v $(c) 2>/dev/null)))
DOCKER_CLI ?= $(or $(strip $(DOCKER_CLI_AUTO)),$(error no container CLI found. Set DOCKER_CLI e.g. docker/podman/nerdctl))

# Build an image from Dockerfile. Provide tag and optional build options per image.
$(BUILD_DIR)%Dockerfile.docker-image: DOCKER_BUILD_OPTS ?=
$(BUILD_DIR)%Dockerfile.docker-image: $(PROJ_DIR)%Dockerfile
	$(call log,DOCKER,$<)
	@$(MKDIR) $(dir $@)
	@$(DOCKER_CLI) build -t '$(DOCKER_IMAGE_NAME)' -f '$<' \
		--progress=quiet \
		$(DOCKER_BUILD_OPTS) \
		'$(dir $<)' >/dev/null
	@$(DOCKER_CLI) image inspect '$(DOCKER_IMAGE_NAME)' -f '{{.Id}}' > $@


# Trust git folder in Docker by default since Docker VirtioFS driver may report the bind-mount
# to be owned by root
# Set DOCKER_GIT_SAFE_DIRECTORY= to override
DOCKER_GIT_SAFE_DIRECTORY ?= *
docker_git_safe_env = $(if $(strip $(DOCKER_GIT_SAFE_DIRECTORY)),\
    -e GIT_CONFIG_COUNT=1 \
    -e GIT_CONFIG_KEY_0=safe.directory \
    -e 'GIT_CONFIG_VALUE_0=$(DOCKER_GIT_SAFE_DIRECTORY)')

# Helper to literalize a comma (,) when passing into docker_run below
comma ?= ,

# Run a command in a pre-built docker image, aligning with DOCKER_IMAGE_NAME provided for build.
# Set timezone to the host's via TZ=
# $(call container_run,<image>,<command>[,<extra-run-args>])
# # Note: `$(call ...)` arguments are comma-separated. If an image name, command,
# or extra run argument must contain a literal comma, define it in a variable
# first or use a `comma := ,` helper and use it as $(comma).
define docker_run
$(DOCKER_CLI) run --rm --pull=missing \
       --mount type=bind,src=/etc/localtime,dst=/etc/host-localtime,readonly \
       -e TZ=/etc/host-localtime \
       --mount type=bind,src=$(PROJ_DIR),dst=$(PROJ_DIR) \
	$(docker_git_safe_env) \
    $(3) \
    -w $(CURDIR) \
    -u $(shell id -u):$(shell id -g) \
    '$(1)' \
    $(2)
endef

endif # ifeq "$(origin docker_inc_mk)" "undefined"

