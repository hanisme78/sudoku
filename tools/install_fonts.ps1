$ErrorActionPreference = 'Stop'
Set-Location (Split-Path -Parent $PSScriptRoot)
New-Item -ItemType Directory -Force assets/fonts | Out-Null
Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/orioncactus/pretendard/v1.3.9/packages/pretendard/dist/public/static/Pretendard-Regular.otf' -OutFile 'assets/fonts/Pretendard-Regular.otf'
Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/orioncactus/pretendard/v1.3.9/packages/pretendard/dist/public/static/Pretendard-Bold.otf' -OutFile 'assets/fonts/Pretendard-Bold.otf'
Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/orioncactus/pretendard/v1.3.9/LICENSE' -OutFile 'assets/fonts/OFL-Pretendard.txt'
Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/google/fonts/main/ofl/roboto/Roboto%5Bwdth,wght%5D.ttf' -OutFile 'assets/fonts/Roboto.ttf'
Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/google/fonts/main/ofl/roboto/OFL.txt' -OutFile 'assets/fonts/OFL-Roboto.txt'
python tools/prepare_offline_fonts.py
if ($LASTEXITCODE -ne 0) { throw 'Font registration failed' }
flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed' }
