#!/bin/bash
SCRIPT_DIR="$(dirname "$0")";
ROOT_DIR=$(cd "${SCRIPT_DIR}/../.." && pwd);

source "${ROOT_DIR}/commons/sh/commons.sh"

function resetDirectory() {
  local DIR=$1;
  if [[ -z $DIR ]]; then
    echo "> Reset schedule changes... ERROR: Missing directory!";
    exit 1;
  fi
  if [[ -d $DIR ]]; then
    echo "> Reset schedule changes... '$DIR'";
    # git restore --source=HEAD --staged --worktree -- $DIR;
    git checkout -- $DIR;
    # checkResult $?; # expected (files not known to git)
    git clean -fd -- $DIR;
    checkResult $?;
    echo "> Reset schedule changes... '$DIR' DONE";
  fi
}

function resetGtfsData() {
  local DIR=$1;
  local PREFIX=$2;
  local PATHSPEC="${DIR}/${PREFIX}*";
  if [[ -n "$(git -C "${ROOT_DIR}" ls-files "${PATHSPEC}")" ]]; then
    git -C "${ROOT_DIR}" checkout -- "${PATHSPEC}";
    checkResult $?;
  fi
  git -C "${ROOT_DIR}" clean -fd -- "${PATHSPEC}";
  checkResult $?;
}

echo "> Reset schedule changes...";
APP_ANDROID_MAIN="${ROOT_DIR}/app-android/src/main";
resetDirectory "$APP_ANDROID_MAIN/res/";
checkResult $?;
resetDirectory "$APP_ANDROID_MAIN/res-current/";
checkResult $?;
resetDirectory "$APP_ANDROID_MAIN/res-next/";
checkResult $?;
resetDirectory "$APP_ANDROID_MAIN/play/";
checkResult $?;
resetGtfsData "data/current" "gtfs_";
resetGtfsData "data/next" "gtfs_";
resetGtfsData "app-android/data/res-current/raw" "current_gtfs_";
resetGtfsData "app-android/data/res-next/raw" "next_gtfs_";
echo "> Reset schedule changes... DONE";
