#!/bin/bash
SCRIPT_DIR="$(dirname "$0")";
ROOT_DIR=$(cd "${SCRIPT_DIR}/../../../../../../../.." && pwd);

source "${ROOT_DIR}/commons/sh/commons.sh";
source "${ROOT_DIR}/commons/sh/feature_flags.sh";

setIsCI;

APP_ANDROID_DIR="${ROOT_DIR}/app-android";
SRC_DIR="${APP_ANDROID_DIR}/src";
MAIN_DIR="${SRC_DIR}/main";
RES_DIR="${MAIN_DIR}/res";

VALUES_FR_DIR="${RES_DIR}/values-fr";

PLAY_LISTINGS_FR_FR_DIR="${MAIN_DIR}/play/listings/fr-FR/";

LANG_FR_FILE="${ROOT_DIR}/config/lang/fr";
if [[ ! -f "$LANG_FR_FILE" && ! -d "$VALUES_FR_DIR" && ! -d "$PLAY_LISTINGS_FR_FR_DIR" ]]; then
    echo ">> Generating fr-FR/short-description.txt... SKIP (FR lang not supported)";
    exit 0; # ok
fi

echo ">> Generating fr-FR/short-description.txt...";

SHORT_DESCRIPTION_FILE="${PLAY_LISTINGS_FR_FR_DIR}/short-description.txt";
mkdir -p "${PLAY_LISTINGS_FR_FR_DIR}";
checkResult $?;
if [ -f "${SHORT_DESCRIPTION_FILE}" ]; then
  echo ">> File '$SHORT_DESCRIPTION_FILE' already exist."; # compat with existing fr-FR/short-description.txt
  exit 0; # compat w/ manually created file
fi

rm -f "${SHORT_DESCRIPTION_FILE}";
checkResult $?;
touch "${SHORT_DESCRIPTION_FILE}";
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

AGENCY_LOCATION_SHORT="" # optional
AGENCY_LOCATION_FILE="${CONFIG_DIR}/agency_location";
if [ -f "$AGENCY_LOCATION_FILE" ]; then
    AGENCY_LOCATION_SHORT=$(head -n 1 $AGENCY_LOCATION_FILE);
    if [ -z "$AGENCY_LOCATION_SHORT" ]; then
        echo "AGENCY_LOCATION_SHORT is empty!";
        exit 1;
    fi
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
      TYPE_LABEL="Trams";
    else
      TYPE_LABEL="Trains légers";
    fi
elif [ "$TYPE" -eq 1 ]; then # SUBWAY
    TYPE_LABEL="Métros";
elif [ "$TYPE" -eq 2 ]; then # TRAIN
    TYPE_LABEL="Trains";
elif [ "$TYPE" -eq 3 ]; then # BUS
    TYPE_LABEL="Bus"; # TODO Autobus?
elif [ "$TYPE" -eq 4 ]; then # FERRY
    TYPE_LABEL="Bateaux";
elif [ "$TYPE" -eq 6 ]; then # GONDOLA
    TYPE_LABEL="Téléphériques";
elif [ "$TYPE" -eq 100 ]; then # BIKE
    TYPE_LABEL="Vélos partagés";
else
  echo "Unexpected agency type '$TYPE'!"
  exit 1 # error
fi

AGENCY_LABEL=$AGENCY_NAME_SHORT;
if [[ -n "$AGENCY_LOCATION_SHORT" && "$AGENCY_LABEL" != *"$AGENCY_LOCATION_SHORT"* ]]; then
  AGENCY_LABEL="$AGENCY_LABEL de $AGENCY_LOCATION_SHORT"
fi

SHORT_DESC="$TYPE_LABEL $AGENCY_LABEL pour MonTransit.";

if [ -f "$BIKE_STATION_VALUES_FILE" ]; then
  SHORT_DESC="${SHORT_DESC} Disponibilité.";
fi
GTFS_RDS_VALUES_FILE="${VALUES_DIR}/gtfs_rts_values.xml"; # do not change to avoid breaking compat w/ old modules
if [ -f "$GTFS_RDS_VALUES_FILE" ]; then
  SHORT_DESC="${SHORT_DESC} Horaire.";
fi

setFeatureFlags;

GTFS_RT_FILE="${VALUES_DIR}/gtfs_real_time_values.xml";
if [ -f "${GTFS_RT_FILE}" ]; then
  SHORT_DESC="${SHORT_DESC} Temps-Réel.";
  if grep -q "gtfs_real_time_agency_service_alerts_url" "${GTFS_RT_FILE}"; then
    SHORT_DESC="${SHORT_DESC} Alertes.";
  fi
  if grep -q "gtfs_real_time_agency_vehicle_positions_url" "${GTFS_RT_FILE}"; then
    if [[ "${F_EXPORT_VEHICLE_LOCATION_PROVIDER}" == "true" ]]; then
      SHORT_DESC="${SHORT_DESC} Véhicules.";
    fi
  fi
  if grep -q "gtfs_real_time_agency_trip_updates_url" "${GTFS_RT_FILE}"; then
    if [[ "${F_EXPORT_GTFS_RT_TRIP_UPDATES_PROVIDER}" == "true" ]]; then
      SHORT_DESC="${SHORT_DESC} Départs.";
    fi
  fi
fi
NEXT_BUS_FILE="${VALUES_DIR}/next_bus_values.xml";
if [ ! -f "${GTFS_RT_FILE}" ] && [ -f "${NEXT_BUS_FILE}" ]; then # GTFS-RT XOR NextBus
  SHORT_DESC="${SHORT_DESC} Alertes.";
  SHORT_DESC="${SHORT_DESC} Véhicules.";
  SHORT_DESC="${SHORT_DESC} Départs.";
fi
CA_MONTREAL_STM_INFO_PROVIDER_FILE="${VALUES_DIR}/stm_info_api_values.xml";
if [ -f "${CA_MONTREAL_STM_INFO_PROVIDER_FILE}" ]; then
  if grep -q "<bool name=\"stm_info_api_status_provider\">true</bool>" "${CA_MONTREAL_STM_INFO_PROVIDER_FILE}"; then
    SHORT_DESC="${SHORT_DESC} Départs.";
  fi
  if grep -q "<bool name=\"stm_info_api_service_update_provider\">true</bool>" "${CA_MONTREAL_STM_INFO_PROVIDER_FILE}"; then
    SHORT_DESC="${SHORT_DESC} Alertes.";
  fi
fi
# TODO: support other real-time providers

RSS_FILE="${VALUES_DIR}/rss_values.xml";
TWITTER_FILE="${VALUES_DIR}/twitter_values.xml";
YOUTUBE_FILE="${VALUES_DIR}/youtube_values.xml";
# INSTAGRAM_FILE="${VALUES_DIR}/instagram_values.xml"; # NOT WORKING
if [[ -f "${RSS_FILE}" || -f "${TWITTER_FILE}" || -f "${YOUTUBE_FILE}" ]]; then
  SHORT_DESC="${SHORT_DESC} Nouvelles.";
fi

MAX_LENGTH=80;

echo $SHORT_DESC | awk -v len=$MAX_LENGTH '{ if (length($0) > len) print substr($0, 1, len-1) "…"; else print; }' >> "${SHORT_DESCRIPTION_FILE}"

if [[ ${IS_CI} = true ]]; then
  echo "---------------------------------------------------------------------------------------------------------------";
  cat "${SHORT_DESCRIPTION_FILE}"; #DEBUG
  echo "---------------------------------------------------------------------------------------------------------------";
fi

echo ">> Generating fr-FR/short-description.txt... DONE";