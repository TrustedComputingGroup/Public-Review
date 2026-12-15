#!/bin/bash
set -euo pipefail

###########################################################################################
# This script deletes all existing example certificates in examples/ and regenerates all of them.
###########################################################################################

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

echo "WARNING: This will delete all existing example certificates, including PKI, EK Certs, and Platform Certs."
echo "Existing certificates will be replaced."
echo
read -r -p "Continue? [y/N] " CONFIRM

if [[ "${CONFIRM}" != "y" && "${CONFIRM}" != "Y" ]]; then
    echo "Cancelled."
    exit 0
fi

# Remove existing certificates
find "${REPO_ROOT}/examples/certificate_chains" -mindepth 1 -maxdepth 1 -type d -exec rm -rf -- {} +
find "${REPO_ROOT}/examples/tpm_endorsement_certs" -mindepth 1 -maxdepth 1 -type d -exec rm -rf -- {} +
find "${REPO_ROOT}/examples/platform_certs" -mindepth 1 -maxdepth 1 -type d -exec rm -rf -- {} +

# Generate new certificates
bash "${SCRIPT_DIR}/create_certificate_chains.sh"
bash "${SCRIPT_DIR}/create_tpm_endorsement_certs.sh"
bash "${SCRIPT_DIR}/create_platform_certs.sh"
bash "${SCRIPT_DIR}/check_all_certs.sh"

echo
echo "All example certificates regenerated successfully."
