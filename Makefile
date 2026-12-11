FYLR_BUILD_PLUGIN ?= go run github.com/programmfabrik/fylr-build-plugin@latest
RELEASE_FLAGS = $(if $(RELEASE_TAG),-release "$(RELEASE_TAG)")

all: build

build:
	$(FYLR_BUILD_PLUGIN) build $(RELEASE_FLAGS)

zip:
	$(FYLR_BUILD_PLUGIN) zip $(RELEASE_FLAGS)

seal:
	$(FYLR_BUILD_PLUGIN) seal $(RELEASE_FLAGS)

check:
	$(FYLR_BUILD_PLUGIN) check

clean:
	$(FYLR_BUILD_PLUGIN) clean

.PHONY: all build zip seal check clean
