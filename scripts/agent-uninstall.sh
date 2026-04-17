#!/usr/bin/env bash

# note we require bash v4+, as we use associative arrays
# assumes wget and jq installed, which is typical on azure devops agents

set -euo pipefail
function processCmdLine() {
  local -n args="${1}"
  shift

  while getopts "t:c:o:s:" arg; do
    case $arg in
      t) args[TENANTID]=${OPTARG};;
      c) args[CLIENTID]=${OPTARG};;
      o) args[ORGANISATION]=${OPTARG};;
      s) args[CLIENTSECRET]=${OPTARG};;
      *) exit 1;;
    esac
  done

  return 0
}

function checkArgs() {
  # shellcheck disable=SC2178
  local -nr args="${1}"

  if [[ ! -v args[TENANTID] || ${#args[TENANTID]} -eq 0 ]]; then
    echo "Problem with -t TENANTID (=${args[TENANTID]}) argument"
    usage
    exit 1
  elif [[ ! -v args[CLIENTID] || ${#args[CLIENTID]} -eq 0 ]]; then
    echo "Problem with -c CLIENTID (=${args[CLIENTID]}) argument"
    usage
    exit 1
  elif [[ ! -v args[ORGANISATION] || ${#args[ORGANISATION]} -eq 0 ]]; then
    echo "Problem with -o ORGANISATION (=${args[ORGANISATION]}) argument"
    usage
    exit 1
  fi

  echo "Final values are"
  echo "TENANTID     = ${args[TENANTID]}"
  echo "CLIENTID     = ${args[CLIENTID]}"
  echo "ORGANISATION = ${args[ORGANISATION]}"
}

function usage() {
  echo "required arguments are"
  echo "  -t <tenantid>"
  echo "  -c <clientid>"
  echo "  -o <organisation>"
  echo "  -s <clientsecret>"
}

function uninstall_agent {
  local -nr args="${1}"

  cd azagent;
  if [ -x "$(command -v systemctl)" ]; then
    sudo ./svc.sh stop;
    sudo ./svc.sh uninstall;
    ./config.sh remove --unattended --url "https://dev.azure.com/${args[ORGANISATION]}/" --auth SP --tenantid "${args[TENANTID]}" --clientid "${args[CLIENTID]}" --clientsecret "${args[CLIENTSECRET]}";
  else
    ./config.sh remove --unattended --url "https://dev.azure.com/${args[ORGANISATION]}/" --auth SP --tenantid "${args[TENANTID]}" --clientid "${args[CLIENTID]}" --clientsecret "${args[CLIENTSECRET]}";
 fi
}

# map of k-v pairs
# shellcheck disable=SC2034
declare -A arguments=()

echo "Running"

processCmdLine arguments "$@"

checkArgs arguments

uninstall_agent arguments

exit 0
