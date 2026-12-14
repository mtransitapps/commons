#!/bin/bash
SCRIPT_DIR="$(dirname "$0")";
ROOT_DIR=$(cd "${SCRIPT_DIR}/../.." && pwd);

source "${ROOT_DIR}/commons/sh/commons.sh"

DATA_DIR="${ROOT_DIR}/data/current";
if [[ ! -d "${DATA_DIR}" ]]; then
	exit 0;
fi

git -C "${ROOT_DIR}" add -v -A "data/current";
checkResult $?;

LEGACY_DELETIONS=$(git -C "${ROOT_DIR}" ls-files --deleted -- "app-android/data/res-current/raw/current_gtfs_*");
if [[ -n "${LEGACY_DELETIONS}" ]]; then
	git -C "${ROOT_DIR}" add -v -u -- "app-android/data/res-current/raw/current_gtfs_*";
	checkResult $?;
fi
