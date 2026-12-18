#!/usr/bin/env python3
"""Espera o emulador Android ficar pronto e estável para os testes.

Uso (dentro do `script` da android-emulator-runner, que já esperou
o boot):

    wait_android_ready.py emulator-5554 \
        --timeout-seconds 180 --poll-seconds 5 --stable-probes 3

Pronto é tudo ao mesmo tempo: `adb get-state` responde `device`,
`sys.boot_completed` e `dev.bootcomplete` valem `1`, e os serviços
`package` e `activity` respondem `found` ao `service check`. E
estável é pronto em N sondas seguidas: uma sonda não pronta zera a
contagem, porque emulador que oscila entre `device` e `offline`
durante o boot é exatamente o que derruba o primeiro launch do
`flutter test` (o Dart Development Service não sobe num aparelho
que sumiu no meio da instalação).

Motivo (PR #64): o job `integration-android` falhava de forma
intermitente com o device offline no meio da suíte e timeout de
~30 min, sem diagnóstico que separasse emulador instável de falha
real de teste. Este gate roda antes de qualquer teste, sem retry
de teste e sem mascarar falha real: estourado o prazo, sai com
código != 0 e o diagnóstico da última sonda, e nenhum teste roda.

Cada chamada ao `adb` tem timeout próprio: um `adb` pendurado
conta como "não pronto" com o erro no diagnóstico, em vez de
pendurar o gate até o timeout do job.

Testes: `test_wait_android_ready.py`, ao lado deste arquivo, rodam
no job `integration-android` antes do boot do emulador.
"""

import argparse
import subprocess
import sys
import time

ADB_COMMAND_TIMEOUT_SECONDS = 15
REQUIRED_PROPERTIES = ("sys.boot_completed", "dev.bootcomplete")
REQUIRED_SERVICES = ("package", "activity")


def is_ready(state, properties, services):
    return (
        state.strip() == "device"
        and all(properties.get(name, "").strip() == "1"
                for name in REQUIRED_PROPERTIES)
        # "Service package: not found" contém "found": a checagem é
        # pelo sufixo exato, senão serviço fora do ar passa no gate.
        and all(services.get(name, "").strip().endswith(": found")
                for name in REQUIRED_SERVICES)
    )


def run(command):
    # Comando ausente ou pendurado é "não pronto" com o erro no
    # diagnóstico, não traceback: o prazo estoura e o job falha
    # mostrando a causa.
    try:
        result = subprocess.run(
            command,
            capture_output=True,
            text=True,
            timeout=ADB_COMMAND_TIMEOUT_SECONDS,
        )
    except (OSError, subprocess.TimeoutExpired) as error:
        return f"{command[0]}: {error}"
    return result.stdout + result.stderr


def probe(serial):
    state = run(["adb", "-s", serial, "get-state"])
    properties = {
        name: run(["adb", "-s", serial, "shell", "getprop", name])
        for name in REQUIRED_PROPERTIES
    }
    services = {
        name: run(["adb", "-s", serial, "shell", "service", "check", name])
        for name in REQUIRED_SERVICES
    }
    diagnostics = "\n".join(
        [f"adb -s {serial} get-state: {state.strip()}"]
        + [f"getprop {name}: {value.strip()}"
           for name, value in properties.items()]
        + [f"service check {name}: {value.strip()}"
           for name, value in services.items()]
        + [f"--- adb devices -l ---\n{run(['adb', 'devices', '-l'])}"]
    )
    return is_ready(state, properties, services), diagnostics


def wait_until_stable(
    probe_once, timeout_seconds, poll_seconds, stable_probes,
    monotonic=time.monotonic, sleep=time.sleep,
):
    deadline = monotonic() + timeout_seconds
    consecutive_ready = 0
    while True:
        ready, diagnostics = probe_once()
        consecutive_ready = consecutive_ready + 1 if ready else 0
        if consecutive_ready >= stable_probes:
            return True, diagnostics
        remaining = deadline - monotonic()
        if remaining <= 0:
            return False, diagnostics
        sleep(min(poll_seconds, remaining))


def main(argv=None):
    parser = argparse.ArgumentParser(
        description="Espera o emulador Android ficar pronto e estável."
    )
    parser.add_argument("serial", help="Serial adb do emulador")
    parser.add_argument("--timeout-seconds", type=float, default=180)
    parser.add_argument("--poll-seconds", type=float, default=5)
    parser.add_argument("--stable-probes", type=int, default=3)
    args = parser.parse_args(argv)

    started = time.monotonic()
    ready, diagnostics = wait_until_stable(
        lambda: probe(args.serial),
        args.timeout_seconds,
        args.poll_seconds,
        args.stable_probes,
    )
    elapsed = time.monotonic() - started
    if not ready:
        print(
            f"Emulador {args.serial} não ficou pronto e estável "
            f"({args.stable_probes} sondas seguidas) em "
            f"{args.timeout_seconds:g}s; nenhum teste rodou. "
            "Última sonda:",
            file=sys.stderr,
        )
        print(diagnostics, file=sys.stderr)
        return 1
    print(
        f"Emulador {args.serial} pronto e estável após {elapsed:.1f}s."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
