#!/bin/bash
# 双击此文件：启动 WebFcGame 本地服务器（独立于终端运行）并打开浏览器
DIR="$(cd "$(dirname "$0")" && pwd)"
PORT=8123
LOG="$DIR/server.log"

server_ok() {
  # --noproxy：本机地址不走系统/终端代理（7890 等），避免代理软件没开时误判
  curl --noproxy '*' -s -o /dev/null --connect-timeout 1 "http://127.0.0.1:$PORT/index.html"
}

if ! server_ok; then
  # nohup + disown：让服务器脱离本终端窗口，关窗口也不会被杀
  nohup python3 -m http.server $PORT --directory "$DIR" >"$LOG" 2>&1 &
  disown
  # 最多等 5 秒确认启动成功
  for i in $(seq 1 10); do
    sleep 0.5
    server_ok && break
  done
fi

if server_ok; then
  open "http://127.0.0.1:$PORT/index.html"
else
  osascript -e 'display alert "启动失败" message "本地服务器未能启动，详情见项目目录里的 server.log"'
fi
