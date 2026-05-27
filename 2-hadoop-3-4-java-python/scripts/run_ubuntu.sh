#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

PYTHON_BIN="${PYTHON_BIN:-python3}"
PIP_INDEX_URL="${PIP_INDEX_URL:-https://pypi.tuna.tsinghua.edu.cn/simple}"
HDFS_INPUT_DIR="${HDFS_INPUT_DIR:-/bigdata/nsl-kdd/input}"
HDFS_OUTPUT_DIR="${HDFS_OUTPUT_DIR:-/bigdata/nsl-kdd/output}"
DATA_FILE="${DATA_FILE:-data/KDDTrain+.txt}"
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

if ! command -v hdfs >/dev/null 2>&1; then
    echo "hdfs command not found. Please check Hadoop environment variables."
    exit 1
fi

if ! command -v "$PYTHON_BIN" >/dev/null 2>&1; then
    echo "Python command not found: $PYTHON_BIN"
    exit 1
fi

if ! SPARK_SUBMIT="$(find_spark_submit)"; then
    cat <<'EOF'
spark-submit was not found.

Find Spark first:
  find / -name spark-submit 2>/dev/null

Then set SPARK_HOME, for example:
  export SPARK_HOME=/usr/local/spark
  bash scripts/run_ubuntu.sh

Or set SPARK_SUBMIT directly:
  SPARK_SUBMIT=/your/path/bin/spark-submit bash scripts/run_ubuntu.sh
EOF
    exit 1
fi

echo "Project dir: $PROJECT_DIR"
echo "Python: $($PYTHON_BIN --version)"
echo "Spark Submit: $SPARK_SUBMIT"
echo "HDFS input dir: $HDFS_INPUT_DIR"
echo "HDFS output dir: $HDFS_OUTPUT_DIR"

export PYSPARK_PYTHON="$PYTHON_BIN"
export PYSPARK_DRIVER_PYTHON="$PYTHON_BIN"

if [ "$INSTALL_PY_DEPS" = "1" ] && "$PYTHON_BIN" -m pip --version >/dev/null 2>&1; then
    echo "Installing Python dependencies..."
    "$PYTHON_BIN" -m pip install -i "$PIP_INDEX_URL" --user -r requirements.txt
elif [ "$INSTALL_PY_DEPS" = "1" ]; then
    echo "pip was not found. Skip Python dependency installation."
else
    echo "Skip pip dependency installation by default."
    echo "Spark analysis and MLlib training do not need pandas/matplotlib."
    echo "For charts on Ubuntu 18.04, prefer apt:"
    echo "  apt update && apt install -y python3-pandas python3-matplotlib"
fi

if [ ! -f "$DATA_FILE" ]; then
    echo "$DATA_FILE was not found. Downloading NSL-KDD dataset..."
    bash scripts/download_nsl_kdd.sh
fi

echo "Preparing HDFS directories..."
hdfs dfs -mkdir -p "$HDFS_INPUT_DIR"
hdfs dfs -mkdir -p "$HDFS_OUTPUT_DIR"
hdfs dfs -put -f "$DATA_FILE" "$HDFS_INPUT_DIR/"

HDFS_DATA_FILE="hdfs://$HDFS_INPUT_DIR/$(basename "$DATA_FILE")"

echo "Running data preview..."
"$SPARK_SUBMIT" \
    --conf "spark.pyspark.python=$PYTHON_BIN" \
    --conf "spark.pyspark.driver.python=$PYTHON_BIN" \
    src/01_data_preview.py --input "$HDFS_DATA_FILE"

echo "Running traffic analysis..."
"$SPARK_SUBMIT" \
    --conf "spark.pyspark.python=$PYTHON_BIN" \
    --conf "spark.pyspark.driver.python=$PYTHON_BIN" \
    src/02_data_analysis.py \
    --input "$HDFS_DATA_FILE" \
    --output "hdfs://$HDFS_OUTPUT_DIR/analysis"

echo "Running Spark MLlib model..."
"$SPARK_SUBMIT" \
    --conf "spark.pyspark.python=$PYTHON_BIN" \
    --conf "spark.pyspark.driver.python=$PYTHON_BIN" \
    src/03_train_model.py \
    --input "$HDFS_DATA_FILE" \
    --output "hdfs://$HDFS_OUTPUT_DIR/model"

echo "Copying analysis output from HDFS to local output/analysis..."
rm -rf output/analysis
hdfs dfs -get "$HDFS_OUTPUT_DIR/analysis" output/analysis

echo "Copying model output from HDFS to local output/model..."
rm -rf output/model
hdfs dfs -get "$HDFS_OUTPUT_DIR/model" output/model

if "$PYTHON_BIN" -c "import pandas, matplotlib" >/dev/null 2>&1; then
    echo "Generating charts..."
    "$PYTHON_BIN" src/04_visualization.py --input output/analysis --output output/charts
else
    echo "pandas/matplotlib not found. Skip chart generation."
    echo "After installing pip and dependencies, run:"
    echo "  $PYTHON_BIN -m pip install -i $PIP_INDEX_URL --user -r requirements.txt"
    echo "  $PYTHON_BIN src/04_visualization.py --input output/analysis --output output/charts"
fi

echo "Done. Results are in output/."
