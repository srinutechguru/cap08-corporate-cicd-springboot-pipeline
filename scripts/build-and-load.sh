#!/usr/bin/env bash
set -euo pipefail

TAG="${1:-v1.0.0}"
CLUSTER="${KIND_CLUSTER:-cka}"
IMAGE="srinutechguru/cap08-corporate-cicd:${TAG}"

echo "[1/2] Building ${IMAGE}..."
docker build -t "${IMAGE}" -t "srinutechguru/cap08-corporate-cicd:latest" ./app

echo "[2/2] Loading image into KinD cluster '${CLUSTER}'..."
kind load docker-image "${IMAGE}" --name "${CLUSTER}"
kind load docker-image "srinutechguru/cap08-corporate-cicd:latest" --name "${CLUSTER}"

echo "[OK] Built and loaded ${IMAGE} into KinD cluster '${CLUSTER}'."
