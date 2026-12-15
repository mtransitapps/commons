#!/bin/bash
SCRIPT_DIR="$(dirname "$0")";
ROOT_DIR=$(cd "${SCRIPT_DIR}/../.." && pwd);

source "${ROOT_DIR}/commons/sh/commons.sh"

echo ">> Selecting archive GTFS..."

# service can start yesterday and finish today
if date -d "yesterday" +%Y%m%d >/dev/null 2>&1; then
  YESTERDAY=$(date -d "yesterday" +%Y%m%d)
else
  YESTERDAY=$(date -v-1d +%Y%m%d)
fi
echo "> Yesterday: '$YESTERDAY'";

AGENCY_PARSER_DIR="${ROOT_DIR}/agency-parser";

function hydrateArchiveFromLfs() {
  local ARCHIVE=$1;
  if head -c 200 "$ARCHIVE" | grep -aFq "version https://git-lfs.github.com/spec/"; then
    local RELATIVE_ARCHIVE="${ARCHIVE#"$ROOT_DIR"/}";
    echo "- Loading archive '$RELATIVE_ARCHIVE' from LFS...";
    git -C "$ROOT_DIR" lfs pull --include="$RELATIVE_ARCHIVE";
    checkResult $?;
    echo "- Loading archive '$RELATIVE_ARCHIVE' from LFS... DONE";
  fi
  if head -c 200 "$ARCHIVE" | grep -aFq "version https://git-lfs.github.com/spec/"; then
    echo "> Archive '$ARCHIVE' is still an unresolved Git LFS pointer!";
    exit 1;
  fi
  unzip -tq "$ARCHIVE" > /dev/null;
  checkResult $?;
}

ARCHIVE_DIR="${AGENCY_PARSER_DIR}/archive";
echo "- archive dir: '$ARCHIVE_DIR'";

mkdir -p "$ARCHIVE_DIR";

CURRENT_ARCHIVE="";
CURRENT_ARCHIVE_START_DATE="";
CURRENT_ARCHIVE_END_DATE="";
NEXT_ARCHIVE="";
NEXT_ARCHIVE_START_DATE="";
NEXT_ARCHIVE_END_DATE="";

mapfile -t ARCHIVES < <(find "$ARCHIVE_DIR" -name "*.zip" -type f | sort);
ARCHIVES_COUNT=${#ARCHIVES[@]};
if [[ "$ARCHIVES_COUNT" -gt 0 ]]; then
  for ARCHIVE in "${ARCHIVES[@]}" ; do
    echo "--------------------"
    echo "- archive: $ARCHIVE";
    ARCHIVE_BASENAME=$(basename "$ARCHIVE");
    ARCHIVE_BASENAME_NO_EXT="${ARCHIVE_BASENAME%.*}";
    ARCHIVE_BASENAME_NO_EXT_PARTS=(${ARCHIVE_BASENAME_NO_EXT//-/ });
    ARCHIVE_START_DATE=${ARCHIVE_BASENAME_NO_EXT_PARTS[0]};
    ARCHIVE_END_DATE=${ARCHIVE_BASENAME_NO_EXT_PARTS[1]};
    echo "- archive start date: '$ARCHIVE_START_DATE'";
    echo "- archive end date: '$ARCHIVE_END_DATE'";
    if [[ "$ARCHIVE_END_DATE" -le "$YESTERDAY" && "$ARCHIVE_END_DATE" -gt "$CURRENT_ARCHIVE_END_DATE" ]]; then
      echo "- archive is entirely in the past & older than previous one > KEEP as CURRENT";
      CURRENT_ARCHIVE="$ARCHIVE";
      CURRENT_ARCHIVE_START_DATE=$ARCHIVE_START_DATE;
      CURRENT_ARCHIVE_END_DATE=$ARCHIVE_END_DATE;
    elif [[ "$ARCHIVE_START_DATE" -le "$YESTERDAY" && "$ARCHIVE_END_DATE" -gt "$YESTERDAY" ]]; then
      if [[ "$ARCHIVE_END_DATE" -gt "$CURRENT_ARCHIVE_END_DATE" ]]; then
        echo "- archive starts before $YESTERDAY and ends after > KEEP as CURRENT";
        CURRENT_ARCHIVE="$ARCHIVE";
        CURRENT_ARCHIVE_START_DATE=$ARCHIVE_START_DATE;
        CURRENT_ARCHIVE_END_DATE=$ARCHIVE_END_DATE;
      else
        echo "- archive starts before $YESTERDAY and ends after > IGNORE (ends sooner than current: '$ARCHIVE_END_DATE' before '$CURRENT_ARCHIVE_END_DATE')";
      fi
    elif [[ "$ARCHIVE_START_DATE" -gt "$YESTERDAY" ]]; then
      echo "- archive is in the future";
      if [[ -z "$CURRENT_ARCHIVE" ]]; then
        echo "- archive is in the future but no current archive found > KEEP as CURRENT";
        CURRENT_ARCHIVE="$ARCHIVE";
        CURRENT_ARCHIVE_START_DATE=$ARCHIVE_START_DATE;
        CURRENT_ARCHIVE_END_DATE=$ARCHIVE_END_DATE;
      elif [[ -z "$NEXT_ARCHIVE_START_DATE" || "$ARCHIVE_START_DATE" -lt "$NEXT_ARCHIVE_START_DATE" ]]; then
        echo "- archive is newer than previous next one > KEEP as NEXT";
        NEXT_ARCHIVE="$ARCHIVE";
        NEXT_ARCHIVE_START_DATE=$ARCHIVE_START_DATE;
        NEXT_ARCHIVE_END_DATE=$ARCHIVE_END_DATE;
      else
        echo "- 1st future archive > KEEP as NEXT";
        NEXT_ARCHIVE="$ARCHIVE";
        NEXT_ARCHIVE_START_DATE=$ARCHIVE_START_DATE;
        NEXT_ARCHIVE_END_DATE=$ARCHIVE_END_DATE;
      fi
    else
      echo "- TODO handle this case?";
      # TODO ? exit 1;
    fi
    echo "--------------------"
  done
fi

GTFS_FILE="${AGENCY_PARSER_DIR}/input/gtfs.zip";
GTFS_NEXT_FILE="${AGENCY_PARSER_DIR}/input/gtfs_next.zip";

mkdir -p ${AGENCY_PARSER_DIR}/input;
ls -l ${AGENCY_PARSER_DIR}/input/;

if [[ -n "$CURRENT_ARCHIVE" ]]; then
  echo ">> Using current archive...";
  echo "- Archive: '$CURRENT_ARCHIVE'.";
  CURRENT_FILE_SIZE=$(stat -c %s "$CURRENT_ARCHIVE");
  echo "- Archive size: $CURRENT_FILE_SIZE";
  hydrateArchiveFromLfs "$CURRENT_ARCHIVE";
  echo "- Copying '$CURRENT_ARCHIVE' to '$GTFS_FILE'...";
  cp "$CURRENT_ARCHIVE" "$GTFS_FILE";
  checkResult $?;
  echo "- Copying '$CURRENT_ARCHIVE' to '$GTFS_FILE'... DONE";
  echo ">> Using current archive... DONE";
else
  echo ">> Removing current archive...";
  rm "$GTFS_FILE";
  echo ">> Removing current archive... DONE";
fi

if [[ -n "$NEXT_ARCHIVE" ]]; then
  echo ">> Using next archive...";
  echo "- Archive: '$NEXT_ARCHIVE'.";
  NEXT_ARCHIVE_SIZE=$(stat -c %s "$NEXT_ARCHIVE");
  echo "- Archive size: $NEXT_ARCHIVE_SIZE";
  hydrateArchiveFromLfs "$NEXT_ARCHIVE";
  echo "- Copying '$NEXT_ARCHIVE' to '$GTFS_NEXT_FILE'...";
  cp "$NEXT_ARCHIVE" "$GTFS_NEXT_FILE";
  checkResult $?;
  echo "- Copying '$NEXT_ARCHIVE' to '$GTFS_NEXT_FILE'... DONE";
  echo ">> Using next archive... DONE";
else
  echo ">> Removing next archive...";
  rm "$GTFS_NEXT_FILE";
  echo ">> Removing next archive... DONE";
fi

ls -l ${AGENCY_PARSER_DIR}/input/;

echo ">> Selecting archive GTFS... DONE"
