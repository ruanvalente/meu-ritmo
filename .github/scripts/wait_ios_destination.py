#!/usr/bin/env python3
"""Espera o simulador iOS ficar pronto como destino do Xcode.

Uso:

    wait_ios_destination.py "$SIMULATOR_UDID" \
        --timeout-seconds 180 --poll-seconds 5

Pronto é as duas coisas ao mesmo tempo: o `simctl` lista o UDID
com `isAvailable` e estado `Booted`, e o
`xcodebuild -showdestinations` lista o UDID em "Available
destinations" (só em "Ineligible destinations" não conta).

Motivo (issue #47): o simulador pode bootar pelo simctl e ainda
não estar registrado como destino do Xcode no primeiro launch; o
`flutter test` então falha no loading do primeiro arquivo e os
seguintes passam no mesmo simulador. Este gate espera o registro
antes de qualquer teste, sem retry de teste e sem mascarar falha
real: estourado o prazo, sai com código != 0 e o diagnóstico das
últimas saídas, e nenhum teste roda.

Testes: `test_wait_ios_destination.py`, ao lado deste arquivo,
rodam no job `integration-ios` antes do boot do simulador.
"""

import argparse
import json
import subprocess
import sys
import time

SIMCTL_COMMAND = ["xcrun", "simctl", "list", "devices", "-j"]
DESTINATIONS_COMMAND = [
    "xcodebuild",
    "-showdestinations",
    "-workspace",
    "ios/Runner.xcworkspace",
    "-scheme",
    "Runner",
]


def simctl_devices(simctl_output):
    # Saída que não é o JSON esperado conta como "não pronto" (o
    # poll tenta de novo até o prazo); o diagnóstico guarda o texto
    # bruto para o log mostrar o que o simctl respondeu.
    try:
        data = json.loads(simctl_output)
    except (json.JSONDecodeError, UnicodeDecodeError):
        return []
    devices_by_runtime = data.get("devices") if isinstance(data, dict) else None
    if not isinstance(devices_by_runtime, dict):
        return []
    return [
        device
        for devices in devices_by_runtime.values()
        if isinstance(devices, list)
        for device in devices
        if isinstance(device, dict)
    ]


def simctl_ready(udid, simctl_output):
    return any(
        device.get("udid") == udid
        and device.get("isAvailable")
        and device.get("state") == "Booted"
        for device in simctl_devices(simctl_output)
    )


def destination_available(udid, destinations_output):
    in_available = False
    for line in destinations_output.splitlines():
        if "Available destinations" in line:
            in_available = True
        elif "Ineligible destinations" in line:
            in_available = False
        elif in_available and udid in line:
            return True
    return False


def is_ready(udid, simctl_output, destinations_output):
    return simctl_ready(udid, simctl_output) and destination_available(
        udid, destinations_output
    )


def run(command):
    # Comando ausente (sem Xcode no runner) é "não pronto" com o
    # erro no diagnóstico, não traceback: o prazo estoura e o job
    # falha mostrando a causa.
    try:
        result = subprocess.run(command, capture_output=True, text=True)
    except OSError as error:
        return f"{command[0]}: {error}"
    return result.stdout + result.stderr


def probe(udid):
    simctl_output = run(SIMCTL_COMMAND)
    destinations_output = run(DESTINATIONS_COMMAND)
    diagnostics = (
        f"--- {' '.join(SIMCTL_COMMAND)} ---\n{simctl_output}\n"
        f"--- {' '.join(DESTINATIONS_COMMAND)} ---\n{destinations_output}"
    )
    return is_ready(udid, simctl_output, destinations_output), diagnostics


def wait_until_ready(
    probe_once, timeout_seconds, poll_seconds, monotonic=time.monotonic,
    sleep=time.sleep,
):
    deadline = monotonic() + timeout_seconds
    while True:
        ready, diagnostics = probe_once()
        if ready:
            return True, diagnostics
        remaining = deadline - monotonic()
        if remaining <= 0:
            return False, diagnostics
        sleep(min(poll_seconds, remaining))


def main(argv=None):
    parser = argparse.ArgumentParser(
        description="Espera o simulador iOS virar destino disponível do Xcode."
    )
    parser.add_argument("udid", help="UDID do simulador escolhido")
    parser.add_argument("--timeout-seconds", type=float, default=180)
    parser.add_argument("--poll-seconds", type=float, default=5)
    args = parser.parse_args(argv)

    started = time.monotonic()
    ready, diagnostics = wait_until_ready(
        lambda: probe(args.udid), args.timeout_seconds, args.poll_seconds
    )
    elapsed = time.monotonic() - started
    if not ready:
        print(
            f"Simulador {args.udid} não ficou pronto como destino do "
            f"Xcode em {args.timeout_seconds:g}s; nenhum teste rodou. "
            "Últimas saídas:",
            file=sys.stderr,
        )
        print(diagnostics, file=sys.stderr)
        return 1
    print(
        f"Simulador {args.udid} pronto como destino do Xcode "
        f"após {elapsed:.1f}s."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
