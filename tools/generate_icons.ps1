Add-Type -AssemblyName System.Drawing

function Create-RoundedRectPath([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $path.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $path.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    return $path
}

function Render-PawketsIcon([int]$size, [string]$destPath) {
    $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.Clear([System.Drawing.Color]::Transparent)

    [float]$s = $size

    # 1. Badge Squircle
    $inset = [Math]::Max(1.0, $s * 0.03)
    $badgeW = $s - ($inset * 2)
    $badgeR = $s * 0.22
    $badgePath = Create-RoundedRectPath $inset $inset $badgeW $badgeW $badgeR

    $gradBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        (New-Object System.Drawing.PointF(0, 0)),
        (New-Object System.Drawing.PointF($s, $s)),
        [System.Drawing.Color]::FromArgb(255, 34, 109, 70),
        [System.Drawing.Color]::FromArgb(255, 18, 67, 41)
    )
    $g.FillPath($gradBrush, $badgePath)

    # Rim highlight
    $rimPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(65, 255, 255, 255), [Math]::Max(1.0, $s * 0.015))
    $g.DrawPath($rimPen, $badgePath)

    # 2. Ambient center glow
    $glowBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(35, 255, 255, 255))
    $g.FillEllipse($glowBrush, [float]($s * 0.22), [float]($s * 0.18), [float]($s * 0.56), [float]($s * 0.56))

    # 3. Companion Ears
    $whiteBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $earL = New-Object System.Drawing.Drawing2D.GraphicsPath
    $earL.AddBezier([float]($s*0.28), [float]($s*0.48), [float]($s*0.21), [float]($s*0.37), [float]($s*0.19), [float]($s*0.24), [float]($s*0.23), [float]($s*0.22))
    $earL.AddBezier([float]($s*0.23), [float]($s*0.22), [float]($s*0.30), [float]($s*0.22), [float]($s*0.37), [float]($s*0.31), [float]($s*0.39), [float]($s*0.39))
    $earL.CloseFigure()
    $g.FillPath($whiteBrush, $earL)

    $earR = New-Object System.Drawing.Drawing2D.GraphicsPath
    $earR.AddBezier([float]($s*0.72), [float]($s*0.48), [float]($s*0.79), [float]($s*0.37), [float]($s*0.81), [float]($s*0.24), [float]($s*0.77), [float]($s*0.22))
    $earR.AddBezier([float]($s*0.77), [float]($s*0.22), [float]($s*0.70), [float]($s*0.22), [float]($s*0.63), [float]($s*0.31), [float]($s*0.61), [float]($s*0.39))
    $earR.CloseFigure()
    $g.FillPath($whiteBrush, $earR)

    # Inner ear blush
    $innerEarBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 252, 165, 165))
    $innerL = New-Object System.Drawing.Drawing2D.GraphicsPath
    $innerL.AddBezier([float]($s*0.29), [float]($s*0.44), [float]($s*0.24), [float]($s*0.36), [float]($s*0.23), [float]($s*0.27), [float]($s*0.25), [float]($s*0.26))
    $innerL.AddBezier([float]($s*0.25), [float]($s*0.26), [float]($s*0.30), [float]($s*0.26), [float]($s*0.34), [float]($s*0.33), [float]($s*0.36), [float]($s*0.39))
    $innerL.CloseFigure()
    $g.FillPath($innerEarBrush, $innerL)

    $innerR = New-Object System.Drawing.Drawing2D.GraphicsPath
    $innerR.AddBezier([float]($s*0.71), [float]($s*0.44), [float]($s*0.76), [float]($s*0.36), [float]($s*0.77), [float]($s*0.27), [float]($s*0.75), [float]($s*0.26))
    $innerR.AddBezier([float]($s*0.75), [float]($s*0.26), [float]($s*0.70), [float]($s*0.26), [float]($s*0.66), [float]($s*0.33), [float]($s*0.64), [float]($s*0.39))
    $innerR.CloseFigure()
    $g.FillPath($innerEarBrush, $innerR)

    # 4. Companion Head
    $headPath = Create-RoundedRectPath ([float]($s*0.23)) ([float]($s*0.35)) ([float]($s*0.54)) ([float]($s*0.43)) ([float]($s*0.21))
    $g.FillPath($whiteBrush, $headPath)

    # 5. Habit Growth Sprout
    $sproutStemPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 74, 222, 128), [Math]::Max(1.5, $s * 0.03))
    $sproutStemPen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $sproutStemPen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $g.DrawLine($sproutStemPen, [float]($s*0.50), [float]($s*0.35), [float]($s*0.50), [float]($s*0.24))

    $leafLBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 74, 222, 128))
    $leafL = New-Object System.Drawing.Drawing2D.GraphicsPath
    $leafL.AddBezier([float]($s*0.50), [float]($s*0.26), [float]($s*0.43), [float]($s*0.24), [float]($s*0.38), [float]($s*0.19), [float]($s*0.40), [float]($s*0.16))
    $leafL.AddBezier([float]($s*0.40), [float]($s*0.16), [float]($s*0.46), [float]($s*0.17), [float]($s*0.50), [float]($s*0.22), [float]($s*0.50), [float]($s*0.26))
    $leafL.CloseFigure()
    $g.FillPath($leafLBrush, $leafL)

    $leafRBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 250, 204, 21))
    $leafR = New-Object System.Drawing.Drawing2D.GraphicsPath
    $leafR.AddBezier([float]($s*0.50), [float]($s*0.26), [float]($s*0.57), [float]($s*0.24), [float]($s*0.62), [float]($s*0.19), [float]($s*0.60), [float]($s*0.16))
    $leafR.AddBezier([float]($s*0.60), [float]($s*0.16), [float]($s*0.54), [float]($s*0.17), [float]($s*0.50), [float]($s*0.22), [float]($s*0.50), [float]($s*0.26))
    $leafR.CloseFigure()
    $g.FillPath($leafRBrush, $leafR)

    # 6. Face Details (Joyful eyes, nose, mouth)
    $inkPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 23, 56, 36), [Math]::Max(1.2, $s * 0.032))
    $inkPen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $inkPen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    
    # Left eye
    $eyeL = New-Object System.Drawing.Drawing2D.GraphicsPath
    $eyeL.AddBezier([float]($s*0.36), [float]($s*0.56), [float]($s*0.39), [float]($s*0.51), [float]($s*0.43), [float]($s*0.51), [float]($s*0.46), [float]($s*0.56))
    $g.DrawPath($inkPen, $eyeL)

    # Right eye
    $eyeR = New-Object System.Drawing.Drawing2D.GraphicsPath
    $eyeR.AddBezier([float]($s*0.54), [float]($s*0.56), [float]($s*0.57), [float]($s*0.51), [float]($s*0.61), [float]($s*0.51), [float]($s*0.64), [float]($s*0.56))
    $g.DrawPath($inkPen, $eyeR)

    # Nose
    $inkBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 23, 56, 36))
    $nosePts = @(
        (New-Object System.Drawing.PointF([float]($s*0.475), [float]($s*0.60))),
        (New-Object System.Drawing.PointF([float]($s*0.525), [float]($s*0.60))),
        (New-Object System.Drawing.PointF([float]($s*0.50), [float]($s*0.625)))
    )
    $g.FillPolygon($inkBrush, $nosePts)

    # Smile
    $mouthPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 23, 56, 36), [Math]::Max(1.0, $s * 0.022))
    $mouthPen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $mouthPen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $g.DrawArc($mouthPen, [float]($s*0.44), [float]($s*0.62), [float]($s*0.06), [float]($s*0.04), 0, 180)
    $g.DrawArc($mouthPen, [float]($s*0.50), [float]($s*0.62), [float]($s*0.06), [float]($s*0.04), 0, 180)

    # Blush cheeks
    $blushBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(190, 252, 165, 165))
    $cr = $s * 0.042
    $g.FillEllipse($blushBrush, [float]($s*0.33 - $cr), [float]($s*0.62 - $cr), [float]($cr*2), [float]($cr*2))
    $g.FillEllipse($blushBrush, [float]($s*0.67 - $cr), [float]($s*0.62 - $cr), [float]($cr*2), [float]($cr*2))

    # Paws
    $pawW = $s * 0.12
    $pawH = $s * 0.08
    $g.FillEllipse($whiteBrush, [float]($s*0.33), [float]($s*0.72), [float]$pawW, [float]$pawH)
    $g.FillEllipse($whiteBrush, [float]($s*0.55), [float]($s*0.72), [float]$pawW, [float]$pawH)

    # Sparkle Star
    $starBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 253, 230, 138))
    $sx = $s * 0.80
    $sy = $s * 0.18
    $sr = $s * 0.055
    $starPath = New-Object System.Drawing.Drawing2D.GraphicsPath
    $starPath.AddBezier([float]$sx, [float]($sy - $sr), [float]$sx, [float]$sy, [float]$sx, [float]$sy, [float]($sx + $sr), [float]$sy)
    $starPath.AddBezier([float]($sx + $sr), [float]$sy, [float]$sx, [float]$sy, [float]$sx, [float]$sy, [float]$sx, [float]($sy + $sr))
    $starPath.AddBezier([float]$sx, [float]($sy + $sr), [float]$sx, [float]$sy, [float]$sx, [float]$sy, [float]($sx - $sr), [float]$sy)
    $starPath.AddBezier([float]($sx - $sr), [float]$sy, [float]$sx, [float]$sy, [float]$sx, [float]$sy, [float]$sx, [float]($sy - $sr))
    $starPath.CloseFigure()
    $g.FillPath($starBrush, $starPath)

    # Cleanup
    $g.Dispose()
    $badgePath.Dispose()
    $gradBrush.Dispose()
    $rimPen.Dispose()
    $glowBrush.Dispose()
    $whiteBrush.Dispose()
    $earL.Dispose()
    $earR.Dispose()
    $innerEarBrush.Dispose()
    $innerL.Dispose()
    $innerR.Dispose()
    $headPath.Dispose()
    $sproutStemPen.Dispose()
    $leafLBrush.Dispose()
    $leafL.Dispose()
    $leafRBrush.Dispose()
    $leafR.Dispose()
    $inkPen.Dispose()
    $eyeL.Dispose()
    $eyeR.Dispose()
    $inkBrush.Dispose()
    $mouthPen.Dispose()
    $blushBrush.Dispose()
    $starBrush.Dispose()
    $starPath.Dispose()

    $dir = [System.IO.Path]::GetDirectoryName($destPath)
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }

    $bmp.Save($destPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Write-Output "Generated $destPath ($size x $size)"
}

Render-PawketsIcon 48 "android/app/src/main/res/mipmap-mdpi/ic_launcher.png"
Render-PawketsIcon 72 "android/app/src/main/res/mipmap-hdpi/ic_launcher.png"
Render-PawketsIcon 96 "android/app/src/main/res/mipmap-xhdpi/ic_launcher.png"
Render-PawketsIcon 144 "android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png"
Render-PawketsIcon 192 "android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png"
Render-PawketsIcon 512 "android/app/src/main/res/drawable/ic_launcher_512.png"
