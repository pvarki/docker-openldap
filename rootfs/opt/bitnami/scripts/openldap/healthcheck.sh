#!/bin/bash
# Healthy only when init has finished and the admin can bind: a half-initialized slapd still answers on the port

# shellcheck disable=SC1091
. /opt/bitnami/scripts/libopenldap.sh
eval "$(ldap_env)"

[[ ! -e "$LDAP_INIT_MARKER" ]] || exit 1
exec ldapwhoami -x -H ldapi:/// -D "$LDAP_ADMIN_DN" -w "$LDAP_ADMIN_PASSWORD"
