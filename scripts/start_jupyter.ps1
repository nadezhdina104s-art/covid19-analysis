#!/usr/bin/env pwsh

# start_jupyter.ps1 - Скрипт для запуска Jupyter

Write-Host "🚀 Запуск Jupyter Notebook с PySpark" -ForegroundColor Green
Write-Host "=====================================" -ForegroundColor Green

# Проверяем, есть ли папка notebooks
if (-not (Test-Path ".\notebooks")) {
    Write-Host "📁 Создаю папку notebooks..." -ForegroundColor Yellow
    New-Item -ItemType Directory -Force -Path ".\notebooks" | Out-Null
}

# Запускаем Jupyter через docker-compose
Write-Host "🐳 Запускаю контейнер с Jupyter..." -ForegroundColor Yellow

# Запускаем в фоновом режиме
docker-compose -f docker/docker-compose.yml up -d jupyter

Write-Host "`n✅ Jupyter запущен!" -ForegroundColor Green
Write-Host "`n📓 Доступ к Jupyter:" -ForegroundColor Cyan
Write-Host "   Откройте в браузере: http://localhost:8888" -ForegroundColor White
Write-Host "   Токен (пароль): covid2024" -ForegroundColor White
Write-Host ""
Write-Host "📊 Spark UI (чтобы видеть выполнение):" -ForegroundColor Cyan
Write-Host "   http://localhost:4040" -ForegroundColor White
Write-Host ""
Write-Host "💡 Команды:" -ForegroundColor Yellow
Write-Host "   Остановить Jupyter: docker-compose -f docker/docker-compose.yml stop jupyter"
Write-Host "   Посмотреть логи: docker-compose -f docker/docker-compose.yml logs jupyter"
Write-Host "   Удалить контейнер: docker-compose -f docker/docker-compose.yml down"