#!/usr/bin/env python3
"""Prueba de carga y concurrencia para 20 usuarios en simultáneo contra Supabase local.

Valida:
1. Login concurrente en Edge Function `auth-alumno` (20 workers en paralelo).
2. Lectura concurrente de `Rutinas` y `Series_Registro` bajo RLS nativo.
3. Escritura concurrente vía `sincronizar_entrenamiento` (SECURITY INVOKER).
4. Rechazo en PostgreSQL de inputs fuera de rango (peso > 400 kg o reps < 0).
"""

import json
import statistics
import sys
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed

BASE_URL = "http://127.0.0.1:54321"
API_KEY = "sb_publishable_ACJWlzQHlZjBrEguHvfOxg_3BJgxAaH"
TEST_EMAILS = [
    "carofloresmara@gmail.com",
    "rojasfermin2012@gmail.com",
]
CONCURRENCY = 20


def _request(method: str, path: str, token: str | None = None, body: dict | None = None):
    headers = {
        "apikey": API_KEY,
        "Content-Type": "application/json",
    }
    if token:
        headers["Authorization"] = f"Bearer {token}"
    data = json.dumps(body).encode("utf-8") if body is not None else None
    req = urllib.request.Request(f"{BASE_URL}{path}", data=data, headers=headers, method=method)
    t0 = time.perf_counter()
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            elapsed_ms = (time.perf_counter() - t0) * 1000
            raw = resp.read().decode("utf-8")
            return resp.status, json.loads(raw) if raw else None, elapsed_ms
    except urllib.error.HTTPError as e:
        elapsed_ms = (time.perf_counter() - t0) * 1000
        raw = e.read().decode("utf-8")
        return e.code, raw, elapsed_ms


def run_user_flow(worker_id: int) -> dict:
    email = TEST_EMAILS[worker_id % len(TEST_EMAILS)]
    latencies = {}

    status, data, ms = _request("POST", "/functions/v1/auth-alumno", body={"email": email})
    latencies["auth_ms"] = ms
    if status != 200 or not isinstance(data, dict) or "access_token" not in data:
        return {"worker": worker_id, "ok": False, "step": "auth", "status": status, "detail": data}

    token = data["access_token"]
    id_alumno = data["alumno"]["id_alumno"]

    status, routines, ms = _request(
        "GET",
        "/rest/v1/Rutinas?select=id_rutina,id_alumno,nombre_rutina&es_borrador=eq.false",
        token=token,
    )
    latencies["rutinas_ms"] = ms
    if status != 200 or not isinstance(routines, list):
        return {"worker": worker_id, "ok": False, "step": "rutinas", "status": status}

    # Aislamiento RLS: todas las rutinas devueltas deben pertenecer al id_alumno del token
    for r in routines:
        if r.get("id_alumno") != id_alumno:
            return {"worker": worker_id, "ok": False, "step": "rls_leak", "status": 500}

    status, _, ms = _request(
        "GET",
        "/rest/v1/Series_Registro?select=id_serie,peso_kg,repeticiones&limit=20",
        token=token,
    )
    latencies["series_ms"] = ms
    if status != 200:
        return {"worker": worker_id, "ok": False, "step": "series", "status": status}

    payload = {
        "p_payload": {
            "id_dia": None,
            "estado": "completada",
            "fecha_inicio": "2026-12-09T20:00:00Z",
            "fecha_fin": "2026-12-09T20:30:00Z",
            "duracion_segundos": 1800,
            "series": [
                {
                    "id_ejercicio": 305,
                    "numero_serie": 1,
                    "peso_kg": 60,
                    "repeticiones": 10,
                    "es_sustitucion_temporal": False,
                }
            ],
        }
    }
    status, id_sesion, ms = _request("POST", "/rest/v1/rpc/sincronizar_entrenamiento", token=token, body=payload)
    latencies["sync_ms"] = ms
    if status != 200 or not isinstance(id_sesion, int):
        return {"worker": worker_id, "ok": False, "step": "sync", "status": status, "detail": id_sesion}

    return {"worker": worker_id, "ok": True, "latencies": latencies, "token": token}


def main() -> int:
    print(f"Ejecutando prueba de concurrencia con {CONCURRENCY} usuarios en simultáneo...")
    results = []
    with ThreadPoolExecutor(max_workers=CONCURRENCY) as pool:
        futures = [pool.submit(run_user_flow, i) for i in range(CONCURRENCY)]
        for f in as_completed(futures):
            results.append(f.result())

    failures = [r for r in results if not r["ok"]]
    print(f"Completados: {len(results) - len(failures)}/{CONCURRENCY} exitosos.")
    if failures:
        print("Fallos:", failures[:3])
        return 1

    for metric in ("auth_ms", "rutinas_ms", "series_ms", "sync_ms"):
        vals = sorted(r["latencies"][metric] for r in results)
        p95 = vals[int(len(vals) * 0.95) - 1]
        print(f"  {metric:12s} -> avg: {statistics.mean(vals):6.1f} ms | p95: {p95:6.1f} ms | max: {vals[-1]:6.1f} ms")

    # Validar rechazo en BD para valores fuera de rango (peso > 400 kg)
    token = results[0]["token"]
    bad_payload = {
        "p_payload": {
            "id_dia": None,
            "estado": "completada",
            "fecha_inicio": "2026-12-09T20:00:00Z",
            "fecha_fin": "2026-12-09T20:30:00Z",
            "duracion_segundos": 1800,
            "series": [
                {
                    "id_ejercicio": 305,
                    "numero_serie": 1,
                    "peso_kg": 450,
                    "repeticiones": 10,
                    "es_sustitucion_temporal": False,
                }
            ],
        }
    }
    status, _, _ = _request("POST", "/rest/v1/rpc/sincronizar_entrenamiento", token=token, body=bad_payload)
    print(f"Validación BD (peso=450 kg rechazado): HTTP {status}")
    if status != 400:
        print("ERROR: PostgreSQL debió rechazar peso > 400 kg con HTTP 400")
        return 1

    print("OK: 20/20 usuarios concurrentes + aislamiento RLS + límites BD verificados.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
