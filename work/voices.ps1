$ErrorActionPreference='Stop'
[Console]::OutputEncoding=[Text.Encoding]::UTF8
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null=[Windows.Media.SpeechSynthesis.SpeechSynthesizer,Windows.Media.SpeechSynthesis,ContentType=WindowsRuntime]
$streamType=[Windows.Media.SpeechSynthesis.SpeechSynthesisStream,Windows.Media.SpeechSynthesis,ContentType=WindowsRuntime]
$conv=[System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1
$lines=Get-Content work/lines.json -Raw -Encoding UTF8 | ConvertFrom-Json
foreach($line in $lines){
  $s=New-Object Windows.Media.SpeechSynthesis.SpeechSynthesizer
  $s.Voice=[Windows.Media.SpeechSynthesis.SpeechSynthesizer]::AllVoices | Where-Object {$_.DisplayName -like ('*'+$line[1])} | Select-Object -First 1
  $task=$conv.MakeGenericMethod($streamType).Invoke($null,@($s.SynthesizeTextToStreamAsync($line[3])))
  $task.Wait()
  $wave=[System.IO.WindowsRuntimeStreamExtensions]::AsStreamForRead($task.Result)
  $out=[IO.File]::Create((Join-Path (Get-Location) ('work/sound/'+$line[0]+'.wav')))
  $wave.CopyTo($out);$out.Close();$wave.Close();$s.Dispose()
  Write-Output $line[0]
}
