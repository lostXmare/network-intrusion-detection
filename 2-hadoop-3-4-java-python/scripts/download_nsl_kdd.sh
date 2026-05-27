#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

mkdir -p data

TRAIN_URLS=(
    "https://raw.githubusercontent.com/defcom17/NSL_KDD/master/KDDTrain%2B.txt"
    "https://raw.githubusercontent.com/jmnwong/NSL-KDD-Dataset/master/KDDTrain%2B.txt"
)

TEST_URLS=(
    "https://raw.githubusercontent.com/defcom17/NSL_KDD/master/KDDTest%2B.txt"
    "https://raw.githubusercontent.com/jmnwong/NSL-KDD-Dataset/master/KDDTest%2B.txt"
)

download_first_available() {
    local output_file="$1"
    shift

    if [ -f "$output_file" ]; then
        echo "$output_file already exists. Skip download."
        return 0
    fi

    for url in "$@"; do
        echo "Downloading: $url"
        if wget -O "$output_file.tmp" "$url"; then
            mv "$output_file.tmp" "$output_file"
            echo "Saved: $output_file"
            return 0
        fi
    done

    rm -f "$output_file.tmp"
    echo "Download failed: $output_file"
    return 1
}

download_first_available "data/KDDTrain+.txt" "${TRAIN_URLS[@]}"
download_first_available "data/KDDTest+.txt" "${TEST_URLS[@]}"

echo "NSL-KDD dataset download finished."
