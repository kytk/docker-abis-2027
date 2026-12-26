#!/bin/bash
# start_lin4neuro.sh - Start the ABiS Lin4Neuro container and open it in a browser.
# Usage: 2_Start_Lin4Neuro.sh [share-folder]
#        2_Start_Lin4Neuro_GPU.sh [share-folder]   (sets ABIS_GPU=1)
# A fresh container is created each time (--rm); all work must be saved in the
# share folder, which is given again on every start.

# shellcheck source=common.sh
. "$(dirname "$0")/common.sh"

# GPU mode: "--gpus all" is added to docker run. Set by 2_Start_Lin4Neuro_GPU.sh.
GPU_MODE="false"
[ "${ABIS_GPU:-0}" = "1" ] && GPU_MODE="true"

if [ "$GPU_MODE" = "true" ]; then
  write_title "ABiS Lin4Neuro - 起動 (GPU)"
else
  write_title "ABiS Lin4Neuro - 起動"
fi

# ---------------------------------------------------------------------------
# [1] Docker engine
# ---------------------------------------------------------------------------
write_step "Docker を確認しています..."
if ! confirm_docker_ready; then
  finish "Docker の準備ができていません。上のメッセージをご確認ください。" 1
fi

if [ "$GPU_MODE" = "true" ]; then
  write_step "GPU を確認しています..."
  if ! test_gpu_ready; then
    finish "GPU を使う準備ができていません。" 1
  fi
  host_gpu_names | while IFS= read -r g; do write_ok "$g"; done
fi

# ---------------------------------------------------------------------------
# [2] Container image (never pulled here - that is 1_Download_Image)
# ---------------------------------------------------------------------------
write_step "イメージ ${IMAGE_NAME} を確認しています..."
if ! test_image_exists; then
  write_block "チュートリアル用のイメージがまだこの PC にありません:
  ${IMAGE_NAME}

先に「1_Download_Image.sh」を実行してください。
ダウンロード量は ${IMAGE_SIZE_TEXT}、所要時間は ${IMAGE_TIME_TEXT} です。"
  finish "イメージが見つかりません。" 1
fi
write_ok "イメージを確認しました。"

# ---------------------------------------------------------------------------
# [3] Existing container
# ---------------------------------------------------------------------------
STATE="$(get_container_state)"

if [ "$STATE" = "running" ]; then
  write_ok "Lin4Neuro はすでに起動しています。接続し直します。"
  write_info "別の共有フォルダを使いたい場合は、先に「3_Stop_Lin4Neuro.sh」を実行してください。"
  # The GPU is fixed when the container is created; reconnecting cannot add
  # or remove it.
  if [ "$GPU_MODE" = "true" ] && ! container_has_gpu; then
    write_warn "起動中の Lin4Neuro は GPU なしで起動されています。GPU を使うには、"
    write_warn "「3_Stop_Lin4Neuro.sh」で終了してから、もう一度このスクリプトを実行してください。"
  elif [ "$GPU_MODE" = "false" ] && container_has_gpu; then
    write_info "起動中の Lin4Neuro は GPU ありで起動されています (そのまま使えます)。"
  fi
  if ! wait_for_healthy; then
    show_container_log
    finish "デスクトップが応答しません。「3_Stop_Lin4Neuro.sh」を実行してから起動し直してください。" 1
  fi
  open_lin4neuro
  finish "" 0
fi

if [ -n "$STATE" ]; then
  remove_leftover_container
fi

# ---------------------------------------------------------------------------
# [4] Share folder: the argument if given, otherwise asked on the terminal
# ---------------------------------------------------------------------------
write_step "共有フォルダを確認しています..."
write_info "残しておきたいものは、すべてこのフォルダの中に保存してください。"

SHARE_PATH=""
CANDIDATE="${1:-}"
[ -n "$CANDIDATE" ] && CANDIDATE="$(expand_tilde "$CANDIDATE")"
while [ -z "$SHARE_PATH" ]; do
  if [ -z "$CANDIDATE" ]; then
    CANDIDATE="$(read_share_folder)"
    if [ -z "$CANDIDATE" ]; then
      finish "キャンセルしました。Lin4Neuro は起動していません。" 0
    fi
  fi
  SHARE_PATH="$(test_share_folder "$CANDIDATE")"
  CANDIDATE=""   # on failure, ask again
done
write_ok "共有フォルダ: $SHARE_PATH"

# ---------------------------------------------------------------------------
# [5] Start the container
# ---------------------------------------------------------------------------
write_step "Lin4Neuro を起動しています..."

GPU_ARGS=()
[ "$GPU_MODE" = "true" ] && GPU_ARGS=(--gpus all)

printf '\n%s    docker run -d --rm --name %s --platform %s --shm-size %s %s-v "%s:%s" -p 127.0.0.1:%s:%s %s%s\n\n' \
  "$C_GRAY" "$CONTAINER_NAME" "$PLATFORM" "$SHM_SIZE" "${GPU_ARGS[*]:+${GPU_ARGS[*]} }" \
  "$SHARE_PATH" "$CONTAINER_SHARE" "$HOST_PORT" "$CONTAINER_PORT" "$IMAGE_NAME" "$C_OFF"

if ! docker run -d --rm \
      --name "$CONTAINER_NAME" \
      --platform "$PLATFORM" \
      --shm-size "$SHM_SIZE" \
      ${GPU_ARGS[@]+"${GPU_ARGS[@]}"} \
      -v "${SHARE_PATH}:${CONTAINER_SHARE}" \
      -p "127.0.0.1:${HOST_PORT}:${CONTAINER_PORT}" \
      "$IMAGE_NAME" >/dev/null; then
  if [ "$GPU_MODE" = "true" ]; then
    write_block "Lin4Neuro を GPU ありで起動できませんでした。上のエラーメッセージをご確認ください。

「could not select device driver」と出ている場合は、NVIDIA Container Toolkit が
Docker に設定されていません。次を実行してから、もう一度お試しください:
  sudo nvidia-ctk runtime configure --runtime=docker
  sudo systemctl restart docker

GPU を使わない場合は「2_Start_Lin4Neuro.sh」で起動してください。"
  else
    write_block "Lin4Neuro を起動できませんでした。上のエラーメッセージをご確認ください。

よくある原因:
  - ポート ${HOST_PORT} を別のプログラムが使っている
  - ディスクの空き容量が足りない
  - 外付けドライブが取り外されている"
  fi
  finish "docker run に失敗しました。" 1
fi
write_ok "コンテナを起動しました。"

# ---------------------------------------------------------------------------
# [6] Wait until the desktop is ready
# ---------------------------------------------------------------------------
if ! wait_for_healthy; then
  show_container_log
  write_block "Lin4Neuro のデスクトップが ${CONTAINER_READY_TIMEOUT} 秒以内に起動しませんでした。
上のコンテナのログ (最後の 50 行) をチュートリアルのチャットに貼り付けてください。"
  finish "起動がタイムアウトしました。" 1
fi

# ---------------------------------------------------------------------------
# [7] Open the browser
# ---------------------------------------------------------------------------
open_lin4neuro

printf '\n'
write_ok "Lin4Neuro の準備ができました。"
write_info "共有フォルダは Lin4Neuro の中では ${CONTAINER_SHARE} です。"
if [ "$GPU_MODE" = "true" ]; then
  # The container is up, so the GPU really reached it if nvidia-smi works there.
  if CONTAINER_GPUS="$(docker exec "$CONTAINER_NAME" nvidia-smi -L 2>/dev/null)" && [ -n "$CONTAINER_GPUS" ]; then
    write_ok "Lin4Neuro の中から GPU が見えています:"
    printf '%s\n' "$CONTAINER_GPUS" | sed 's/ *(UUID:.*//' | while IFS= read -r g; do write_info "  $g"; done
    write_info "GPU を使うコマンド: ${GPU_TOOLS_TEXT}"
  else
    write_warn "Lin4Neuro の中から GPU が見えません (nvidia-smi が動きません)。GPU なしで動作しています。"
  fi
fi
write_warn "作業したファイルは必ず共有フォルダの中に保存してください。"
write_warn "ブラウザを閉じても Lin4Neuro は止まりません。終了するときは「3_Stop_Lin4Neuro.sh」を実行してください。"
write_info "コマンドで作業するときは「2_Use_Terminal.sh」でターミナルを開けます。"
finish "" 0
