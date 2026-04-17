#!/usr/bin/env bash

# note we require bash v4+, as we use associative arrays
# assumes wget and jq installed, which is typical on azure devops agents

set -euo pipefail
function processCmdLine() {
  local -n args="${1}"
  shift

  while getopts "t:c:p:e:n:o:s:" arg; do
    case $arg in
      t) args[TENANTID]=${OPTARG};;
      c) args[CLIENTID]=${OPTARG};;
      p) args[PROJECT]=${OPTARG};;
      e) args[ENVIRONMENT]=${OPTARG};;
      n) args[AGENTNAME]=${OPTARG};;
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
  elif [[ ! -v args[PROJECT] || ${#args[PROJECT]} -eq 0 ]]; then
    echo "Problem with -p PROJECT (=${args[PROJECT]}) argument"
    usage
    exit 1
  elif [[ ! -v args[ENVIRONMENT] || ${#args[ENVIRONMENT]} -eq 0 ]]; then
    echo "Problem with -e ENVIRONMENT (=${args[ENVIRONMENT]}) argument"
    usage
    exit 1
  elif [[ ! -v args[AGENTNAME] || ${#args[AGENTNAME]} -eq 0 ]]; then
    echo "Problem with -n AGENTNAME (=${args[AGENTNAME]}) argument"
    usage
    exit 1
  elif [[ ! -v args[ORGANISATION] || ${#args[ORGANISATION]} -eq 0 ]]; then
    echo "Problem with -o ORGANISATION (=${args[ORGANISATION]}) argument"
    usage
    exit 1
  elif [[ ! -v args[CLIENTSECRET] || ${#args[CLIENTSECRET]} -eq 0 ]]; then
    echo "Problem with -s CLIENTSECRET argument"
    usage
    exit 1
  fi

  echo "Final values are"
  echo "TENANTID     = ${args[TENANTID]}"
  echo "CLIENTID     = ${args[CLIENTID]}"
  echo "PROJECT      = ${args[PROJECT]}"
  echo "ENVIRONMENT  = ${args[ENVIRONMENT]}"
  echo "AGENTNAME    = ${args[AGENTNAME]}"
  echo "ORGANISATION = ${args[ORGANISATION]}"
}

function usage() {
  echo "required arguments are"
  echo "  -t <tenantid>"
  echo "  -c <clientid>"
  echo "  -p <project>"
  echo "  -e <environment>"
  echo "  -n <agentname>"
  echo "  -o <organisation>"
  echo "  -s <clientsecret>"
}

function create_agent {
  local -nr args="${1}"

  mkdir -p azagent;
  cd azagent;
  curl -fkSL -o vstsagent.tar.gz https://download.agent.dev.azure.com/agent/4.268.0/vsts-agent-linux-x64-4.268.0.tar.gz;
  tar -zxvf vstsagent.tar.gz;
  if [ -x "$(command -v systemctl)" ]; then
    ./config.sh --unattended --environment --environmentname "${args[ENVIRONMENT]}" --acceptteeeula --agent "${args[AGENTNAME]}" --url "https://dev.azure.com/${args[ORGANISATION]}/" --work _work --projectname "${args[PROJECT]}" --auth SP --tenantid ${args[TENANTID]} --clientid ${args[CLIENTID]} --clientsecret ${args[CLIENTSECRET]} --replace --runasservice;
    sudo ./svc.sh install;
    sudo ./svc.sh start;
  else
    ./config.sh --unattended --environment --environmentname "${args[ENVIRONMENT]}" --acceptteeeula --agent "${args[AGENTNAME]}" --url "https://dev.azure.com/${args[ORGANISATION]}/" --work _work --projectname "${args[PROJECT]}" --auth SP --tenantid ${args[TENANTID]} --clientid ${args[CLIENTID]} --clientsecret ${args[CLIENTSECRET]};
    ./run.sh;
 fi
}

# map of k-v pairs
declare -A arguments=()

echo "Running"

processCmdLine arguments "$@"

checkArgs arguments

create_agent arguments

exit 0
