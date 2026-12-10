SHELL := bash
.ONESHELL:
.SHELLFLAGS := -euc
.DELETE_ON_ERROR:
MAKEFLAGS += --warn-undefined-variables
MAKEFLAGS += --no-builtin-rules

## General Rules

all: build
.PHONY: all

# or go run main.go
run:
	go run .
.PHONY: run

build:
	go build .
.PHONY: build

# cross-compile
# GOOS=windows GOARCH=amd64 go build -o app.exe .

# go test -v -run TestName ./pkg/...
test:
	go test ./
.PHONY: test

check: format-check vet
.PHONY: check

format:
	gofmt -w .
.PHONY: format

format-check:
	@test -z "$$(gofmt -l .)" || (echo "Run gofmt" && exit 1)
.PHONY: format-check

vet:
	go vet .
.PHONY: vet
