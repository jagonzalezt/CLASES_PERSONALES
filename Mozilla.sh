#!/usr/bin/env bash
set -euo pipefail

# Usuario local fijo donde se desplegará .mozilla
TARGET_USER="usuario"
TARGET_HOME="/home/$TARGET_USER"

# Busca mozilla.tar.gz en la misma carpeta donde está este script
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ARCHIVE_PATH="$SCRIPT_DIR/mozilla.tar.gz"
BACKUP_DIR="/var/backups/firefox-profiles"

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Ejecuta este script con sudo." >&2
  exit 1
fi

if [[ ! -f "$ARCHIVE_PATH" ]]; then
  echo "No se encontró mozilla.tar.gz en la carpeta del script: $SCRIPT_DIR" >&2
  exit 1
fi

if [[ ! -d "$TARGET_HOME" ]]; then
  echo "No existe la carpeta home del usuario: $TARGET_HOME" >&2
  exit 1
fi

# 1. Cerrar Firefox si está abierto en el usuario destino
pkill -u "$TARGET_USER" -f "firefox" 2>/dev/null || true
sleep 1

# 2. Actualizar Firefox
apt-get update
apt-get install -y --only-upgrade firefox

# 3. Respaldar y reemplazar .mozilla en /home/usuario
mkdir -p "$BACKUP_DIR"
if [[ -d "$TARGET_HOME/.mozilla" ]]; then
  tar -czf "$BACKUP_DIR/mozilla-${TARGET_USER}-$(date +%F_%H%M%S).tar.gz" -C "$TARGET_HOME" .mozilla
  rm -rf "$TARGET_HOME/.mozilla"
fi
tar -xzf "$ARCHIVE_PATH" -C "$TARGET_HOME"
chown -R "$TARGET_USER:$TARGET_USER" "$TARGET_HOME/.mozilla"

# 4. Reemplazar y descomprimir .mozilla en /etc/skel para usuarios nuevos
rm -rf /etc/skel/.mozilla
tar -xzf "$ARCHIVE_PATH" -C /etc/skel
chown -R root:root /etc/skel/.mozilla
chmod -R u+rwX,go+rX /etc/skel/.mozilla

echo "Listo: Firefox actualizado y mozilla.tar.gz desplegado en $TARGET_HOME y /etc/skel."
