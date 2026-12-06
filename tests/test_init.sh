#!/bin/bash
# Self-check of the first boot initialization: fresh volume, persisted data, interrupted init.
# Usage: tests/test_init.sh (needs docker)
set -euo pipefail

IMAGE="pvarki/openldap:test"
NAME="openldap_test_$$"
ADMIN=(-x -H ldapi:/// -D cn=admin,dc=example,dc=org -w testpwd)

cleanup() {
    docker rm -f "$NAME" > /dev/null 2>&1 || true
    docker volume rm "$NAME" > /dev/null 2>&1 || true
}
trap cleanup EXIT

start() {
    docker rm -f "$NAME" > /dev/null 2>&1 || true
    docker run -d --name "$NAME" -v "$NAME:/bitnami/openldap" \
        -e LDAP_ADMIN_PASSWORD=testpwd -e LDAP_ROOT=dc=example,dc=org \
        -e LDAP_SKIP_DEFAULT_TREE=yes -e LDAP_ALLOW_ANON_BINDING=no "$IMAGE" > /dev/null
    for _ in $(seq 60); do
        # Not the image HEALTHCHECK status: podman drops it from OCI images
        docker exec "$NAME" /opt/bitnami/scripts/openldap/healthcheck.sh > /dev/null 2>&1 && return
        sleep 1
    done
    docker logs "$NAME"
    echo "FAIL: container did not become healthy"
    exit 1
}

has_canary() {
    docker exec "$NAME" ldapsearch "${ADMIN[@]}" -LLL -b ou=canary,dc=example,dc=org -s base dn > /dev/null 2>&1
}

docker build --load -q -t "$IMAGE" "$(dirname "$0")/.." > /dev/null

echo "1. fresh volume initializes"
start
printf 'dn: ou=canary,dc=example,dc=org\nobjectClass: organizationalUnit\nou: canary\n' |
    docker exec -i "$NAME" ldapadd "${ADMIN[@]}" > /dev/null

echo "2. restart keeps persisted data"
start
has_canary || { echo "FAIL: persisted data was lost"; exit 1; }

echo "3. interrupted init is redone"
docker exec "$NAME" touch /bitnami/openldap/data/.init-in-progress
start
[[ "$(docker logs "$NAME" 2>&1)" == *"Previous initialization was interrupted"* ]] || { echo "FAIL: no reinit"; exit 1; }
has_canary && { echo "FAIL: partial state was kept"; exit 1; }

echo "OK"
