$ErrorActionPreference = "Stop"

$project = "D:\Flutter\studio_self_photo"
$source = Join-Path $project "laravel-admin"

$volume = "studio-self-photo-laravel-fast"

Write-Host "Memulai sinkronisasi Laravel..."

if (-not (Test-Path $source)) {
    throw "Folder Laravel tidak ditemukan."
}

$archive = Join-Path $env:TEMP "studio-laravel-sync.tar"

try {
    Push-Location $source

    try {
        tar -cf $archive `
            --exclude=vendor `
            --exclude=node_modules `
            --exclude=.git `
            --exclude=.env `
            --exclude=storage `
            --exclude=bootstrap/cache `
            .

        if ($LASTEXITCODE -ne 0) {
            throw "Gagal membuat arsip Laravel."
        }
    }
    finally {
        Pop-Location
    }

    docker run --rm `
        --mount "type=volume,source=$volume,target=/target" `
        --mount "type=bind,source=$archive,target=/sync.tar,readonly" `
        alpine:3.20 sh -c 'cd /target && tar xf /sync.tar'

    if ($LASTEXITCODE -ne 0) {
        throw "Gagal menyalin perubahan ke Docker volume."
    }

    Write-Host "Sinkronisasi Laravel selesai!" -ForegroundColor Green
}
finally {
    if (Test-Path $archive) {
        Remove-Item $archive -Force
    }
}
