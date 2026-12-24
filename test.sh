#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"
dotnet tool restore
exec dotnet pwsh -NoProfile -File ./build.ps1 -Test "$@"
