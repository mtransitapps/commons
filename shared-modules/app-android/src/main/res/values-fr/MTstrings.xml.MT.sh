#!/bin/bash
SCRIPT_DIR="$(dirname "$0")";
ROOT_DIR=$(cd "${SCRIPT_DIR}/../../../../../../.." && pwd);

source "${ROOT_DIR}/commons/sh/commons.sh";

setGitProjectName;

setIsCI;

APP_ANDROID_DIR="${ROOT_DIR}/app-android";
SRC_DIR="${APP_ANDROID_DIR}/src";
MAIN_DIR="${SRC_DIR}/main";
RES_DIR="${MAIN_DIR}/res";

VALUES_FR_DIR="${RES_DIR}/values-fr";

PLAY_LISTINGS_FR_FR_DIR="${MAIN_DIR}/play/listings/fr-FR/";

LANG_FR_FILE="${ROOT_DIR}/config/lang/fr";

if [[ ! -f "$LANG_FR_FILE" && ! -d "$VALUES_FR_DIR" && ! -d "$PLAY_LISTINGS_FR_FR_DIR" ]]; then
    echo ">> Generating values-fr/strings.xml... SKIP (FR lang not supported)";
    exit 0; # ok
fi

echo ">> Generating values-fr/strings.xml...";

STRINGS_FILE="${VALUES_FR_DIR}/strings.xml";
mkdir -p "${VALUES_FR_DIR}";
checkResult $?;
if [ -f "${STRINGS_FILE}" ]; then
  echo ">> File '$STRINGS_FILE' already exist."; # compat with existing values-fr/strings.xml
  exit 0; # compat w/ manually created file
fi

rm -f "${STRINGS_FILE}";
checkResult $?;
touch "${STRINGS_FILE}";
checkResult $?;

CONFIG_DIR="${ROOT_DIR}/config";
if [ ! -d "$CONFIG_DIR" ]; then
    echo "$CONFIG_DIR doesn't exist!";
    exit 1;
fi

AGENCY_NAME_FILE="${CONFIG_DIR}/fr/agency_name";
if [ ! -f "$AGENCY_NAME_FILE" ]; then
  AGENCY_NAME_FILE="${CONFIG_DIR}/agency_name";
fi
if [ ! -f "$AGENCY_NAME_FILE" ]; then
    echo "$AGENCY_NAME_FILE doesn't exist!";
    exit 1;
fi

AGENCY_NAME_LONG=$(tail -n 1 $AGENCY_NAME_FILE);
if [ -z "$AGENCY_NAME_LONG" ]; then
    echo "AGENCY_NAME_LONG is empty!";
    exit 1;
fi

AGENCY_NAME_SHORT=$(head -n 1 $AGENCY_NAME_FILE);
if [ -z "$AGENCY_NAME_SHORT" ]; then
    echo "AGENCY_NAME_SHORT is empty!";
    exit 1;
fi

requireCommand "xmllint" "libxml2-utils";
requireCommand "jq";

GTFS_CONFIG_DIR="${CONFIG_DIR}/gtfs";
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
        TYPE_LABEL="tramways";
    else
        TYPE_LABEL="trains légers"; # TODO?
    fi
elif [ "$TYPE" -eq 1 ]; then # SUBWAY
    TYPE_LABEL="métros";
elif [ "$TYPE" -eq 2 ]; then # TRAIN
    TYPE_LABEL="trains";
elif [ "$TYPE" -eq 3 ]; then # BUS
    TYPE_LABEL="autobus";
elif [ "$TYPE" -eq 4 ]; then # FERRY
    TYPE_LABEL="bateaux";
elif [ "$TYPE" -eq 6 ]; then # GONDOLA
    TYPE_LABEL="téléphériques";
elif [ "$TYPE" -eq 100 ]; then # BIKE
    TYPE_LABEL="vélos";
else
  echo "Unexpected agency type '$TYPE'!"
  exit 1 # error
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

STATE_LABEL_LONG=""; # optional
STATE_FILE="${CONFIG_DIR}/state";
if [ -f "$STATE_FILE" ]; then
    STATE_LABEL_LONG=$(tail -n 1 $STATE_FILE);
fi

COUNTRY_CODE=$(echo "$PROJECT_NAME" | cut -d- -f1);
if [ "$COUNTRY_CODE" = "ca" ]; then
    COUNTRY_LABEL="Canada";
elif [ "$COUNTRY_CODE" = "us" ]; then
    COUNTRY_LABEL="États-Unis";
elif [ "$COUNTRY_CODE" = "fr" ]; then
    COUNTRY_LABEL="France";
else
  echo "Unexpected country code '$COUNTRY_CODE'!"
  exit 1 # error
fi

LOCATION_LABEL="";
if [[ -n "$AGENCY_LOCATION_SHORT" && "$AGENCY_NAME_SHORT" != *"$AGENCY_LOCATION_SHORT"* ]]; then
    LOCATION_LABEL="$AGENCY_LOCATION_SHORT";
elif [ -n "$STATE_LABEL_LONG" ]; then
    LOCATION_LABEL="$STATE_LABEL_LONG";
else
    LOCATION_LABEL="$COUNTRY_LABEL";
fi

# escape "&" -> "&amp;" for XML
AGENCY_NAME_LONG="${AGENCY_NAME_LONG//&/&amp;}";
AGENCY_NAME_SHORT="${AGENCY_NAME_SHORT//&/&amp;}";
TYPE_LABEL="${TYPE_LABEL//&/&amp;}";
LOCATION_LABEL="${LOCATION_LABEL//&/&amp;}";
# escape "'" -> "\'" for XML
AGENCY_NAME_LONG="${AGENCY_NAME_LONG//\'/\\\'}";
AGENCY_NAME_SHORT="${AGENCY_NAME_SHORT//\'/\\\'}";
TYPE_LABEL="${TYPE_LABEL//\'/\\\'}";
LOCATION_LABEL="${LOCATION_LABEL//\'/\\\'}";

cat >>"${STRINGS_FILE}" <<EOL
<?xml version="1.0" encoding="utf-8"?>
<!-- DO NOT EDIT: this file is generated by MTstrings.xml.MT.sh -->
<resources>
    <string name="app_name">MonTransit $AGENCY_NAME_SHORT $TYPE_LABEL ($LOCATION_LABEL)</string>
    <string name="app_desc">Données des $TYPE_LABEL de $AGENCY_NAME_LONG ($LOCATION_LABEL) pour MonTransit.</string>
</resources>
EOL

if [[ ${IS_CI} = true ]]; then
  echo "---------------------------------------------------------------------------------------------------------------";
  cat "${STRINGS_FILE}"; #DEBUG
  echo "---------------------------------------------------------------------------------------------------------------";
fi

echo ">> Generating values-fr/strings.xml... DONE";