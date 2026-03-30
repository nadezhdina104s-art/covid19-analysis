#!/usr/bin/env pwsh

param(
    [string]$DataPath = ".\data\covid-data.csv"
)

Write-Host "Checking COVID-19 Data Structure" -ForegroundColor Green
Write-Host "================================" -ForegroundColor Green

if (-not (Test-Path $DataPath)) {
    Write-Host "Data file not found at: $DataPath" -ForegroundColor Red
    exit 1
}

Write-Host "Data file found: $DataPath" -ForegroundColor Green

# Запуск Python скрипта для проверки структуры
$pythonScript = @'
import pandas as pd
import sys

try:
    df = pd.read_csv(sys.argv[1], nrows=5)
    print("\nColumns found:")
    for col in df.columns:
        print(f"  - {col}")
    
    print("\nData types:")
    print(df.dtypes)
    
    print("\nFirst 5 rows:")
    print(df.head())
    
    # Проверка наличия необходимых колонок
    required = ['date', 'location', 'total_cases', 'new_cases', 'population']
    missing = [col for col in required if col not in df.columns]
    
    if missing:
        print(f"\nWARNING: Missing columns: {missing}")
    else:
        print("\nAll required columns found!")
        
except Exception as e:
    print(f"Error: {e}")
    sys.exit(1)
'@

# Проверка наличия pandas
$pandasCheck = python -c "import pandas" 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "Installing pandas..." -ForegroundColor Yellow
    pip install pandas
}

Write-Host "Analyzing data structure..." -ForegroundColor Yellow
python -c $pythonScript $DataPath

Write-Host "`nData structure check completed!" -ForegroundColor Green