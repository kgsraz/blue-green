#!/usr/bin/env bash
# Использование: bg.sh deploy <образ> | check | switch
set -euo pipefail

NET=bg-net
NGINX=bg-nginx
PORT="${HOST_PORT:-8090}"
STATE=.new_color                 # цвет, в который идёт выкладка

# Активный цвет берём из рабочего конфига Nginx: это единственный источник правды
active_color() {
  docker exec "$NGINX" cat /etc/nginx/conf.d/upstream.conf 2>/dev/null \
    | grep -oE 'blue|green' | head -n1 || true
}

deploy() {
  local image="$1" active new
  docker network inspect "$NET" >/dev/null 2>&1 || docker network create "$NET"
  docker start "$NGINX" >/dev/null 2>&1 || true
  # незапущенный Nginx (например, порт был занят) удаляем, switch создаст его заново
  if docker inspect "$NGINX" >/dev/null 2>&1 &&
     [ "$(docker inspect -f '{{.State.Running}}' "$NGINX")" != true ]; then
    docker rm -f "$NGINX"
  fi
  active="$(active_color)"
  if [ "$active" = blue ]; then new=green; else new=blue; fi
  echo "Активно: ${active:-нет}. Выкладываем в: $new"
  docker rm -f "app-$new" >/dev/null 2>&1 || true
  docker run -d --name "app-$new" --network "$NET" --restart unless-stopped \
    -e COLOR="$new" -e BROKEN="${BREAK_APP:-false}" "$image"
  echo "$new" > "$STATE"
}

check() {
  local new; new="$(cat "$STATE")"
  for i in $(seq 1 10); do
    if docker exec "app-$new" python -c \
      "import urllib.request as u; u.urlopen('http://localhost:8000/health', timeout=2)" 2>/dev/null; then
      echo "app-$new прошёл проверку"
      return 0
    fi
    echo "Попытка $i/10: app-$new не готов"
    sleep 2
  done
  docker logs --tail 20 "app-$new" || true
  docker rm -f "app-$new"
  echo "ОШИБКА: новая версия неисправна, трафик не переключался"
  return 1
}

switch() {
  local new tmp first=false
  new="$(cat "$STATE")"
  tmp="$(mktemp -d)"
  mkdir "$tmp/new" "$tmp/old"
  cp nginx/default.conf "$tmp/new/"
  printf 'upstream app {\n    server app-%s:8000;\n}\n' "$new" > "$tmp/new/upstream.conf"

  if ! docker inspect "$NGINX" >/dev/null 2>&1; then
    first=true
    docker create --name "$NGINX" --network "$NET" --restart unless-stopped \
      -p "$PORT:80" nginx:1.27-alpine >/dev/null
  else
    docker cp "$NGINX:/etc/nginx/conf.d/." "$tmp/old/"      # копия для отката
  fi

  docker cp "$tmp/new/." "$NGINX:/etc/nginx/conf.d/"
  if $first && ! docker start "$NGINX" >/dev/null; then
    docker rm -f "$NGINX"
    rm -rf "$tmp"
    echo "ОШИБКА: Nginx не запустился. Проверьте, свободен ли порт $PORT"
    return 1
  fi

  # nginx -t проверяет конфиг, reload применяет его без обрыва соединений
  # при первом запуске Nginx только что стартовал с новым конфигом, reload не нужен
  if docker exec "$NGINX" nginx -t && { $first || docker exec "$NGINX" nginx -s reload; }; then
    for i in $(seq 1 10); do
      if docker exec "$NGINX" wget -qO- http://127.0.0.1/ 2>/dev/null | grep -q "color=$new"; then
        echo "Трафик переключён на $new"
        rm -rf "$tmp"
        return 0
      fi
      sleep 1
    done
  fi

  echo "ОШИБКА при переключении, откат"
  if $first; then
    docker rm -f "$NGINX"
  else
    docker cp "$tmp/old/." "$NGINX:/etc/nginx/conf.d/"
    docker exec "$NGINX" nginx -s reload
  fi
  rm -rf "$tmp"
  return 1
}

case "${1:-}" in
  deploy) deploy "$2" ;;
  check)  check ;;
  switch) switch ;;
  *) echo "Использование: $0 deploy <образ> | check | switch"; exit 2 ;;
esac
