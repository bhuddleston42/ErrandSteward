#!/usr/bin/env bash
set -euo pipefail
lua5.1 tests/errands.lua .
lua5.1 tests/errands.lua . burst
