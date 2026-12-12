#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
swiftc -swift-version 5 -D MENU_TEST Sources/*.swift Tests/MenuTests.swift -o .build/MenuTests
.build/MenuTests
node Tests/config.test.js
