#!/bin/bash
SCRIPT_DIR="$(dirname "$0")";
ROOT_DIR=$(cd "${SCRIPT_DIR}/../../../../../../../.." && pwd);

source "${ROOT_DIR}/commons/sh/commons.sh";
source "${ROOT_DIR}/commons/sh/feature_flags.sh";

setGitProjectName;

setIsCI;

echo ">> Generating full-description.txt...";

APP_ANDROID_DIR="${ROOT_DIR}/app-android";
SRC_DIR="${APP_ANDROID_DIR}/src";
MAIN_DIR="${SRC_DIR}/main";
PLAY_DIR="${MAIN_DIR}/play";
LISTINGS_DIR="${PLAY_DIR}/listings";
EN_US_DIR="${LISTINGS_DIR}/en-US";
FULL_DESCRIPTION_FILE="${EN_US_DIR}/full-description.txt";
mkdir -p "${EN_US_DIR}";
checkResult $?;
if [ -f "${FULL_DESCRIPTION_FILE}" ]; then
  echo ">> File '$FULL_DESCRIPTION_FILE' already exist."; # compat with existing full-description.txt
  exit 0; # compat w/ manually created file
fi

rm -f "${FULL_DESCRIPTION_FILE}";
checkResult $?;
touch "${FULL_DESCRIPTION_FILE}";
checkResult $?;

CONFIG_DIR="${ROOT_DIR}/config";
if [ ! -d "$CONFIG_DIR" ]; then
    echo "$CONFIG_DIR doesn't exist!";
    exit 1;
fi

AGENCY_NAME_FILE="${CONFIG_DIR}/agency_name";
if [ ! -f "$AGENCY_NAME_FILE" ]; then
    echo "$AGENCY_NAME_FILE doesn't exist!";
    exit 1;
fi

AGENCY_NAME_SHORT=$(head -n 1 $AGENCY_NAME_FILE);
if [ -z "$AGENCY_NAME_SHORT" ]; then
    echo "AGENCY_NAME_SHORT is empty!";
    exit 1;
fi

AGENCY_NAME_LONG=$(tail -n 1 $AGENCY_NAME_FILE);
if [ -z "$AGENCY_NAME_LONG" ]; then
    echo "AGENCY_NAME_LONG is empty!";
    exit 1;
fi

AGENCY_LOCATION_SHORT="" # optional
AGENCY_LOCATION_FILE="${CONFIG_DIR}/agency_location";
if [ -f "$AGENCY_LOCATION_FILE" ]; then
    AGENCY_LOCATION_SHORT=$(head -n 1 $AGENCY_LOCATION_FILE);
    if [ -z "$AGENCY_LOCATION_SHORT" ]; then
        echo "AGENCY_LOCATION_SHORT is empty!";
        exit 1;
    fi
fi

AGENCY_LABEL=$AGENCY_NAME_LONG;

PARENT_AGENCY_NAME_SHORT="";
PARENT_AGENCY_NAME_LONG="";
PARENT_AGENCY_NAME_FILE="$CONFIG_DIR/parent_agency_name";
if [ -f "$PARENT_AGENCY_NAME_FILE" ]; then
    PARENT_AGENCY_NAME_SHORT=$(head -n 1 $PARENT_AGENCY_NAME_FILE);
    PARENT_AGENCY_NAME_LONG=$(tail -n 1 $PARENT_AGENCY_NAME_FILE);
    if [[ -n "$PARENT_AGENCY_NAME_SHORT" && -n "$PARENT_AGENCY_NAME_LONG" && "$AGENCY_LABEL" != *"$PARENT_AGENCY_NAME_SHORT"* && "$AGENCY_LABEL" != *"$PARENT_AGENCY_NAME_LONG"* ]]; then
        AGENCY_LABEL="$AGENCY_LABEL ($PARENT_AGENCY_NAME_SHORT)";
    fi
fi

if [[ -n "$AGENCY_LOCATION_SHORT" && "$AGENCY_LABEL" != *"$AGENCY_LOCATION_SHORT"* ]]; then
  AGENCY_LABEL="$AGENCY_LOCATION_SHORT $AGENCY_LABEL";
fi

GIT_OWNER="mtransitapps"; #TODO extract from GIT_REMOTE_URL=$(git config --get remote.origin.url); # 'git@github.com:owner/repo.git' or 'https://github.com/owner/repo'.
CONTACT_WEBSITE_URL="https://github.com/$GIT_OWNER/$PROJECT_NAME";

SOURCE_URL="";
SOURCE_URL_FILE="${CONFIG_DIR}/source_url";
if [ -f "$SOURCE_URL_FILE" ]; then
  SOURCE_URL=$(head -n 1 $SOURCE_URL_FILE);
  if [ -z "$SOURCE_URL" ]; then
    echo "SOURCE_URL is empty!";
    exit 1;
  fi
fi

LICENSE_NAME="";
LICENSE_NAME_FILE="${CONFIG_DIR}/license_name";
if [ -f "$LICENSE_NAME_FILE" ]; then
  LICENSE_NAME=$(head -n 1 $LICENSE_NAME_FILE);
fi

LICENSE_URL="";
LICENSE_URL_FILE="${CONFIG_DIR}/license_url";
if [ -f "$LICENSE_URL_FILE" ]; then
  LICENSE_URL=$(head -n 1 $LICENSE_URL_FILE);
fi

SOURCE_NAME_FILE="${CONFIG_DIR}/source_name"; #optional
if [ -f "$SOURCE_NAME_FILE" ]; then
  SOURCE_NAME=$(head -n 1 $SOURCE_NAME_FILE);
fi

AGENCY_OWNER_FILE="${CONFIG_DIR}/agency_owner"; #optional
if [ -f "$AGENCY_OWNER_FILE" ]; then
  AGENCY_OWNER_LONG=$(tail -n 1 $AGENCY_OWNER_FILE);
fi

CITIES_FILE="${CONFIG_DIR}/cities";
if [ ! -f "$CITIES_FILE" ]; then
    echo "$CITIES_FILE doesn't exist!";
    exit 1;
fi
CITIES_LABEL=$(head -n 1 $CITIES_FILE);
if [ -z "$CITIES_LABEL" ]; then
    echo "CITIES_LABEL is empty in '$CITIES_FILE'!";
    exit 1;
fi

STATE_LABEL_LONG=""; # optional
STATE_FILE="${CONFIG_DIR}/state";
if [ -f "$STATE_FILE" ]; then
    STATE_LABEL_LONG=$(tail -n 1 $STATE_FILE);
fi

COUNTRY_CODE=$(echo "$PROJECT_NAME" | cut -d- -f1);
if [ "$COUNTRY_CODE" = "ca" ]; then
    COUNTRY_LABEL="Canada";
elif [ "$COUNTRY_CODE" = "us" ]; then
    COUNTRY_LABEL="United States";
elif [ "$COUNTRY_CODE" = "fr" ]; then
    COUNTRY_LABEL="France";
else
  echo "Unexpected country code '$COUNTRY_CODE'!"
  exit 1 # error
fi

LOCATION_LABEL="$CITIES_LABEL in";
if [ -n "$STATE_LABEL_LONG" ]; then
    LOCATION_LABEL="$LOCATION_LABEL $STATE_LABEL_LONG,";
fi
LOCATION_LABEL="$LOCATION_LABEL $COUNTRY_LABEL";

SOURCE_PROVIDER="$SOURCE_NAME";
if [ -z "$SOURCE_PROVIDER" ]; then
  SOURCE_PROVIDER="$AGENCY_NAME_SHORT";
  if [ -n "$PARENT_AGENCY_NAME_SHORT" ]; then
    SOURCE_PROVIDER=$PARENT_AGENCY_NAME_SHORT;
  fi
fi

INDEX=1;
NOT_RELATED_WITH="";
if [ -n "$SOURCE_NAME" ]; then
  if [ "${INDEX}" -eq 1 ]; then
    NOT_RELATED_WITH="$SOURCE_NAME";
  else
    NOT_RELATED_WITH+=" or $SOURCE_NAME";
  fi
  ((INDEX++))
fi
if [ -n "$AGENCY_OWNER_LONG" ]; then
  if [ "${INDEX}" -eq 1 ]; then
    NOT_RELATED_WITH="$AGENCY_OWNER_LONG";
  else
    NOT_RELATED_WITH+=" or $AGENCY_OWNER_LONG";
  fi
  ((INDEX++))
fi
if [ -n "$AGENCY_NAME_LONG" ]; then
  if [ "${INDEX}" -eq 1 ]; then
    NOT_RELATED_WITH="$AGENCY_NAME_LONG";
  else
    NOT_RELATED_WITH+=" or $AGENCY_NAME_LONG";
  fi
  ((INDEX++))
fi
if [[ -n "$PARENT_AGENCY_NAME_LONG" && "$NOT_RELATED_WITH" != *"$PARENT_AGENCY_NAME_LONG"* ]]; then
  if [ "${INDEX}" -eq 1 ]; then
    NOT_RELATED_WITH="$PARENT_AGENCY_NAME_LONG";
  else
    NOT_RELATED_WITH+=" or $PARENT_AGENCY_NAME_LONG";
  fi
  ((INDEX++))
fi

requireCommand "xmllint" "libxml2-utils";
requireCommand "jq";

GTFS_CONFIG_DIR="${CONFIG_DIR}/gtfs";
RES_DIR="${MAIN_DIR}/res";
VALUES_DIR="${RES_DIR}/values";
GTFS_RDS_VALUES_GEN_FILE="${VALUES_DIR}/gtfs_rts_values_gen.xml"; # do not change to avoid breaking compat w/ old modules
BIKE_STATION_VALUES_FILE="${VALUES_DIR}/bike_station_values.xml";
AGENCY_JSON_FILE="${GTFS_CONFIG_DIR}/agency.json";
TYPE=-1;
EXT_TYPE=-1;
if [ -f $GTFS_RDS_VALUES_GEN_FILE ]; then
  # https://github.com/mtransitapps/parser/blob/master/src/main/java/org/mtransit/parser/gtfs/data/GRouteType.kt
  TYPE=$(xmllint --xpath "//resources/integer[@name='gtfs_rts_agency_type']/text()" "$GTFS_RDS_VALUES_GEN_FILE" 2>/dev/null || echo "-1")
  EXT_TYPE=$(xmllint --xpath "//resources/integer[@name='gtfs_rts_agency_extended_type']/text()" "$GTFS_RDS_VALUES_GEN_FILE" 2>/dev/null || echo "-1")
elif [ -f $AGENCY_JSON_FILE ]; then
  # https://github.com/mtransitapps/parser/blob/master/src/main/java/org/mtransit/parser/gtfs/data/GRouteType.kt
  TYPE=$(jq '.target_route_type_id // -1' "$AGENCY_JSON_FILE")
  EXT_TYPE=$(jq -r '.extended_target_route_type_id // -1' "$AGENCY_JSON_FILE")
elif [ -f $BIKE_STATION_VALUES_FILE ]; then
  TYPE=$(xmllint --xpath "//resources/integer[@name='bike_station_agency_type']/text()" "$BIKE_STATION_VALUES_FILE")
else
  echo "> No agency file! (rds:$GTFS_RDS_VALUES_GEN_FILE|json:$AGENCY_JSON_FILE|bike:$BIKE_STATION_VALUES_FILE)"
  exit 1 # error
fi
if [ -z "$TYPE" ] || [ "$TYPE" = "-1" ]; then
  echo " > No type found for agency!"
  exit 1 # error
fi
TYPE_LABEL="";
if [ "$TYPE" -eq 0 ]; then # LIGHT_RAIL
  if [ "$EXT_TYPE" -eq 900 ]; then # STREETCAR
    TYPE_LABEL="streetcars";
  else
    TYPE_LABEL="light rail"; # TODO?
  fi
elif [ "$TYPE" -eq 1 ]; then # SUBWAY
    TYPE_LABEL="subways";
elif [ "$TYPE" -eq 2 ]; then # TRAIN
    TYPE_LABEL="trains";
elif [ "$TYPE" -eq 3 ]; then # BUS
    TYPE_LABEL="buses";
elif [ "$TYPE" -eq 4 ]; then # FERRY
    TYPE_LABEL="ferries";
elif [ "$TYPE" -eq 6 ]; then # GONDOLA
    TYPE_LABEL="aerial lifts";
elif [ "$TYPE" -eq 100 ]; then # BIKE
    TYPE_LABEL="bike stations";
else
  echo "Unexpected agency type '$TYPE'!"
  exit 1 # error
fi

AGENCY_TYPE_FILE="${CONFIG_DIR}/agency_type";
if [ -f "$AGENCY_TYPE_FILE" ]; then
  AGENCY_TYPE_LONG=$(tail -n 1 "$AGENCY_TYPE_FILE");
  if [ -n "$AGENCY_TYPE_LONG" ]; then
    TYPE_LABEL="$AGENCY_TYPE_LONG";
  fi
fi

PROVIDES_LINE="This app provides the $TYPE_LABEL";

INFORMATION_LIST="";

if [ -f "$BIKE_STATION_VALUES_FILE" ]; then
  PROVIDES_LINE="${PROVIDES_LINE} availability";
  if [ -n "$INFORMATION_LIST" ]; then
    INFORMATION_LIST="${INFORMATION_LIST},";
  fi
  INFORMATION_LIST="${INFORMATION_LIST}availability";
fi
GTFS_RDS_VALUES_FILE="${VALUES_DIR}/gtfs_rts_values.xml"; # do not change to avoid breaking compat w/ old modules
if [ -f "$GTFS_RDS_VALUES_FILE" ]; then
  PROVIDES_LINE="${PROVIDES_LINE} schedule (accessible offline)";
  if [ -n "$INFORMATION_LIST" ]; then
    INFORMATION_LIST="${INFORMATION_LIST},";
  fi
  INFORMATION_LIST="${INFORMATION_LIST}schedule";
fi

PROVIDES_LINE_END="";

RSS_FILE="${VALUES_DIR}/rss_values.xml";
TWITTER_FILE="${VALUES_DIR}/twitter_values.xml";
YOUTUBE_FILE="${VALUES_DIR}/youtube_values.xml";
# INSTAGRAM_FILE="${VALUES_DIR}/instagram_values.xml"; # NOT WORKING
if [[ -f "${RSS_FILE}" || -f "${TWITTER_FILE}" || -f "${YOUTUBE_FILE}" ]]; then
  if [ -z "$PROVIDES_LINE_END" ]; then
    PROVIDES_LINE_END="${PROVIDES_LINE_END} and";
  else
    PROVIDES_LINE_END="${PROVIDES_LINE_END},";
  fi
  PROVIDES_LINE_END="${PROVIDES_LINE_END} news";
  NEWS_SOURCE_COUNT=0;
  if [[ -f "${RSS_FILE}" ]]; then
    FEEDS_LABEL=$(xmllint --xpath '//resources/string-array[@name="rss_feeds_label"]/item/text()' $RSS_FILE);
    checkResult $?;
    FEEDS_LABEL=$(echo "$FEEDS_LABEL" | sort -u);
    FEEDS_LABEL_ARRAY=(${FEEDS_LABEL//$'\n'/ });
    FEEDS_LABEL_ARRAY_LENGTH=(${#FEEDS_LABEL_ARRAY[@]});
    if [ "${NEWS_SOURCE_COUNT}" -eq 0 ]; then
      PROVIDES_LINE_END="${PROVIDES_LINE_END} from";
    fi
    if [ "${FEEDS_LABEL_ARRAY_LENGTH}" -gt 0 ]; then
      INDEX=1;
      for FEED_LABEL in "${FEEDS_LABEL_ARRAY[@]}"; do
        if [ "${INDEX}" -eq 1 ]; then
          PROVIDES_LINE_END="${PROVIDES_LINE_END}";
        elif [ "${INDEX}" -lt "${FEEDS_LABEL_ARRAY_LENGTH}" ]; then
          PROVIDES_LINE_END="${PROVIDES_LINE_END},";
        else
          PROVIDES_LINE_END="${PROVIDES_LINE_END} and";
        fi
        PROVIDES_LINE_END="${PROVIDES_LINE_END} $FEED_LABEL";
        ((INDEX++))
      done
    fi
     ((NEWS_SOURCE_COUNT++))
  fi
  if [[ -f "${TWITTER_FILE}" ]]; then
    SCREEN_NAMES=$(xmllint --xpath '//resources/string-array[@name="twitter_screen_names"]/item/text()' $TWITTER_FILE);
    checkResult $?;
    SCREEN_NAMES_ARRAY=(${SCREEN_NAMES//$'\n'/ });
    SCREEN_NAMES_ARRAY_LENGTH=(${#SCREEN_NAMES_ARRAY[@]});
    if [ "${NEWS_SOURCE_COUNT}" -eq 0 ]; then
      PROVIDES_LINE_END="${PROVIDES_LINE_END} from";
    else
      PROVIDES_LINE_END="${PROVIDES_LINE_END} as well as";
    fi
    if [ "${SCREEN_NAMES_ARRAY_LENGTH}" -gt 0 ]; then
      INDEX=1;
      for SCREEN_NAME in "${SCREEN_NAMES_ARRAY[@]}"; do
        if [ "${INDEX}" -eq 1 ]; then
          PROVIDES_LINE_END="${PROVIDES_LINE_END}";
        elif [ "${INDEX}" -lt "${SCREEN_NAMES_ARRAY_LENGTH}" ]; then
          PROVIDES_LINE_END="${PROVIDES_LINE_END},";
        else
          PROVIDES_LINE_END="${PROVIDES_LINE_END} and";
        fi
        PROVIDES_LINE_END="${PROVIDES_LINE_END} @${SCREEN_NAME}";
        ((INDEX++))
      done
      PROVIDES_LINE_END="${PROVIDES_LINE_END} on";
    fi
    PROVIDES_LINE_END="${PROVIDES_LINE_END} Twitter";
    ((NEWS_SOURCE_COUNT++))
  fi
  # if [[ -f "${YOUTUBE_FILE}" ]]; then
  # YOUTUBE_FILE="${YOUTUBE_FILE} from YouTube"; # Play Store doesn't like it
  # fi
fi

setFeatureFlags;

RT_PARTS=()
GTFS_RT_FILE="${VALUES_DIR}/gtfs_real_time_values.xml";
if [ -f "${GTFS_RT_FILE}" ]; then
  if grep -q "gtfs_real_time_agency_trip_updates_url" "${GTFS_RT_FILE}"; then
    if [[ "${F_EXPORT_GTFS_RT_TRIP_UPDATES_PROVIDER}" == "true" ]]; then
      RT_PARTS+=(" next departures")
    fi
  fi
  if grep -q "gtfs_real_time_agency_service_alerts_url" "${GTFS_RT_FILE}"; then
    RT_PARTS+=(" service alerts")
  fi
  if grep -q "gtfs_real_time_agency_vehicle_positions_url" "${GTFS_RT_FILE}"; then
    if [[ "${F_EXPORT_VEHICLE_LOCATION_PROVIDER}" == "true" ]]; then
      RT_PARTS+=(" vehicle locations")
    fi
  fi
fi
NEXT_BUS_FILE="${VALUES_DIR}/next_bus_values.xml";
if [ ! -f "${GTFS_RT_FILE}" ] && [ -f "${NEXT_BUS_FILE}" ]; then # GTFS-RT XOR NextBus
  RT_PARTS+=(" next departures")
  RT_PARTS+=(" service alerts")
  RT_PARTS+=(" vehicle locations")
fi
CA_MONTREAL_STM_INFO_PROVIDER_FILE="${VALUES_DIR}/stm_info_api_values.xml";
if [ -f "${CA_MONTREAL_STM_INFO_PROVIDER_FILE}" ]; then
  if grep -q "<bool name=\"stm_info_api_status_provider\">true</bool>" "${CA_MONTREAL_STM_INFO_PROVIDER_FILE}"; then
    RT_PARTS+=(" next departures")
  fi
  if grep -q "<bool name=\"stm_info_api_service_update_provider\">true</bool>" "${CA_MONTREAL_STM_INFO_PROVIDER_FILE}"; then
    RT_PARTS+=(" service alerts")
  fi
fi
# TODO: support other real-time providers
OLD_IFS=$IFS; IFS=","
RT_LINE="${RT_PARTS[*]}"
IFS=$OLD_IFS
if [ -n "$RT_LINE" ]; then
  RT_LINE=" real-time${RT_LINE}";
  if [ -z "$PROVIDES_LINE_END" ]; then
    PROVIDES_LINE_END=" and${RT_LINE}${PROVIDES_LINE_END}";
  else
    PROVIDES_LINE_END=",${RT_LINE}${PROVIDES_LINE_END}";
  fi
fi

PROVIDES_LINE="${PROVIDES_LINE}${PROVIDES_LINE_END}";

OPERATE_IN=""
if [ -f $GTFS_RDS_VALUES_FILE ]; then
  OPERATE_IN="serve"
elif [ -f $BIKE_STATION_VALUES_FILE ]; then
  OPERATE_IN="are available in"
else
  echo "> No agency file! (rds:$GTFS_RDS_VALUES_FILE|bike:$BIKE_STATION_VALUES_FILE)"
  exit 1 # error
fi

SOURCES_LINES="The information comes from the data published by $SOURCE_PROVIDER";
if [ -n "$LICENSE_NAME" ]; then
  SOURCES_LINES="${SOURCES_LINES} (under ${LICENSE_NAME})";
fi
if [ -n "$SOURCE_URL" ]; then
  SOURCES_LINES="${SOURCES_LINES}:"$'\n'"${SOURCE_URL}";
else
  SOURCES_LINES="${SOURCES_LINES}.";
fi

cat >>"${FULL_DESCRIPTION_FILE}" <<EOL
This app adds $AGENCY_LABEL $TYPE_LABEL information to MonTransit.

$PROVIDES_LINE.

$AGENCY_NAME_SHORT $TYPE_LABEL $OPERATE_IN $LOCATION_LABEL.

Once this application is installed, the MonTransit app will display $TYPE_LABEL information ($INFORMATION_LIST...).

This application only has a temporary icon: download the MonTransit app (free) in the "More ..." section below or by following this Play Store link https://bit.ly/MonTransitPlay

You can install this application on the SD card, but it is not recommended.

$SOURCES_LINES

This application is free and open-source:
$CONTACT_WEBSITE_URL

This app is not affiliated with, endorsed by, or officially representing: $NOT_RELATED_WITH.
EOL

PERMISSIONS_LINE="";

if [ -f "${BIKE_STATION_FILE}" ]; then
  if [ -z "$PERMISSIONS_LINE" ]; then
    echo "" >> "${FULL_DESCRIPTION_FILE}";
    echo "Permissions:" >> "${FULL_DESCRIPTION_FILE}";
    checkResult $?;
    PERMISSIONS_LINE="- Other: required to download";
  else
    PERMISSIONS_LINE="${PERMISSIONS_LINE} and";
  fi
  PERMISSIONS_LINE="${PERMISSIONS_LINE} bike stations information";
fi

if [ -f "${GTFS_RT_FILE}" ]; then
  if [ -z "$PERMISSIONS_LINE" ]; then
    echo "" >> "${FULL_DESCRIPTION_FILE}";
    echo "Permissions:" >> "${FULL_DESCRIPTION_FILE}";
    checkResult $?;
    PERMISSIONS_LINE="- Other: required to download";
  else
    PERMISSIONS_LINE="${PERMISSIONS_LINE} and";
  fi
  PERMISSIONS_LINE="${PERMISSIONS_LINE} real-time information";
fi
if [[ -f "${RSS_FILE}" || -f "${TWITTER_FILE}" || -f "${YOUTUBE_FILE}" ]]; then
  if [ -z "$PERMISSIONS_LINE" ]; then
    echo "" >> "${FULL_DESCRIPTION_FILE}";
    echo "Permissions:" >> "${FULL_DESCRIPTION_FILE}";
    checkResult $?;
    PERMISSIONS_LINE="- Other: required to download";
  else
    PERMISSIONS_LINE="${PERMISSIONS_LINE} and";
  fi
  PERMISSIONS_LINE="${PERMISSIONS_LINE} news";
fi

echo "$PERMISSIONS_LINE" >> "${FULL_DESCRIPTION_FILE}";
checkResult $?;

if [[ -n "$LICENSE_URL" && -n "$LICENSE_NAME" ]]; then
  echo "" >> "${FULL_DESCRIPTION_FILE}";
  echo "$LICENSE_NAME:" >> "${FULL_DESCRIPTION_FILE}";
  echo "$LICENSE_URL" >> "${FULL_DESCRIPTION_FILE}";
  checkResult $?;
fi

if [[ ${IS_CI} = true ]]; then
  echo "---------------------------------------------------------------------------------------------------------------";
  cat "${FULL_DESCRIPTION_FILE}"; #DEBUG
  echo "---------------------------------------------------------------------------------------------------------------";
fi

echo ">> Generating full-description.txt... DONE";
