#!/usr/bin/env bash
# Reset saved Alice/Bob session IDs for a clean recording retake.
# Keeps the enterprise kind cluster and port-forwards running (use 'make down' for full teardown).
set -euo pipefail
source "$(dirname "$0")/env.sh"

rm -f "${OUT_DIR}/context-alice" "${OUT_DIR}/context-bob"
echo "Cleared saved Alice and Bob session IDs in ${OUT_DIR}."
echo "Cluster ${CLUSTER_NAME} and port-forwards were left running."
