set windows-shell := ["powershell.exe", "-NoLogo", "-NoProfile", "-Command"]

default:
    @just --list

setup:
    ./scripts/setup.ps1

build:
    ./scripts/dev.ps1 build

run:
    ./scripts/dev.ps1 run

watch:
    ./scripts/dev.ps1 watch

test:
    ./scripts/dev.ps1 test

package:
    ./scripts/dev.ps1 package
