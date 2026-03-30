#!/usr/bin/env pwsh

param(
    [string]$Action = "run",
    [string]$DataPath = "C:\Users\User\Downloads"
)

Write-Host "COVID-19 Analysis Tool" -ForegroundColor Green
Write-Host "=======================" -ForegroundColor Green

function Check-Requirements {
    Write-Host "Checking requirements..." -ForegroundColor Yellow
    
    # Проверка Python
    if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
        Write-Host "Python is not installed." -ForegroundColor Red
        exit 1
    }
    
    # Проверка Docker
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
        Write-Host "Docker is not installed. Please install Docker first." -ForegroundColor Red
        exit 1
    }
    
    Write-Host "All requirements satisfied!" -ForegroundColor Green
}

function Check-DataStructure {
    param([string]$FilePath)
    
    Write-Host "Checking data structure..." -ForegroundColor Yellow
    
    if (Test-Path $FilePath) {
        python scripts/check_data.py $FilePath
        if ($LASTEXITCODE -eq 0) {
            Write-Host "Data structure is valid!" -ForegroundColor Green
            return $true
        } else {
            Write-Host "Data structure check failed!" -ForegroundColor Red
            return $false
        }
    } else {
        Write-Host "Data file not found: $FilePath" -ForegroundColor Red
        return $false
    }
}

function Copy-DataFile {
    param([string]$SourcePath)
    
    Write-Host "Copying data file from $SourcePath..." -ForegroundColor Yellow
    
    if (Test-Path "$SourcePath\covid-data.csv") {
        Copy-Item "$SourcePath\covid-data.csv" -Destination ".\data\" -Force
        Write-Host "Data file copied successfully!" -ForegroundColor Green
        
        # Проверяем структуру скопированного файла
        Check-DataStructure -FilePath ".\data\covid-data.csv"
        return $true
    } else {
        Write-Host "Data file not found at $SourcePath\covid-data.csv" -ForegroundColor Red
        Write-Host "Please ensure your COVID-19 data file is named 'covid-data.csv'" -ForegroundColor Yellow
        return $false
    }
}

function Build-DockerImage {
    Write-Host "Building Docker image..." -ForegroundColor Yellow
    docker-compose -f docker/docker-compose.yml build
    Write-Host "Docker image built successfully!" -ForegroundColor Green
}

function Run-Analysis {
    Write-Host "Running COVID-19 analysis..." -ForegroundColor Yellow
    docker-compose -f docker/docker-compose.yml run --rm spark-covid-analysis
    Write-Host "Analysis completed! Results are in the 'results' folder." -ForegroundColor Green
}

function Show-Results {
    Write-Host "Analysis Results:" -ForegroundColor Cyan
    
    if (Test-Path ".\results") {
        $resultFiles = Get-ChildItem -Path ".\results" -Filter "*.csv" -Recurse
        if ($resultFiles.Count -eq 0) {
            Write-Host "No result files found. Please run the analysis first." -ForegroundColor Yellow
        } else {
            foreach ($file in $resultFiles) {
                Write-Host "`n$($file.Name):" -ForegroundColor Yellow
                Import-Csv $file.FullName | Format-Table -AutoSize
            }
        }
    } else {
        Write-Host "Results directory doesn't exist. Please run the analysis first." -ForegroundColor Yellow
    }
}

# НОВЫЕ ФУНКЦИИ ДЛЯ JUPYTER

function Start-Jupyter {
    Write-Host "🚀 Starting Jupyter Notebook..." -ForegroundColor Yellow
    
    # Создаем папку notebooks если её нет
    if (-not (Test-Path ".\notebooks")) {
        New-Item -ItemType Directory -Force -Path ".\notebooks" | Out-Null
        Write-Host "📁 Created notebooks folder" -ForegroundColor Green
    }
    
    # Запускаем Jupyter
    docker-compose -f docker/docker-compose.yml up -d jupyter
    
    Write-Host "`n✅ Jupyter is running!" -ForegroundColor Green
    Write-Host "`n📓 Access Jupyter at: http://localhost:8888" -ForegroundColor Cyan
    Write-Host "   Token: covid2024" -ForegroundColor White
    Write-Host "   Spark UI: http://localhost:4040" -ForegroundColor White
    Write-Host ""
    Write-Host "💡 Tip: To stop Jupyter, run: .\run_analysis.ps1 -Action jupyter-stop" -ForegroundColor Yellow
}

function Stop-Jupyter {
    Write-Host "🛑 Stopping Jupyter Notebook..." -ForegroundColor Yellow
    docker-compose -f docker/docker-compose.yml stop jupyter
    Write-Host "✅ Jupyter stopped" -ForegroundColor Green
}

function Jupyter-Status {
    Write-Host "📊 Jupyter Notebook Status:" -ForegroundColor Yellow
    docker-compose -f docker/docker-compose.yml ps jupyter
}

function Jupyter-Logs {
    Write-Host "📋 Jupyter Notebook Logs:" -ForegroundColor Yellow
    docker-compose -f docker/docker-compose.yml logs jupyter
}

# Создание необходимых директорий
New-Item -ItemType Directory -Force -Path ".\data" | Out-Null
New-Item -ItemType Directory -Force -Path ".\results" | Out-Null
New-Item -ItemType Directory -Force -Path ".\docker" | Out-Null
New-Item -ItemType Directory -Force -Path ".\src" | Out-Null
New-Item -ItemType Directory -Force -Path ".\scripts" | Out-Null
New-Item -ItemType Directory -Force -Path ".\notebooks" | Out-Null  # НОВОЕ - папка для Jupyter

# Основная логика
switch ($Action) {
    # Существующие действия
    "check" {
        Check-Requirements
    }
    "check-data" {
        Check-DataStructure -FilePath ".\data\covid-data.csv"
    }
    "copy-data" {
        Copy-DataFile -SourcePath $DataPath
    }
    "build" {
        Check-Requirements
        if (Copy-DataFile -SourcePath $DataPath) {
            Build-DockerImage
        }
    }
    "run" {
        Run-Analysis
    }
    "show" {
        Show-Results
    }
    "clean" {
        Write-Host "Cleaning results directory..." -ForegroundColor Yellow
        if (Test-Path ".\results") {
            Remove-Item -Path ".\results\*" -Recurse -Force
            Write-Host "Results cleaned!" -ForegroundColor Green
        } else {
            Write-Host "Results directory doesn't exist." -ForegroundColor Yellow
        }
    }
    "all" {
        Check-Requirements
        if (Copy-DataFile -SourcePath $DataPath) {
            Build-DockerImage
            Run-Analysis
            Show-Results
        }
    }
    
    # НОВЫЕ ДЕЙСТВИЯ ДЛЯ JUPYTER
    "jupyter-start" {
        Start-Jupyter
    }
    "jupyter-stop" {
        Stop-Jupyter
    }
    "jupyter-status" {
        Jupyter-Status
    }
    "jupyter-logs" {
        Jupyter-Logs
    }
    
    # Действие по умолчанию (справка)
    default {
        Write-Host "COVID-19 Analysis Tool - Available Commands" -ForegroundColor Cyan
        Write-Host "===========================================" -ForegroundColor Cyan
        Write-Host ""
        Write-Host "📊 MAIN ANALYSIS:" -ForegroundColor Yellow
        Write-Host "  all        - Build, run, and show results (recommended)"
        Write-Host "  run        - Run the analysis only"
        Write-Host "  show       - Show analysis results"
        Write-Host "  clean      - Clean results directory"
        Write-Host ""
        Write-Host "🔧 SETUP:" -ForegroundColor Yellow
        Write-Host "  check      - Check if Docker and Python are installed"
        Write-Host "  check-data - Check data structure"
        Write-Host "  copy-data  - Copy data file from specified path"
        Write-Host "  build      - Build Docker image"
        Write-Host ""
        Write-Host "📓 JUPYTER NOTEBOOK:" -ForegroundColor Yellow
        Write-Host "  jupyter-start  - Start Jupyter Notebook server"
        Write-Host "  jupyter-stop   - Stop Jupyter Notebook server"
        Write-Host "  jupyter-status - Check Jupyter server status"
        Write-Host "  jupyter-logs   - View Jupyter server logs"
        Write-Host ""
        Write-Host "📝 EXAMPLES:" -ForegroundColor Green
        Write-Host "  .\run_analysis.ps1 -Action all -DataPath C:\Users\User\Downloads"
        Write-Host "  .\run_analysis.ps1 -Action check-data"
        Write-Host "  .\run_analysis.ps1 -Action jupyter-start"
        Write-Host "  .\run_analysis.ps1 -Action jupyter-status"
        Write-Host ""
    }
}