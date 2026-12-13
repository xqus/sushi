sushi_log_to_stdout() {
  [[ ${SUSHI_LOG_TO_STDOUT:-} == "1" || -z ${SUSHI_INSTALL_LOG_FILE:-} ]]
}

sushi_log_line() {
  if sushi_log_to_stdout; then
    echo "$1"
  else
    echo "$1" >>"$SUSHI_INSTALL_LOG_FILE"
  fi
}

sushi_log_timestamp() {
  printf -v "$1" '%(%Y-%m-%d %H:%M:%S)T' -1
}

start_install_log() {
  local start_time

  if ! sushi_log_to_stdout; then
    mkdir -p "$(dirname "$SUSHI_INSTALL_LOG_FILE")"
    touch "$SUSHI_INSTALL_LOG_FILE"
    chmod 666 "$SUSHI_INSTALL_LOG_FILE" 2>/dev/null || true
  fi

  sushi_log_timestamp start_time
  export SUSHI_START_TIME="${SUSHI_START_TIME:-$start_time}"
  export SUSHI_START_EPOCH="${SUSHI_START_EPOCH:-$EPOCHSECONDS}"

  sushi_log_line "=== Sushi Setup Started: $SUSHI_START_TIME ==="
}

stop_install_log() {
  local end_time end_epoch duration mins secs
  sushi_log_timestamp end_time
  end_epoch=$EPOCHSECONDS

  sushi_log_line "=== Sushi Setup Completed: $end_time ==="

  if [[ -n ${SUSHI_START_EPOCH:-} ]]; then
    duration=$((end_epoch - SUSHI_START_EPOCH))
    mins=$((duration / 60))
    secs=$((duration % 60))
    sushi_log_line "Sushi setup: ${mins}m ${secs}s"
  fi
}

sushi_leaf_platform() {
  local -n _platform_out="$2"

  case "$1" in
    hardware/amd/* | \
      hardware/intel/* | \
      hardware/apple/* | \
      hardware/asus-rog.sh | \
      hardware/framework16.sh | \
      hardware/framework/qmk-hid.sh | \
      hardware/surface.sh | \
      hardware/asus/fix-asus-ptl-display-backlight.sh | \
      hardware/asus/fix-asus-ptl-b9406-display.sh | \
      hardware/asus/fix-asus-ptl-b9406-touchpad.sh | \
      hardware/asus/fix-z13-touchpad.sh | \
      hardware/hp/fix-hp-zbook-ultra-g3a-sleep.sh | \
      hardware/hp/fix-hp-zbook-ultra-g3a-display.sh | \
      hardware/lenovo/fix-yoga-pro7-bass-speakers.sh | \
      hardware/fix-bcm43xx.sh | \
      hardware/fix-surface-keyboard.sh | \
      user/hardware/asus/fix-audio-mixer.sh | \
      user/hardware/asus/fix-mic.sh | \
      user/hardware/framework/fix-f13-amd-audio-input.sh | \
      user/hardware/dell/xps13-text-scaling.sh)
      _platform_out=x86
      return 0
      ;;
    hardware/gb10/* | \
      hardware/nvidia/dgx-spark-boot.sh)
      _platform_out=aarch64-gb10
      return 0
      ;;
    hardware/n1x.sh | \
      hardware/fix-n1x-gpu-memory.sh | \
      hardware/asus/fix-asus-proart-p14-speakers.sh)
      _platform_out=aarch64-n1x
      return 0
      ;;
    hardware/raspberrypi/*)
      _platform_out=aarch64
      return 0
      ;;
    hardware/qualcomm/* | \
      hardware/anduril/* | \
      hardware/acer/fix-acer-aspire-16-ai-speakers.sh | \
      hardware/acer/fix-acer-aspire-16-ai-boot.sh | \
      hardware/asus/fix-asus-zenbook-a16-speakers.sh | \
      hardware/asus/fix-asus-zenbook-a16-boot.sh | \
      hardware/asus/fix-asus-zenbook-a16-wifi.sh | \
      hardware/asus/fix-asus-zenbook-a16-firmware.sh | \
      hardware/asus/fix-asus-zenbook-14-ux3480qa-audio.sh | \
      hardware/asus/fix-asus-zenbook-14-ux3480qa-boot.sh | \
      hardware/asus/fix-asus-zenbook-14-ux3480qa-power.sh | \
      hardware/asus/fix-asus-zenbook-a14-boot.sh | \
      hardware/asus/fix-asus-proart-pz13-speakers.sh | \
      hardware/asus/fix-asus-vivobook-s15-boot.sh | \
      hardware/asus/fix-asus-vivobook-s16-boot.sh | \
      hardware/hp/fix-hp-omnibook-3-speakers.sh | \
      hardware/hp/fix-hp-omnibook-ultra-14-speakers.sh | \
      hardware/hp/fix-hp-omnibook-x14-boot.sh | \
      hardware/lenovo/fix-lenovo-ideacentre-mini-boot.sh | \
      hardware/lenovo/yoga-slim7x.sh | \
      hardware/lenovo/thinkpad-t14s-camera.sh | \
      hardware/lenovo/ideapad-slim-5x.sh | \
      hardware/microsoft/surface-pro-11.sh | \
      hardware/microsoft/fix-surface-pro-11-boot.sh | \
      hardware/microsoft/surface-laptop-7.sh | \
      hardware/microsoft/surface-laptop8.sh | \
      hardware/samsung/galaxy-book4-edge-14.sh | \
      user/hardware/qualcomm/video-decode.sh)
      _platform_out=aarch64-qualcomm
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

sushi_skip_leaf() {
  local install_root="${SUSHI_INSTALL:-}"
  [[ -n $install_root ]] || return 1
  local rel="${1#"${install_root%/}/"}"
  local required=""

  sushi_leaf_platform "$rel" required || return 1

  if [[ -z ${_sushi_hw_platform:-} ]]; then
    if ! sushi-hw-aarch64; then
      _sushi_hw_platform=x86
    else
      _sushi_hw_platform=$(sushi-hw-platform 2>/dev/null || echo aarch64)
    fi
  fi

  [[ $_sushi_hw_platform != "$required" ]]
}

run_logged() {
  local script="$1"
  local exit_code errexit_was_set=0 ts

  if sushi_skip_leaf "$script"; then
    return 0
  fi

  sushi_log_timestamp ts
  sushi_log_line "[$ts] Starting: $script"

  case $- in
    *e*)
      errexit_was_set=1
      set +e
      ;;
  esac

  local runner=(bash -eE)
  if [[ ${SUSHI_INSTALL_DEBUG:-} == "1" ]]; then
    runner=(bash -x -eE)
  fi

  if sushi_log_to_stdout; then
    PS4='+ ${BASH_SOURCE[0]##*/}:${LINENO}:${FUNCNAME[0]:-main}: ' \
      "${runner[@]}" -c 'source "$1"' bash "$script" </dev/null 2>&1
  else
    PS4='+ ${BASH_SOURCE[0]##*/}:${LINENO}:${FUNCNAME[0]:-main}: ' \
      "${runner[@]}" -c 'source "$1"' bash "$script" </dev/null >>"$SUSHI_INSTALL_LOG_FILE" 2>&1
  fi

  exit_code=$?
  (( errexit_was_set )) && set -e

  sushi_log_timestamp ts
  if (( exit_code == 0 )); then
    sushi_log_line "[$ts] Completed: $script"
  else
    sushi_log_line "[$ts] Failed: $script (exit code: $exit_code)"
  fi

  return $exit_code
}
