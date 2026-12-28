FROM alpine:edge

LABEL org.opencontainers.image.title="Internet Radio Server"
LABEL org.opencontainers.image.description="Icecast + Liquidsoap + SHOUTcast"
LABEL org.opencontainers.image.version="1.0.0"

# ============================================================
# Base Configuration
# ============================================================

ENV LANG=C.UTF-8

# ============================================================
# Alpine Repositories
# ============================================================

# Enable Alpine Edge testing repository for additional packages.

RUN echo "https://dl-cdn.alpinelinux.org/alpine/edge/testing" \
    >> /etc/apk/repositories

# ============================================================
# Package Installation
# ============================================================

RUN apk add --no-cache \
        bash \
        ca-certificates \
        curl \
        wget \
        tar \
        gettext-envsubst \
        supervisor \
        logrotate \
        ffmpeg \
        icecast \
        gcompat \
        libstdc++ \
        procps \
        shadow \
        su-exec \
    && update-ca-certificates

# ============================================================
# Liquidsoap Installation
# ============================================================

# Install Liquidsoap from its official Alpine repository.

RUN curl -fsSL https://repo.liquidsoap.info/setup.sh \
        -o /tmp/liquidsoap-setup.sh \
    && sh /tmp/liquidsoap-setup.sh --channel v2.4.7 \
    && apk add --no-cache liquidsoap \
    && rm -f /tmp/liquidsoap-setup.sh \
    && liquidsoap --version

# ============================================================
# SSL Certificate Compatibility
# ============================================================

RUN ln -sf \
    /etc/ssl/certs/ca-certificates.crt \
    /usr/local/bin/cacert.pem

# ============================================================
# SHOUTcast Installation
# ============================================================

ARG SHOUTCAST_URL=https://download.nullsoft.com/shoutcast/tools/sc_serv2_linux_x64-latest.tar.gz

RUN mkdir -p /tmp/shoutcast && \
    wget -O /tmp/shoutcast.tar.gz "${SHOUTCAST_URL}" && \
    tar -xzf /tmp/shoutcast.tar.gz -C /tmp/shoutcast && \
    find /tmp/shoutcast \
        -type f \
        -name sc_serv \
        -exec cp {} /usr/local/bin/sc_serv \; && \
    chmod 755 /usr/local/bin/sc_serv && \
    rm -rf /tmp/shoutcast /tmp/shoutcast.tar.gz

# ============================================================
# Application User
# ============================================================

RUN addgroup -S radio && \
    adduser \
        -S \
        -D \
        -h /home/radio \
        -G radio \
        radio

# ============================================================
# Directory Structure
# ============================================================

RUN mkdir -p \
        /config \
        /music \
        /logs \
        /defaults \
        /etc/icecast2 \
        /etc/shoutcast \
        /etc/liquidsoap \
        /var/log/icecast2 \
        /var/log/shoutcast \
        /var/log/liquidsoap

# ============================================================
# Default Templates
# ============================================================

COPY templates/icecast.xml.template \
     /defaults/icecast.xml.template

COPY templates/sc_serv.conf.template \
     /defaults/sc_serv.conf.template

COPY templates/radio.liq.template \
     /defaults/radio.liq.template

COPY templates/users.txt \
     /defaults/users.txt

# ============================================================
# Runtime Files
# ============================================================

COPY entrypoint.sh /entrypoint.sh

# IMPORTANT:
# Replace the Alpine default supervisord.conf

COPY supervisord.conf /etc/supervisord.conf

COPY logrotate-radio /etc/logrotate.d/radio

RUN chmod 755 /entrypoint.sh

# ============================================================
# Default Environment Values
# ============================================================

ENV HOSTNAME=localhost \
    SOURCE_PW=RadioSourcePassword123! \
    RELAY_PW=RadioRelayPassword123! \
    ADMIN_USER=admin \
    ADMIN_PW=RadioAdminPassword123! \
    ICECAST_LOCATION=Unknown \
    ICECAST_ADMIN_EMAIL=admin@example.com \
    STATION_NAME="Internet Radio" \
    STATION_DESCRIPTION="24/7 Internet Radio Station" \
    STATION_GENRE="Various" \
    STATION_URL=https://example.com \
    ICECAST_PORT=8000 \
    SHOUTCAST_PORT=8001 \
    LIVE_PORT=8003 \
    TEST_PORT=8004 \
    BITRATE=320 \
    MAX_CLIENTS=1000 \
    MAX_SOURCES=10 \
    LOG_LEVEL=3 \
    MUSIC_DIR=/music

# ============================================================
# Docker Volumes
# ============================================================

VOLUME ["/config"]
VOLUME ["/music"]
VOLUME ["/logs"]

# ============================================================
# Ownership
# ============================================================

RUN chown -R radio:radio \
    /config \
    /music \
    /logs \
    /defaults \
    /etc/icecast2 \
    /etc/shoutcast \
    /etc/liquidsoap \
    /var/log/icecast2 \
    /var/log/shoutcast \
    /var/log/liquidsoap

# ============================================================
# Network Ports
# ============================================================

# Icecast Port
EXPOSE 8000

# SHOUTcast Port
EXPOSE 8001

# Live Input Port
EXPOSE 8003

# Test Input Port
EXPOSE 8004

# ============================================================
# Health Check
# ============================================================

HEALTHCHECK \
    --interval=30s \
    --timeout=10s \
    --start-period=60s \
    --retries=3 \
    CMD bash -c '\
        pgrep icecast > /dev/null && \
        pgrep liquidsoap > /dev/null && \
        curl --fail --silent \
        http://127.0.0.1:${ICECAST_PORT}/status-json.xsl \
        > /dev/null \
    ' || exit 1

# ============================================================
# Runtime
# ============================================================

USER radio

STOPSIGNAL SIGTERM

ENTRYPOINT ["/entrypoint.sh"]
