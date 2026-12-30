#!/bin/bash
# Выпустить версию: tools/release.sh 0.4.0 "Что нового"
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "${1:-}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ && -n "${2:-}" ]] || { echo 'Нужно: tools/release.sh 0.4.0 "Что нового"'; exit 1; }
[[ "$(git branch --show-current)" == main ]] || { echo "Выпускаем только из main"; exit 1; }
[[ -z "$(git status --porcelain)" ]] || { echo "Есть незафиксированные изменения"; exit 1; }
git push origin main
git tag -a "v$1" -m "$2"
git push origin "v$1"
echo "Сборка: https://github.com/Lukashev97/racing/actions"
