#!/usr/bin/env bash
# .claude/hooks/lib/project-roots.sh — source this; don't run it. bash 3.2-safe.
# Project-specific (not from the component notes): where the Java and TypeScript projects live
# in this monorepo. The hook scripts that run builds read these instead of assuming the repo root.
BACKEND_DIR="backend"
FRONTEND_DIR="frontend"
