#!/usr/bin/env python3
"""Escolhe o simulador iPhone da CI de forma determinística.

Lê no stdin a saída de `xcrun simctl list devices available -j` e
imprime o UDID escolhido no stdout (nome e runtime vão para o
stderr, para o log do job mostrar o que rodou).

Regra (issue #47, ADR-0011): maior runtime iOS disponível com
iPhone; dentro dele, o primeiro modelo da lista de preferência;
sem nenhum modelo da lista, o primeiro em ordem alfabética (nome,
depois UDID). Nunca "o primeiro que o simctl listar": a ordem dele
muda com o runner e o job passaria a testar outro aparelho sem
ninguém decidir.

Testes: `test_select_ios_simulator.py`, ao lado deste arquivo,
rodam no job `integration-ios` antes do boot do simulador.
"""

import json
import re
import sys

# Do mais novo para o mais antigo. Modelo fora da lista (ex.: um
# iPhone futuro do runner) só entra pelo fallback alfabético, até
# alguém acrescentá-lo aqui de propósito.
PREFERRED_MODELS = [
    f"iPhone {generation}{suffix}"
    for generation in (16, 15, 14, 13, 12)
    for suffix in ("", " Pro", " Pro Max", " Plus", " mini")
] + [
    "iPhone SE (3rd generation)",
    "iPhone SE (2nd generation)",
    "iPhone 11",
]

# Chaves do simctl: "com.apple.CoreSimulator.SimRuntime.iOS-26-2"
# (formato atual) ou "iOS 26.2" (formato antigo).
RUNTIME_VERSION = re.compile(r"iOS[- ](\d+(?:[-.]\d+)*)")


def runtime_version(runtime_key):
    match = RUNTIME_VERSION.search(runtime_key)
    if not match:
        return None
    return tuple(int(part) for part in re.split(r"[-.]", match.group(1)))


def select(devices_by_runtime):
    candidates = []
    for runtime_key, devices in devices_by_runtime.items():
        version = runtime_version(runtime_key)
        if version is None or not isinstance(devices, list):
            continue
        iphones = [
            device
            for device in devices
            if isinstance(device, dict)
            and device.get("isAvailable")
            and isinstance(device.get("name"), str)
            and device["name"].startswith("iPhone")
            and isinstance(device.get("udid"), str)
            and device["udid"]
        ]
        if iphones:
            candidates.append((version, runtime_key, iphones))
    if not candidates:
        raise SystemExit("Nenhum iPhone de simulador disponível no simctl.")

    _, runtime_key, iphones = max(
        candidates, key=lambda item: (item[0], item[1])
    )
    for model in PREFERRED_MODELS:
        matches = sorted(
            (d for d in iphones if d["name"] == model),
            key=lambda d: d["udid"],
        )
        if matches:
            return runtime_key, matches[0]
    return runtime_key, sorted(
        iphones, key=lambda d: (d["name"], d["udid"])
    )[0]


def main():
    # Fail-closed com mensagem limpa: saída do simctl que não é o
    # JSON esperado reprova o job sem imprimir UDID nenhum (nada de
    # traceback, e nunca um aparelho "chutado").
    try:
        data = json.load(sys.stdin)
    except (json.JSONDecodeError, UnicodeDecodeError):
        raise SystemExit(
            "Saída do simctl não é JSON válido; nenhum simulador escolhido."
        )
    devices = data.get("devices") if isinstance(data, dict) else None
    if not isinstance(devices, dict):
        raise SystemExit(
            "Saída do simctl sem a lista de dispositivos esperada; "
            "nenhum simulador escolhido."
        )
    runtime_key, device = select(devices)
    print(f"Simulador escolhido: {device['name']} ({runtime_key})", file=sys.stderr)
    print(device["udid"])


if __name__ == "__main__":
    main()
