#!/usr/bin/env bash
# Abre una incidencia en GitHub asignada a Javi (le llega por correo y en la
# app de GitHub). Si ya hay una abierta con el mismo título, no la repite.
# Uso: bash robot/avisar.sh "Título" "Texto"
set -euo pipefail
TITULO="$1"
TEXTO="$2"
if gh issue list --state open --label aviso --search "\"$TITULO\" in:title" --json title \
    --jq '.[].title' | grep -Fxq "$TITULO"; then
  echo "Ya hay un aviso abierto: $TITULO"
  exit 0
fi
gh issue create --title "$TITULO" --body "$TEXTO" --label aviso --assignee fmateosguillen
