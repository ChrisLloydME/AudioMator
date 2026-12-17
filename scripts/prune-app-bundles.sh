#!/usr/bin/env bash

set -euo pipefail

DRY_RUN=0
for arg in "$@"; do
  case "${arg}" in
    --dry-run)
      DRY_RUN=1
      ;;
    -h|--help)
      echo "Usage: $(basename "$0") [--dry-run]"
      echo "Removes non-canonical .deriveddata* directories and stale .app bundles"
      echo "under disposable build roots while preserving canonical Debug/Release"
      echo "AudioMator.app bundles and all .xcarchive contents."
      exit 0
      ;;
    *)
      echo "Unknown argument: ${arg}" >&2
      exit 2
      ;;
  esac
done

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KEEP_DERIVED_DATA="${ROOT_DIR}/.deriveddata-codex"
KEEP_DEBUG_APP="${ROOT_DIR}/.deriveddata-codex/Build/Products/Debug/AudioMator.app"
KEEP_RELEASE_APP="${ROOT_DIR}/.deriveddata-codex/Build/Products/Release/AudioMator.app"

TARGETS=()

while IFS= read -r derived_data_path; do
  if [[ -z "${derived_data_path}" || "${derived_data_path}" == "${KEEP_DERIVED_DATA}" ]]; then
    continue
  fi
  if ! archive_path="$(find "${derived_data_path}" -iname '*.xcarchive' -print -quit)"; then
    echo "Preserving ${derived_data_path}: could not check for archives."
    continue
  fi
  if [[ -n "${archive_path}" ]]; then
    echo "Preserving ${derived_data_path}: contains archive ${archive_path}"
    continue
  fi
  TARGETS+=("${derived_data_path}")
done < <(find "${ROOT_DIR}" -maxdepth 1 -name '.deriveddata*' -type d -prune | sort)

DISPOSABLE_APP_ROOTS=(
  "${KEEP_DERIVED_DATA}/Build/Products"
  "${ROOT_DIR}/build"
  "${ROOT_DIR}/.tmp"
)

for search_root in "${DISPOSABLE_APP_ROOTS[@]}"; do
  if [[ ! -d "${search_root}" ]]; then
    continue
  fi

  while IFS= read -r app_path; do
    if [[ -z "${app_path}" || "${app_path}" == "${KEEP_DEBUG_APP}" || "${app_path}" == "${KEEP_RELEASE_APP}" ]]; then
      continue
    fi
    TARGETS+=("${app_path}")
  done < <(
    find "${search_root}" \
      \( -name '*.xcarchive' -type d -prune \) \
      -o \( -name '*.app' -type d -print -prune \) | sort
  )
done

if [[ "${#TARGETS[@]}" -eq 0 ]]; then
  echo "Nothing to prune."
  exit 0
fi

if [[ "${DRY_RUN}" -eq 1 ]]; then
  echo "Dry run — would remove:"
  for target in "${TARGETS[@]}"; do
    echo "  ${target}"
  done
  exit 0
fi

echo "Removing:"
for target in "${TARGETS[@]}"; do
  echo "  ${target}"
  rm -rf "${target}"
done
