param(
    [int]$FramesPerVideo = 120
)

$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName PresentationCore,PresentationFramework,WindowsBase

$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$videos = @(
    @{ Path = Join-Path $root 'inici.mp4'; Folder = Join-Path $root 'frames\inici' },
    @{ Path = Join-Path $root 'entra_aigua.mp4'; Folder = Join-Path $root 'frames\entra_aigua' },
    @{ Path = Join-Path $root 'entra_cova.mp4'; Folder = Join-Path $root 'frames\entra_cova' },
    @{ Path = Join-Path $root 'aguantant_temps.mp4'; Folder = Join-Path $root 'frames\aguantant_temps' }
)

function Ensure-Folder {
    param([string]$Path)

    if (-not (Test-Path $Path)) {
        New-Item -ItemType Directory -Path $Path | Out-Null
    }
}

function Wait-ForMedia {
    param(
        [System.Windows.Media.MediaPlayer]$Player,
        [int]$TimeoutSeconds = 30
    )

    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.Elapsed.TotalSeconds -lt $TimeoutSeconds) {
        if ($Player.NaturalDuration.HasTimeSpan -and $Player.NaturalVideoWidth -gt 0 -and $Player.NaturalVideoHeight -gt 0) {
            return
        }

        [System.Windows.Threading.Dispatcher]::CurrentDispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::Background)
        Start-Sleep -Milliseconds 100
    }

    throw 'Timeout esperando a que el vídeo esté listo.'
}

function Save-Frame {
    param(
        [System.Windows.Media.MediaPlayer]$Player,
        [int]$Width,
        [int]$Height,
        [string]$TargetPath
    )

    $visual = New-Object System.Windows.Media.DrawingVisual
    $context = $visual.RenderOpen()
    $context.DrawVideo($Player, [System.Windows.Rect]::new(0, 0, $Width, $Height))
    $context.Close()

    $bitmap = New-Object System.Windows.Media.Imaging.RenderTargetBitmap($Width, $Height, 96, 96, [System.Windows.Media.PixelFormats]::Pbgra32)
    $bitmap.Render($visual)

    $encoder = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
    $encoder.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($bitmap))

    $stream = [System.IO.File]::Open($TargetPath, [System.IO.FileMode]::Create)
    try {
        $encoder.Save($stream)
    }
    finally {
        $stream.Dispose()
    }
}

foreach ($video in $videos) {
    if (-not (Test-Path $video.Path)) {
        Write-Host "Warning: no existe $($video.Path), se omite"
        continue
    }

    Ensure-Folder -Path $video.Folder

    $player = New-Object System.Windows.Media.MediaPlayer
    $player.Volume = 0
    $player.ScrubbingEnabled = $true
    $player.Open([Uri]::new($video.Path))

    $openedSw = [System.Diagnostics.Stopwatch]::StartNew()
    while (-not $player.NaturalDuration.HasTimeSpan) {
        if ($openedSw.Elapsed.TotalSeconds -gt 30) {
            throw "No se pudo abrir el vídeo: $($video.Path)"
        }

        [System.Windows.Threading.Dispatcher]::CurrentDispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::Background)
        Start-Sleep -Milliseconds 100
    }

    Wait-ForMedia -Player $player

    $duration = $player.NaturalDuration.TimeSpan
    $width = [Math]::Max(1, $player.NaturalVideoWidth)
    $height = [Math]::Max(1, $player.NaturalVideoHeight)

    Write-Host "Extrayendo $($video.Path) -> $($video.Folder) ($width x $height, $FramesPerVideo frames)"

    $frameDelay = [Math]::Max(90, [int]($duration.TotalMilliseconds / [double]$FramesPerVideo))

    for ($i = 0; $i -lt $FramesPerVideo; $i++) {
        $ratio = if ($FramesPerVideo -le 1) { 0 } else { ($i + 0.5) / [double]$FramesPerVideo }
        $player.Pause()
        $player.Position = [TimeSpan]::FromSeconds($duration.TotalSeconds * $ratio)

        [System.Windows.Threading.Dispatcher]::CurrentDispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::Render)
        Start-Sleep -Milliseconds $frameDelay
        [System.Windows.Threading.Dispatcher]::CurrentDispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::Render)

        $target = Join-Path $video.Folder ('{0:0000}.png' -f ($i + 1))
        Save-Frame -Player $player -Width $width -Height $height -TargetPath $target
    }

    $player.Close()
}

Write-Host 'Done.'