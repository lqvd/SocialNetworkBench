#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

IMAGE="${FAASM_CPP_IMAGE:-ghcr.io/lqvd/faasm/cpp-sysroot-pb:0.8.0}"

docker run --rm -it \
    --name faasm-social-dev \
    --user "$(id -u):$(id -g)" \
    -v "${ROOT_DIR}:/work" \
    -w /work \
    -e CPP_DOCKER=on \
    -e CMAKE_BUILD_PARALLEL_LEVEL="$(nproc 2>/dev/null || sysctl -n hw.ncpu)" \
    "${IMAGE}" \
    bash -lc '
        export PATH="/code/cpp/build/bin:/code/cpp/venv/bin:$PATH"
        if [ -f /code/cpp/bin/workon.sh ]; then
            source /code/cpp/bin/workon.sh
        fi
        exec bash
    '