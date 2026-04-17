export env=dev
export TF_VAR_env="${env}"

export ARM_USE_AZUREAD=true
export ARM_CLIENT_ID="$(cat .client_id_${env})"
export ARM_CLIENT_SECRET="$(cat .key_${env})"
export ARM_SUBSCRIPTION_ID="$(cat .subscription_id)"
export ARM_TENANT_ID="$(cat .tenant_id)"

az login --service-principal -u "${ARM_CLIENT_ID}" -p "${ARM_CLIENT_SECRET}" --tenant "${ARM_TENANT_ID}"
az account set --name "${ARM_SUBSCRIPTION_ID}"
