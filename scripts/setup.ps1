#!/usr/bin/env pwsh

Write-Host "Setting up COVID-19 Analysis Project..." -ForegroundColor Green
Write-Host "======================================" -ForegroundColor Green

# Создание структуры папок
Write-Host "Creating directory structure..." -ForegroundColor Yellow
$folders = @("data", "src", "docker", "scripts", "results")
foreach ($folder in $folders) {
    New-Item -ItemType Directory -Force -Path $folder | Out-Null
    Write-Host "  Created: $folder"
}

# Копирование файлов (предполагается, что файлы уже созданы)
Write-Host "`nCreating project files..." -ForegroundColor Yellow

# Проверка наличия файлов
$requiredFiles = @(
    "src/config.py",
    "src/analysis.py",
    "docker/Dockerfile",
    "docker/docker-compose.yml",
    "requirements.txt",
    "scripts/run_analysis.ps1"
)

foreach ($file in $requiredFiles) {
    if (-not (Test-Path $file)) {
        Write-Host "  Warning: $file not found. Please create it." -ForegroundColor Red
    } else {
        Write-Host "  Found: $file"
    }
}

Write-Host "`nSetup complete!" -ForegroundColor Green
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "1. Place your COVID-19 data file in the 'data' folder or use the copy-data action"
Write-Host "2. Run the analysis: .\scripts\run_analysis.ps1 -Action all -DataPath <your-data-path>"
Write-Host "3. View results in the 'results' folder"