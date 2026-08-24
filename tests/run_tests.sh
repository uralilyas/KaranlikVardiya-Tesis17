#!/usr/bin/env bash
# Karanlik Vardiya: Tesis 17 — tek test giris noktasi.
#
#   ./tests/run_tests.sh                 # tum suite'ler
#   ./tests/run_tests.sh traversal       # tek suite
#   ./tests/run_tests.sh room_graph traversal
#
# Cikis kodu: 0 = PASS, 1 = FAIL.
set -uo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"

if ! command -v "${GODOT_BIN}" >/dev/null 2>&1; then
  echo "HATA: '${GODOT_BIN}' bulunamadi. tools/install_godot.sh calistir." >&2
  exit 1
fi

# global_script_class_cache .godot/ altinda yasar, git'e girmez ve YALNIZCA import
# asamasinda yazilir. Yeni bir class_name eklendiginde onbellek bayatlar; bu yuzden
# her calistirmada import edilir (degisiklik yoksa maliyeti ihmal edilebilir).
"${GODOT_BIN}" --headless --path "${PROJECT_DIR}" --import >/dev/null 2>&1

# Suite adlari ve --flag'ler ayrilir: ./tests/run_tests.sh puzzle --corpus=10000
SUITES=()
FLAGS=()
for arg in "$@"; do
  case "${arg}" in
    --*) FLAGS+=("${arg}") ;;
    *)   SUITES+=("${arg}") ;;
  esac
done

SUITE_ARG=""
if [[ ${#SUITES[@]} -gt 0 ]]; then
  SUITE_ARG="--suite=$(IFS=,; echo "${SUITES[*]}")"
fi

# --fixed-fps gercek zaman senkronunu kapatir: fizik adimlari CPU hizinda ilerler,
# boylece traversal testi deterministik ve hizli calisir.
OUTPUT="$("${GODOT_BIN}" --headless --path "${PROJECT_DIR}" --fixed-fps 60 \
  -s tests/test_runner.gd -- ${SUITE_ARG} "${FLAGS[@]+"${FLAGS[@]}"}" 2>&1)"
STATUS=$?

echo "${OUTPUT}"

# Godot bazi hatalari exit code'a yansitmaz; ciktidaki hata satirlarini da kapiya dahil et.
if echo "${OUTPUT}" | grep -qE "^(SCRIPT ERROR|ERROR: Failed to load|USER ERROR)"; then
  echo "HATA: cikti icinde script/kaynak hatasi var — bkz. yukarisi." >&2
  exit 1
fi

exit ${STATUS}
