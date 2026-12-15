#!/bin/bash
SCRIPT_DIR="$(dirname "$0")";
ROOT_DIR=$(cd "${SCRIPT_DIR}/../.." && pwd);

source "${ROOT_DIR}/commons/sh/commons.sh"

DATA_DIR="${ROOT_DIR}/data/next";
if [[ -d "${DATA_DIR}" ]] || [[ -n "$(git -C "${ROOT_DIR}" ls-files -- "data/next")" ]]; then
	git -C "${ROOT_DIR}" add -v -A "data/next";
	checkResult $?;
fi
