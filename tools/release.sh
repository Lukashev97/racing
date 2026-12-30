#!/bin/bash
# Выпустить версию: tools/release.sh 0.4.0 "Что нового" "What is new"
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "${1:-}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ && -n "${2:-}" && -n "${3:-}" ]] || { echo 'Нужно: tools/release.sh 0.4.0 "Что нового" "What is new"'; exit 1; }
[[ "$(git branch --show-current)" == main ]] || { echo "Выпускаем только из main"; exit 1; }
[[ -z "$(git status --porcelain)" ]] || { echo "Есть незафиксированные изменения"; exit 1; }
git push origin main
git tag -a "v$1" -m "$2" -m "$3"
git push origin "v$1"
echo "Сборка: https://github.com/Lukashev97/racing/actions"
