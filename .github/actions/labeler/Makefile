IMAGE := ghcr.io/ponylang/github-labeler
NIGHTLY_IMAGE := ghcr.io/ponylang/nightly/github-labeler
tag ?= $(shell cat VERSION)
DOCKER_BUILD_ARGS ?=
PONYC_FLAGS := -Dlibressl --static
RELEASE_DIR := build/release
LINUX_ARCHIVE := $(RELEASE_DIR)/github-labeler-x86-64-unknown-linux.tar.gz

ifeq ($(shell uname -m),x86_64)
PONYC_FLAGS += --cpu x86-64
endif

all: build

build:
	docker build --pull $(DOCKER_BUILD_ARGS) -t "$(IMAGE):$(tag)" .

test-image:
	docker build --pull $(DOCKER_BUILD_ARGS) --target test .

package-linux: build
	test "$$(docker image inspect --format '{{ .Os }}/{{ .Architecture }}' "$(IMAGE):$(tag)")" = linux/amd64
	mkdir -p "$(RELEASE_DIR)/$(tag)/LICENSES"
	container=$$(docker create "$(IMAGE):$(tag)") && \
	  trap 'docker rm "$$container" >/dev/null' EXIT && \
	  docker cp "$$container:/usr/local/bin/labeler" "$(RELEASE_DIR)/$(tag)/labeler"
	headers=$$(readelf -l "$(RELEASE_DIR)/$(tag)/labeler") && \
	  ! printf '%s\n' "$$headers" | grep -q 'INTERP'
	"$(RELEASE_DIR)/$(tag)/labeler" --ponyhelp >/dev/null
	cp LICENSE "$(RELEASE_DIR)/$(tag)/LICENSE"
	cp -R LICENSES/. "$(RELEASE_DIR)/$(tag)/LICENSES/"
	tar -C "$(RELEASE_DIR)" -czf "$(LINUX_ARCHIVE)" "$(tag)/labeler" "$(tag)/LICENSE" "$(tag)/LICENSES"
	digest=$$(sha512sum "$(LINUX_ARCHIVE)") && \
	  printf '%s\n' "$${digest%% *}" > "$(LINUX_ARCHIVE).sha512"

push: build
	docker tag "$(IMAGE):$(tag)" "$(IMAGE):latest"
	docker push "$(IMAGE):$(tag)"
	docker push "$(IMAGE):latest"

push-nightly: nightly_tag := $(shell date -u +%Y%m%d)
push-nightly:
	$(MAKE) build IMAGE="$(NIGHTLY_IMAGE)" tag="$(nightly_tag)"
	docker push "$(NIGHTLY_IMAGE):$(nightly_tag)"

binary:
	corral run -- ponyc $(PONYC_FLAGS) -o build labeler

test:
	corral fetch
	corral run -- ponyc --debug $(PONYC_FLAGS) -Dlabeler_tests -o build/test labeler
	build/test/labeler --sequential

lint:
	corral fetch
	corral run -- pony-lint labeler

.PHONY: all build push push-nightly binary test lint test-image package-linux
