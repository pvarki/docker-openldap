ARG OPENLDAP_VERSION_TAG=2.5.14

FROM docker.io/bitnamilegacy/openldap:$OPENLDAP_VERSION_TAG AS production

# Install debian updates
USER root
RUN apt-get update && apt-get upgrade -y \
    && apt-get autoremove -y \
    && rm -rf /var/lib/apt/lists/*
USER 1001

# Adds custom libopenldap.sh that:
# 1. Properly disables anonymous access
# 2. Adds memberof-support to openLDAP
# 3. Set default custom tree.ldif (if it needs to be customized we need to update the /opt/bitnami/scripts/openldap/entrypoint.s script)
COPY ./rootfs /

# Show the output of the init commands, a failed init is otherwise silent
ENV BITNAMI_DEBUG=true
HEALTHCHECK --interval=5s --timeout=5s --start-period=30s CMD ["/opt/bitnami/scripts/openldap/healthcheck.sh"]
