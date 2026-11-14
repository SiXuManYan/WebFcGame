# WebFcGame 本地游戏服务器（Windows）
# 仅监听 127.0.0.1，不上传任何数据；关闭本窗口即停止，不会常驻后台
$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$port = 8123
$url  = "http://127.0.0.1:$port/index.html"

$mime = @{
  '.html' = 'text/html; charset=utf-8'
  '.js'   = 'application/javascript'
  '.css'  = 'text/css'
  '.png'  = 'image/png'
  '.jpg'  = 'image/jpeg'
  '.gif'  = 'image/gif'
  '.ico'  = 'image/x-icon'
  '.nes'  = 'application/octet-stream'
  '.nez'  = 'application/octet-stream'
  '.fds'  = 'application/octet-stream'
  '.zip'  = 'application/zip'
  '.json' = 'application/json'
  '.wasm' = 'application/wasm'
  '.data' = 'application/octet-stream'
}

$listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, $port)
try {
  $listener.Start()
} catch {
  Write-Host "端口 $port 已被占用（游戏服务器可能已在运行），直接打开浏览器..."
  Start-Process $url
  exit
}

Write-Host "=============================================="
Write-Host "  WebFcGame 游戏服务器运行中（仅本机可访问）"
Write-Host "  浏览器即将自动打开游戏页面"
Write-Host "  玩完直接关闭本窗口即可，不会常驻后台"
Write-Host "=============================================="

# 等监听就绪后再打开浏览器
Start-Sleep -Milliseconds 800
Start-Process $url

$fullRoot = (Get-Item $root).FullName

while ($true) {
  try {
    $client = $listener.AcceptTcpClient()
    $stream = $client.GetStream()
    $stream.ReadTimeout = 5000

    # 读取请求头（直到空行）
    $buffer = New-Object byte[] 8192
    $sb = New-Object System.Text.StringBuilder
    do {
      $n = $stream.Read($buffer, 0, $buffer.Length)
      if ($n -le 0) { break }
      [void]$sb.Append([System.Text.Encoding]::ASCII.GetString($buffer, 0, $n))
    } while (-not $sb.ToString().Contains("`r`n`r`n") -and $sb.Length -lt 16384)

    $request = $sb.ToString()
    $firstLine = ($request -split "`r`n")[0]
    $parts = $firstLine -split ' '
    if ($parts.Count -lt 2) { $client.Close(); continue }
    $method = $parts[0]
    $rawPath = $parts[1]

    if ($method -ne 'GET') {
      $body = [System.Text.Encoding]::ASCII.GetBytes("405 Method Not Allowed")
      $stream.Write($body, 0, $body.Length)
      $client.Close(); continue
    }

    # 去掉查询参数并解码
    $path = ($rawPath -split '\?')[0]
    $path = [System.Uri]::UnescapeDataString($path)
    if ($path -eq '/') { $path = '/index.html' }

    $file = Join-Path $root ($path.Replace('/', '\'))
    $resolved = [System.IO.Path]::GetFullPath($file)
    if (-not $resolved.StartsWith($fullRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
      $client.Close(); continue
    }

    if (Test-Path $resolved -PathType Leaf) {
      $ext = [System.IO.Path]::GetExtension($resolved).ToLower()
      $contentType = 'application/octet-stream'
      if ($mime.ContainsKey($ext)) { $contentType = $mime[$ext] }
      $bytes = [System.IO.File]::ReadAllBytes($resolved)
      $header = "HTTP/1.1 200 OK`r`nContent-Type: $contentType`r`nContent-Length: $($bytes.Length)`r`nConnection: close`r`n`r`n"
      $headBytes = [System.Text.Encoding]::ASCII.GetBytes($header)
      $stream.Write($headBytes, 0, $headBytes.Length)
      $stream.Write($bytes, 0, $bytes.Length)
    } else {
      $body = [System.Text.Encoding]::ASCII.GetBytes("404 Not Found")
      $header = "HTTP/1.1 404 Not Found`r`nContent-Type: text/plain`r`nContent-Length: $($body.Length)`r`nConnection: close`r`n`r`n"
      $headBytes = [System.Text.Encoding]::ASCII.GetBytes($header)
      $stream.Write($headBytes, 0, $headBytes.Length)
      $stream.Write($body, 0, $body.Length)
    }
    $stream.Close()
    $client.Close()
  } catch {
    # 单个请求出错不影响整体服务
    try { $client.Close() } catch {}
  }
}
