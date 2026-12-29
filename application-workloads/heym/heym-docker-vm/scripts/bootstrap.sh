#!/bin/bash
# Installs Docker and starts the Heym Core release Compose stack on Ubuntu 24.04 LTS.
# Runs as root through the Azure Custom Script Extension. Never print secrets here:
# the extension stores this output on the VM and shows it in the Azure Portal.
set -Eeuo pipefail
umask 077

# Bicep replaces the placeholders with Base64 values, so input never reaches the shell as code.
heym_version_input="$(base64 -d <<<'__HEYM_VERSION_BASE64__')"
heym_admin_email="$(base64 -d <<<'__HEYM_ADMIN_EMAIL_BASE64__')"

readonly INSTALL_DIR=/opt/heym
readonly HEYM_REPOSITORY=heymrun/heym
readonly HEYM_REGISTRY_IMAGE=ghcr.io/heymrun/heym
readonly HEYM_LOCAL_PORT=4017
readonly MINIMUM_DOCKER_MAJOR=25

log() { printf '[heym-bootstrap] %s\n' "$*"; }
fail() { printf '[heym-bootstrap] ERROR: %s\n' "$*" >&2; exit 1; }
trap 'fail "Step failed on line ${LINENO}."' ERR

retry() {
    local attempt
    for attempt in 1 2 3 4 5; do
        if "$@"; then return 0; fi
        log "Attempt ${attempt} of 5 failed. Retrying."
        sleep $((attempt * 10))
    done
    return 1
}

validate_input() {
    local email_pattern='^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'
    local version_pattern='^(latest|v?[0-9]+\.[0-9]+\.[0-9]+)$'
    [[ "$heym_admin_email" =~ $email_pattern ]] || fail "heymAdminEmail is not a valid email address."
    [[ "$heym_version_input" =~ $version_pattern ]] || fail "heymVersion must be 'latest' or a version such as 1.2.3."
}

install_docker() {
    log "Installing Docker Engine and Docker Compose v2 from the Ubuntu archive."
    cloud-init status --wait >/dev/null 2>&1 || true
    export DEBIAN_FRONTEND=noninteractive
    retry apt-get -o DPkg::Lock::Timeout=300 -qq update
    retry apt-get -o DPkg::Lock::Timeout=300 -qq -y install \
        ca-certificates curl docker.io docker-compose-v2 iptables jq openssl >/dev/null
    systemctl enable --now docker.service >/dev/null 2>&1

    local docker_version
    docker_version="$(docker version --format '{{.Server.Version}}')"
    (( ${docker_version%%.*} >= MINIMUM_DOCKER_MAJOR )) || fail "Docker Engine ${docker_version} is too old."
    log "Docker Engine ${docker_version}, Docker Compose $(docker compose version --short)."
}

# Containers do not need the instance metadata service or the Azure host agent.
# DNS on 168.63.129.16 stays reachable because the VM uses it as its resolver.
restrict_platform_endpoints() {
    log "Blocking container access to Azure platform endpoints."
    install -m 0755 /dev/stdin /usr/local/sbin/heym-platform-guard <<'GUARD'
#!/bin/sh
set -eu
iptables -w -N DOCKER-USER 2>/dev/null || true
add_rule() { iptables -w -C DOCKER-USER "$@" 2>/dev/null || iptables -w -I DOCKER-USER "$@"; }
add_rule -d 169.254.169.254/32 -j REJECT
add_rule -d 168.63.129.16/32 -p tcp -m multiport --dports 80,32526 -j REJECT
GUARD
    install -m 0644 /dev/stdin /etc/systemd/system/heym-platform-guard.service <<'UNIT'
[Unit]
Description=Block container access to Azure platform endpoints
Before=docker.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/sbin/heym-platform-guard

[Install]
WantedBy=docker.service
UNIT
    systemctl daemon-reload
    systemctl enable --now heym-platform-guard.service >/dev/null 2>&1
}

# Resolve one published release, then pin the deployment to its immutable digest.
configure_heym() {
    if [[ -s "$INSTALL_DIR/.env" ]]; then
        log "Existing configuration found. Keeping its release and credentials."
        return
    fi
    install -d -m 0750 "$INSTALL_DIR"

    local release_tag release_url release_version image_label image_reference postgres_password
    if [[ "$heym_version_input" == latest ]]; then
        release_url="$(curl -fsSIL --retry 5 --retry-all-errors -o /dev/null -w '%{url_effective}' \
            "https://github.com/${HEYM_REPOSITORY}/releases/latest")"
        release_tag="${release_url##*/}"
    else
        release_tag="v${heym_version_input#v}"
    fi
    [[ "$release_tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "Could not resolve a published Heym release."
    release_version="${release_tag#v}"
    log "Selected Heym release ${release_tag}."

    curl -fsSL --retry 5 --retry-all-errors -o "$INSTALL_DIR/compose.yaml" \
        "https://raw.githubusercontent.com/${HEYM_REPOSITORY}/${release_tag}/deploy/docker/compose.yaml"

    retry docker pull --quiet "${HEYM_REGISTRY_IMAGE}:${release_version}" >/dev/null
    image_label="$(docker image inspect "${HEYM_REGISTRY_IMAGE}:${release_version}" \
        --format '{{index .Config.Labels "org.opencontainers.image.version"}}')"
    [[ "$image_label" == "$release_version" ]] || fail "The image label does not match release ${release_version}."
    image_reference="$(docker image inspect "${HEYM_REGISTRY_IMAGE}:${release_version}" \
        --format '{{range .RepoDigests}}{{println .}}{{end}}' | grep -m1 "^${HEYM_REGISTRY_IMAGE}@sha256:")"
    log "Pinned image ${image_reference}."

    postgres_password="$(openssl rand -hex 32)"
    cat > "$INSTALL_DIR/.env.new" <<ENVIRONMENT
COMPOSE_PROJECT_NAME=heym
HEYM_IMAGE=${image_reference}
HEYM_ADMIN_EMAILS=${heym_admin_email}
HEYM_BIND_ADDRESS=127.0.0.1
HEYM_PORT=${HEYM_LOCAL_PORT}
ALLOW_REGISTER=false
POSTGRES_PASSWORD=${postgres_password}
ENVIRONMENT
    chmod 0600 "$INSTALL_DIR/.env.new"
    mv "$INSTALL_DIR/.env.new" "$INSTALL_DIR/.env"
}

start_heym() {
    log "Starting Heym Core and PostgreSQL."
    cd "$INSTALL_DIR"
    retry docker compose pull --quiet
    if ! docker compose up --detach --quiet-pull --wait --wait-timeout 600 >/dev/null 2>&1; then
        docker compose ps --all --format 'table {{.Service}}\t{{.Status}}' >&2
        fail "The containers did not become healthy."
    fi
}

verify_heym() {
    local base_url="http://127.0.0.1:${HEYM_LOCAL_PORT}/api/health" expected_version running_version
    curl -fsS -o /dev/null "${base_url}?check=ready"
    running_version="$(curl -fsS "$base_url" | jq -r .version)"
    expected_version="$(docker inspect "$(docker compose ps --quiet heym)" \
        --format '{{index .Config.Labels "org.opencontainers.image.version"}}')"
    [[ "$running_version" == "$expected_version" ]] || fail "Unexpected running version ${running_version}."
    log "Heym Core ${running_version} is healthy and listens on 127.0.0.1:${HEYM_LOCAL_PORT} only."
}

validate_input
install_docker
restrict_platform_endpoints
configure_heym
start_heym
verify_heym
