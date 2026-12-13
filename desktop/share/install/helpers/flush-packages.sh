# Install hardware packages queued by hardware leaves, then enable any services
# whose unit files were queued alongside them.
if [[ -n ${SUSHI_PKG_QUEUE_FILE:-} && -s $SUSHI_PKG_QUEUE_FILE ]]; then
  SUSHI_PKG_DEFER=0 sushi-pkg-add
fi

if [[ -n ${SUSHI_SERVICE_QUEUE_FILE:-} && -s $SUSHI_SERVICE_QUEUE_FILE ]]; then
  services=()
  declare -A seen_services=()
  while IFS= read -r service; do
    [[ -n $service && -z ${seen_services[$service]+x} ]] || continue
    seen_services[$service]=1
    services+=("$service")
  done <"$SUSHI_SERVICE_QUEUE_FILE"

  if (( ${#services[@]} > 0 )); then
    if (( EUID == 0 )); then
      systemctl enable "${services[@]}"
    else
      sudo systemctl enable "${services[@]}"
    fi
  fi
  : >"$SUSHI_SERVICE_QUEUE_FILE"
fi
