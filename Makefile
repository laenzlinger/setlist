.PHONY: help clean build run test
.DEFAULT_GOAL := help

DOCKER_IMAGE = ghcr.io/laenzlinger/setlist

RUN ?= docker run --rm --user "$(shell id -u)":"$(shell id -g)" -v $(shell pwd)/test/Repertoire:/repertoire $(DOCKER_IMAGE)

build: ## build the binary
	mise exec -- go build -o setlist main.go

run: ## run the application
	mise exec -- go run main.go

install: ## run the application
	mise exec -- go install main.go

generate: ## generate code
	mise exec -- go generate ./...

test: ## run tests
	mise exec -- go test ./...

test-integration: clean docker-build ## run integration tests
	$(RUN) clean
	$(RUN) generate sheet --all
	$(RUN) generate sheet
	$(RUN) generate list --landscape --font-size 40px
	$(RUN) generate suisa "Grand Ole Opry"
	ls -lartR test/Repertoire/out

test-all: lint test test-integration

lint: ## lint source code
	mise exec -- golangci-lint run

clean: ## clean all output files
	rm -f setlist
	rm -rf dist
	mise exec -- go clean -testcache

docker-build: build ## build the docker image (native arch)
	@mkdir -p linux/$(shell mise exec -- go env GOARCH)
	@cp setlist linux/$(shell mise exec -- go env GOARCH)/setlist
	docker build --build-arg TARGETPLATFORM=linux/$(shell mise exec -- go env GOARCH) -t $(DOCKER_IMAGE):latest .
	@rm -rf linux

docker-build-multiarch: ## build multi-arch docker image via goreleaser snapshot
	mise exec -- goreleaser release --snapshot --clean

help:
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}'
