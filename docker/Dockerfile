FROM apache/spark:latest

USER root

# Установка Python зависимостей
COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt

# Создание директорий
RUN mkdir -p /app/src /app/data /app/results /app/scripts

# Копирование исходного кода
COPY src/ /app/src/
COPY scripts/ /app/scripts/

# Установка прав и создание символических ссылок
RUN chmod +x /app/scripts/*.py && \
    chmod +x /app/scripts/*.ps1

WORKDIR /app

# Установка PYTHONPATH
ENV PYTHONPATH=/app
ENV SPARK_LOCAL_IP=localhost

# Скрипт для проверки данных перед запуском
COPY scripts/check_data.py /app/scripts/check_data.py

ENTRYPOINT ["/opt/spark/bin/spark-submit", "--master", "local[*]", "/app/src/analysis.py"]