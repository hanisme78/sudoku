$ErrorActionPreference = 'Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
New-Item -ItemType Directory -Force assets/fonts | Out-Null
Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/notofonts/noto-cjk/main/Sans/OTF/Korean/NotoSansCJKkr-Regular.otf' -OutFile 'assets/fonts/NotoSansKR-Regular.otf'
Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/notofonts/noto-cjk/main/Sans/OTF/Korean/NotoSansCJKkr-Bold.otf' -OutFile 'assets/fonts/NotoSansKR-Bold.otf'
Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/notofonts/noto-cjk/main/Sans/LICENSE' -OutFile 'assets/fonts/OFL.txt'
Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/google/fonts/main/ofl/roboto/Roboto%5Bwdth,wght%5D.ttf' -OutFile 'assets/fonts/Roboto.ttf'
Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/google/fonts/main/ofl/roboto/OFL.txt' -OutFile 'assets/fonts/OFL-Roboto.txt'
python tools/prepare_offline_fonts.py
if ($LASTEXITCODE -ne 0) { throw 'Font registration failed' }
flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed' }
