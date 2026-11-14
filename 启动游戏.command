#!/bin/bash
# 双击运行：启动本地游戏服务器并打开浏览器
# 关闭本终端窗口即停止服务器，不会常驻后台
cd "$(dirname "$0")" || exit 1
PORT=8123
URL="http://127.0.0.1:$PORT/index.html"

# 1 秒后打开浏览器（等服务器就绪）
( sleep 1; open "$URL" >/dev/null 2>&1 ) &

# 若服务器已在运行（比如上次窗口没关），直接复用，不重复启动
if curl --noproxy '*' -s -o /dev/null --connect-timeout 1 "http://127.0.0.1:$PORT/index.html"; then
  echo "检测到游戏服务器已在运行，已为你打开游戏页面。"
  wait
  exit 0
fi

echo "=============================================="
echo "  WebFcGame 游戏服务器运行中（仅本机可访问）"
echo "  浏览器已自动打开游戏页面"
echo "  玩完直接关闭本窗口即可，不会常驻后台"
echo "=============================================="
exec python3 -m http.server $PORT --bind 127.0.0.1
