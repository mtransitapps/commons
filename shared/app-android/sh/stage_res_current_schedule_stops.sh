#!/bin/bash
SCRIPT_DIR="$(dirname "$0")";
ROOT_DIR=$(cd "${SCRIPT_DIR}/../.." && pwd);

source "${ROOT_DIR}/commons/sh/commons.sh"

DATA_DIR="${ROOT_DIR}/app-android/data/res-current/raw";
if [[ ! -d "${DATA_DIR}" ]]; then
	exit 0;
fi

git -C "${ROOT_DIR}" add -v -A "app-android/data/res-current/raw";
checkResult $?;
