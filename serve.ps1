param([switch]$LocalTest)
$ErrorActionPreference = 'Stop'
$body=[IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'index.html'))
if(!$LocalTest){$ips=@(Get-NetIPConfiguration | Where-Object {$_.IPv4DefaultGateway -and $_.NetAdapter.Status -eq 'Up'} | ForEach-Object {$_.IPv4Address.IPAddress} | Where-Object {$_ -match '^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.)'})
}else{$ips=@('127.0.0.1')}
if(!$ips.Count){throw '未找到私人局域网地址。请连接可信的 Wi-Fi。'}
$ip=$ips[0]
$server=[Net.Sockets.TcpListener]::new([Net.IPAddress]::Parse($ip),0)
try{
 $server.Start()
 $port=$server.LocalEndpoint.Port
 Write-Host "PODPOD LIVE    http://${ip}:$port/" -ForegroundColor Cyan
 Write-Host '请在同一私人 Wi-Fi 下用手机浏览器打开以上地址。关闭窗口即停止分享。'
 while($true){
  $client=$server.AcceptTcpClient()
  try{
   $client.ReceiveTimeout=2500
   $client.SendTimeout=10000
   $stream=$client.GetStream()
   $reader=[IO.StreamReader]::new($stream,[Text.Encoding]::ASCII)
   $line=$reader.ReadLine()
   if($line -notmatch '^GET /(?:index\.html)? HTTP/1\.[01]$'){continue}
   for($j=0;$j -lt 80;$j++){if(!$reader.ReadLine()){break}}
   $header=[Text.Encoding]::ASCII.GetBytes("HTTP/1.1 200 OK`r`nContent-Type: text/html; charset=utf-8`r`nContent-Length: $($body.Length)`r`nCache-Control: no-store`r`nConnection: close`r`n`r`n")
   $stream.Write($header,0,$header.Length)
   $stream.Write($body,0,$body.Length)
  }catch{}finally{$client.Close()}
  if($LocalTest){break}
 }
}finally{$server.Stop()}

