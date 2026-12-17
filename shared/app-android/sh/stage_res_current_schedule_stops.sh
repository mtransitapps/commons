#!/bin/bash
SCRIPT_DIR="$(dirname "$0")";
ROOT_DIR=$(cd "${SCRIPT_DIR}/../.." && pwd);

source "${ROOT_DIR}/commons/sh/commons.sh"

DATA_DIR="${ROOT_DIR}/data/current";
if [[ -d "${DATA_DIR}" ]] || [[ -n "$(git -C "${ROOT_DIR}" ls-files -- "data/current")" ]]; then
	git -C "${ROOT_DIR}" add -v -A "data/current";
	checkResult $?;
fi
