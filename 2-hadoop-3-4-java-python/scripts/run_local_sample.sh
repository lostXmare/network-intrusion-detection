#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

PYTHON_BIN="${PYTHON_BIN:-python3}"
PIP_INDEX_URL="${PIP_INDEX_URL:-https://pypi.tuna.tsinghua.edu.cn/simple}"
INSTALL_PY_DEPS="${INSTALL_PY_DEPS:-0}"

find_spark_submit() {
    if [ -n "${SPARK_SUBMIT:-}" ] && [ -x "$SPARK_SUBMIT" ]; then
        echo "$SPARK_SUBMIT"
        return 0
    fi

    if command -v spark-submit >/dev/null 2>&1; then
        command -v spark-submit
        return 0
    fi

    if [ -n "${SPARK_HOME:-}" ] && [ -x "$SPARK_HOME/bin/spark-submit" ]; then
        echo "$SPARK_HOME/bin/spark-submit"
        return 0
    fi

    for path in /usr/local/spark/bin/spark-submit /opt/spark/bin/spark-submit "$HOME/spark/bin/spark-submit"; do
        if [ -x "$path" ]; then
            echo "$path"
            return 0
        fi
    done

    return 1
}

if ! SPARK_SUBMIT="$(find_spark_submit)"; then
    echo "spark-submit was not found. Please set SPARK_HOME."
    exit 1
fi

export PYSPARK_PYTHON="$PYTHON_BIN"
export PYSPARK_DRIVER_PYTHON="$PYTHON_BIN"

if [ "$INSTALL_PY_DEPS" = "1" ] && "$PYTHON_BIN" -m pip --version >/dev/null 2>&1; then
    "$PYTHON_BIN" -m pip install -i "$PIP_INDEX_URL" --user -r requirements.txt
elif [ "$INSTALL_PY_DEPS" = "1" ]; then
    echo "pip was not found. Skip Python dependency installation."
else
    echo "Skip pip dependency installation by default."
fi

rm -rf output/analysis output/model output/charts

"$SPARK_SUBMIT" \
    --conf "spark.pyspark.python=$PYTHON_BIN" \
    --conf "spark.pyspark.driver.python=$PYTHON_BIN" \
    src/01_data_preview.py --input data/sample_nsl_kdd.csv
"$SPARK_SUBMIT" \
    --conf "spark.pyspark.python=$PYTHON_BIN" \
    --conf "spark.pyspark.driver.python=$PYTHON_BIN" \
    src/02_data_analysis.py --input data/sample_nsl_kdd.csv --output output/analysis
"$SPARK_SUBMIT" \
    --conf "spark.pyspark.python=$PYTHON_BIN" \
    --conf "spark.pyspark.driver.python=$PYTHON_BIN" \
    src/03_train_model.py --input data/sample_nsl_kdd.csv --output output/model

if "$PYTHON_BIN" -c "import pandas, matplotlib" >/dev/null 2>&1; then
    "$PYTHON_BIN" src/04_visualization.py --input output/analysis --output output/charts
else
    echo "pandas/matplotlib not found. Skip chart generation."
fi

echo "Local sample run finished."
