#!/usr/bin/env python
import pandas as pd
import sys
import os

def check_data_structure(file_path):
    """Проверка структуры данных COVID-19"""
    
    if not os.path.exists(file_path):
        print(f"Error: File not found: {file_path}")
        return False
    
    print(f"Checking file: {file_path}")
    
    try:
        # Читаем первые 1000 строк для анализа
        df = pd.read_csv(file_path, nrows=1000)
        
        print(f"\nTotal columns: {len(df.columns)}")
        print("\nColumns found:")
        for col in df.columns:
            print(f"  - {col}")
        
        print("\nData types:")
        print(df.dtypes)
        
        print("\nFirst 5 rows:")
        print(df.head())
        
        print("\nBasic statistics:")
        print(f"Date range: {df['date'].min()} to {df['date'].max()}")
        print(f"Unique countries: {df['location'].nunique()}")
        
        # Проверка необходимых колонок
        required = ['date', 'location', 'total_cases', 'new_cases', 'population']
        missing = [col for col in required if col not in df.columns]
        
        if missing:
            print(f"\n❌ Missing required columns: {missing}")
            print("Please check your data file structure")
            return False
        
        # Проверка данных
        print("\nData quality checks:")
        print(f"  - Null values in 'population': {df['population'].isnull().sum()}")
        print(f"  - Null values in 'total_cases': {df['total_cases'].isnull().sum()}")
        print(f"  - Negative values in 'new_cases': {(df['new_cases'] < 0).sum()}")
        
        # Проверка конкретных дат
        date_2020 = "2020-03-31"
        date_2021_start = "2021-03-25"
        date_2021_end = "2021-03-31"
        
        print(f"\nData availability:")
        print(f"  - Data for {date_2020}: {len(df[df['date'] == date_2020])} rows")
        print(f"  - Data for {date_2021_start} to {date_2021_end}: {len(df[(df['date'] >= date_2021_start) & (df['date'] <= date_2021_end)])} rows")
        
        # Проверка России
        russia_data = df[df['location'].str.contains('Russia', case=False, na=False)]
        if len(russia_data) > 0:
            print(f"  - Russia data: {len(russia_data)} rows")
        else:
            print("  - ⚠️  Russia not found in data. Check location names.")
        
        print("\n✅ Data structure check completed successfully!")
        return True
        
    except Exception as e:
        print(f"Error reading file: {e}")
        return False

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python check_data.py <file_path>")
        sys.exit(1)
    
    success = check_data_structure(sys.argv[1])
    sys.exit(0 if success else 1)