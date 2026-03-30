from pyspark.sql import SparkSession
from pyspark.sql.functions import col, round as spark_round, sum as spark_sum, lag, when
from pyspark.sql.window import Window
import config
import logging
import sys

# Настройка логирования
logging.basicConfig(level=logging.INFO, format='%(asctime)s - %(levelname)s - %(message)s')
logger = logging.getLogger(__name__)

def init_spark():
    """Инициализация Spark сессии"""
    spark = SparkSession.builder \
        .appName("COVID-19 Data Analysis") \
        .config("spark.sql.adaptive.enabled", "true") \
        .getOrCreate()
    logger.info("Spark session created successfully")
    return spark

def check_columns(df, required_columns):
    """Проверка наличия необходимых колонок"""
    existing_columns = df.columns
    missing_columns = [col for col in required_columns if col not in existing_columns]
    
    if missing_columns:
        logger.error(f"Missing required columns: {missing_columns}")
        logger.info(f"Available columns: {existing_columns}")
        return False
    
    logger.info(f"All required columns found: {required_columns}")
    return True

def get_column_mapping(df):
    """Определение правильных названий колонок"""
    columns = df.columns
    column_mapping = {}
    
    # Возможные варианты названий колонок
    possible_names = {
        'date': ['date', 'Date', 'DATE', 'observation_date'],
        'location': ['location', 'country', 'Country', 'country_name', 'countriesAndTerritories'],
        'iso_code': ['iso_code', 'isoCode', 'ISO_CODE', 'country_code'],
        'total_cases': ['total_cases', 'totalCases', 'TOTAL_CASES', 'cumulative_cases'],
        'new_cases': ['new_cases', 'newCases', 'NEW_CASES', 'daily_cases'],
        'population': ['population', 'Population', 'POPULATION', 'popData2019']
    }
    
    for standard_name, variants in possible_names.items():
        for variant in variants:
            if variant in columns:
                column_mapping[standard_name] = variant
                logger.info(f"Mapped '{standard_name}' to '{variant}'")
                break
        if standard_name not in column_mapping:
            logger.warning(f"Could not find column for '{standard_name}'")
    
    return column_mapping

def load_data(spark, data_path):
    """Загрузка данных с проверкой колонок"""
    logger.info(f"Loading data from {data_path}")
    
    try:
        df = spark.read.csv(data_path, header=True, inferSchema=True)
        logger.info(f"Data loaded successfully. Total rows: {df.count()}")
        logger.info(f"Columns found: {df.columns}")
        
        # Определяем маппинг колонок
        column_mapping = get_column_mapping(df)
        
        # Проверяем наличие всех необходимых колонок
        required_columns = ['date', 'location', 'total_cases', 'new_cases', 'population']
        
        if not all(col in column_mapping for col in required_columns):
            missing = [col for col in required_columns if col not in column_mapping]
            logger.error(f"Missing required columns: {missing}")
            logger.info("Please check your data file structure")
            return None
        
        # Переименовываем колонки для единообразия
        for standard_name, actual_name in column_mapping.items():
            if standard_name != actual_name:
                df = df.withColumnRenamed(actual_name, standard_name)
        
        # Очистка данных
        initial_count = df.count()
        df = df.filter(col("population").isNotNull() & (col("population") > 0))
        
        # Преобразование типов данных
        numeric_columns = ['total_cases', 'new_cases', 'population']
        for col_name in numeric_columns:
            df = df.withColumn(col_name, col(col_name).cast("double"))
        
        # Заполнение null значений в new_cases
        df = df.fillna({col_name: 0 for col_name in numeric_columns})
        
        cleaned_count = df.count()
        logger.info(f"Data cleaned: {initial_count} -> {cleaned_count} rows after cleaning")
        
        # Показываем статистику по данным
        logger.info("Data sample:")
        df.select("date", "location", "total_cases", "new_cases", "population").show(5, truncate=False)
        
        return df
        
    except Exception as e:
        logger.error(f"Error loading data: {str(e)}")
        return None

def task1_countries_by_percent_infected(df, date):
    """Задание 1: Страны с наибольшим процентом переболевших"""
    logger.info(f"Task 1: Finding top 15 countries by infection percentage on {date}")
    
    try:
        # Фильтруем по дате
        df_filtered = df.filter(col("date") == date)
        
        if df_filtered.count() == 0:
            logger.warning(f"No data found for date {date}")
            return None
        
        # Рассчитываем процент
        df_result = df_filtered \
            .withColumn("percent_infected", 
                       spark_round((col("total_cases") / col("population")) * 100, 2)) \
            .select("iso_code", "location", "percent_infected") \
            .filter(col("percent_infected") > 0) \
            .orderBy(col("percent_infected").desc()) \
            .limit(15)
        
        return df_result
        
    except Exception as e:
        logger.error(f"Error in task1: {str(e)}")
        return None

def task2_top10_countries_by_new_cases(df, start_date, end_date):
    """Задание 2: Топ-10 стран по новым случаям за неделю"""
    logger.info(f"Task 2: Finding top 10 countries by new cases from {start_date} to {end_date}")
    
    try:
        # Фильтруем по датам
        df_filtered = df.filter((col("date") >= start_date) & (col("date") <= end_date))
        
        if df_filtered.count() == 0:
            logger.warning(f"No data found for period {start_date} to {end_date}")
            return None
        
        # Группировка и суммирование
        df_result = df_filtered \
            .groupBy("location") \
            .agg(spark_sum("new_cases").alias("total_new_cases")) \
            .filter(col("total_new_cases").isNotNull() & (col("total_new_cases") > 0)) \
            .orderBy(col("total_new_cases").desc()) \
            .limit(10)
        
        return df_result
        
    except Exception as e:
        logger.error(f"Error in task2: {str(e)}")
        return None

def task3_russia_daily_changes(df, country, start_date, end_date):
    """Задание 3: Ежедневные изменения в России"""
    logger.info(f"Task 3: Analyzing daily changes for {country} from {start_date} to {end_date}")
    
    try:
        # Фильтруем данные
        df_filtered = df.filter(
            (col("location") == country) &
            (col("date") >= start_date) &
            (col("date") <= end_date)
        ).orderBy("date")
        
        if df_filtered.count() == 0:
            logger.warning(f"No data found for {country} in period {start_date} to {end_date}")
            return None
        
        # Вычисляем разницу с предыдущим днем
        window_spec = Window.orderBy("date")
        df_result = df_filtered \
            .withColumn("new_cases_yesterday", lag("new_cases").over(window_spec)) \
            .withColumn("delta",
                       when(col("new_cases_yesterday").isNotNull(),
                            col("new_cases") - col("new_cases_yesterday")
                       ).otherwise(None)) \
            .select("date",
                    col("new_cases").alias("new_cases_today"),
                    "new_cases_yesterday",
                    "delta")
        
        return df_result
        
    except Exception as e:
        logger.error(f"Error in task3: {str(e)}")
        return None

def save_results(df, filename):
    """Сохранение результатов"""
    if df is None:
        logger.warning(f"No data to save for {filename}")
        return
    
    try:
        df.coalesce(1).write.mode("overwrite").csv(f"/results/{filename}", header=True)
        logger.info(f"Results saved to /results/{filename}")
    except Exception as e:
        logger.error(f"Error saving results: {str(e)}")

def main():
    """Основная функция"""
    spark = None
    
    try:
        # Инициализация Spark
        spark = init_spark()
        
        # Загрузка данных
        df = load_data(spark, config.CONFIG['data_path'])
        
        if df is None:
            logger.error("Failed to load data. Exiting.")
            sys.exit(1)
        
        # Задание 1
        result1 = task1_countries_by_percent_infected(df, config.CONFIG['date_2020'])
        if result1 is not None:
            logger.info("Task 1 Results:")
            result1.show(15, truncate=False)
            save_results(result1, "task1_results")
        else:
            logger.warning("Task 1 produced no results")
        
        # Задание 2
        result2 = task2_top10_countries_by_new_cases(df, 
                                                     config.CONFIG['date_2021_start'],
                                                     config.CONFIG['date_2021_end'])
        if result2 is not None:
            logger.info("Task 2 Results:")
            result2.show(10, truncate=False)
            save_results(result2, "task2_results")
        else:
            logger.warning("Task 2 produced no results")
        
        # Задание 3
        result3 = task3_russia_daily_changes(df,
                                            config.CONFIG['country'],
                                            config.CONFIG['date_2021_start'],
                                            config.CONFIG['date_2021_end'])
        if result3 is not None:
            logger.info("Task 3 Results:")
            result3.show(truncate=False)
            save_results(result3, "task3_results")
        else:
            logger.warning("Task 3 produced no results")
        
        logger.info("Analysis completed successfully")
        
    except Exception as e:
        logger.error(f"Error during analysis: {str(e)}")
        sys.exit(1)
    finally:
        if spark:
            spark.stop()
            logger.info("Spark session stopped")

if __name__ == "__main__":
    main()