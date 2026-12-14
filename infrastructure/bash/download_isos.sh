#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
read -r -a CURL_EXTRA <<< "${CURL_EXTRA_OPTS:-}"

# Descarrega una ISO fixada i en verifica el SHA256 amb el fitxer oficial.
download_iso() {
    local label="$1" url="$2" sums_url="$3" filename="$4"
    local dest="${ISO_DIR}/${filename}"
    local sums="${ISO_DIR}/${label}.SHA256SUMS"
    local expected

    mkdir -p "$ISO_DIR"

    log_info "[$label] Descarregant sumes de comprovació oficials"
    curl -fsSL "${CURL_EXTRA[@]}" --retry 5 --retry-all-errors --retry-delay 3 "$sums_url" -o "$sums" || { log_err "No s'han pogut descarregar les sumes: $sums_url"; return 1; }

    expected="$(awk -v f="$filename" '{n=$2; sub(/^\*/,"",n)} n==f {print $1}' "$sums")"
    if [[ -z "$expected" ]]; then
        log_err "[$label] '$filename' no apareix a les sumes oficials. No es canvia de versió automàticament."
        return 1
    fi

    if [[ -f "$dest" ]] && echo "${expected}  ${dest}" | sha256sum -c --status -; then
        log_ok "[$label] ISO ja descarregada i verificada"
        return 0
    fi

    log_info "[$label] Descarregant $filename"
    curl -fL "${CURL_EXTRA[@]}" --retry 5 --retry-all-errors --retry-delay 3 -C - -o "$dest" "$url" || { log_err "[$label] Ha fallat la descàrrega: $url"; return 1; }

    if echo "${expected}  ${dest}" | sha256sum -c --status -; then
        log_ok "[$label] SHA256 correcte"
    else
        rm -f "$dest"
        log_err "[$label] SHA256 incorrecte; s'ha esborrat la ISO"
        return 1
    fi
}

download_iso "debian"  "$DEBIAN_ISO_URL"  "$DEBIAN_SUMS_URL"  "$DEBIAN_ISO_FILENAME"
download_iso "proxmox" "$PROXMOX_ISO_URL" "$PROXMOX_SUMS_URL" "$PROXMOX_ISO_FILENAME"
