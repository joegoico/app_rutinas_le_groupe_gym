---
name: offline-first-outbox
description: Define la arquitectura de persistencia local, ejecución sin señal en sala y cola Outbox para sincronizar entrenamientos. Usar al implementar repositorios locales, gestión de estado de sesión o sincronización.
---

# Protocolo Offline-First y Sincronización
1. **Persistencia inmediata en sala:** Al pulsar "Iniciar", creá la sesión en almacenamiento local (compatible con Flutter Web / IndexedDB y móvil). Cada cambio de peso, repeticiones o serie completada debe persistirse localmente en el acto sin depender de internet.
2. **Precarga inteligente:** Al abrir o iniciar un día, consultá `obtener_ultimas_cargas` (con fallback a caché local) para precargar el último peso y repeticiones de cada ejercicio del alumno.
3. **Cancelación limpia:** Si el alumno confirma "Cancelar", eliminá la sesión del almacenamiento local. Nunca envíes sesiones canceladas a `sincronizar_entrenamiento`.
4. **Outbox atómico:** Al pulsar "Finalizar", marcá la sesión como `completada` en la cola Outbox local y dispará la RPC `sincronizar_entrenamiento(p_payload)` apenas haya conectividad, eliminando el ítem del Outbox solo tras recibir el `id_sesion` de confirmación.
