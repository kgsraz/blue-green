#!/usr/bin/env bash
# Непрерывные запросы во время релиза. Остановить: Ctrl+C
URL="${1:-http://localhost:8090/}"
total=0; errors=0
trap 'echo; echo "Всего: $total, ошибок: $errors"; exit 0' INT
while true; do
  total=$((total+1))
  if r=$(curl -fsS -m 2 "$URL"); then echo "$(date +%T) $r"; else errors=$((errors+1)); echo "$(date +%T) ОШИБКА"; fi
  sleep 0.2
done
