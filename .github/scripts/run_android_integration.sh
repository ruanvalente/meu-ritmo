#!/bin/sh
# POSIX de propósito: a emulator-runner executa o script via
# `sh -c` (dash, sem $SECONDS do bash) — a duração é medida
# com `date +%s`, senão o resumo mostraria sempre 0s.
# O gate espera device online e estável antes de qualquer
# teste (sem retry de teste); o timeout interno limita um
# flutter test pendurado (ex.: DDS que não sobe) a 12 min
# com status 124, em vez do timeout de 30 min do job; em
# falha, o diagnóstico do adb sai no log com timeout
# próprio para não pendurar num device offline.
start=$(date +%s)
python3 .github/scripts/wait_android_ready.py emulator-5554 --timeout-seconds 180 --poll-seconds 5 --stable-probes 3
status=$?
if [ "$status" -eq 0 ]; then
  timeout --signal=TERM --kill-after=30s 12m flutter test integration_test -d emulator-5554
  status=$?
fi
if [ "$status" -ne 0 ]; then
  echo "--- diagnóstico do emulador após a falha (status $status) ---"
  timeout 10s adb devices -l || true
  timeout 10s adb -s emulator-5554 get-state || true
  timeout 10s adb -s emulator-5554 shell getprop sys.boot_completed || true
fi
echo "Integration tests (Android emulator): $(( $(date +%s) - start ))s" >> "$GITHUB_STEP_SUMMARY"
exit $status
