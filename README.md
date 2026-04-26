<<<<<<< HEAD
![Monks logo](monks_logo.png)

Monks' Knowledge Base Platform
=======
# MonkDoc

Repositorio del MVP de MonkDoc dividido por capas:

- `frontend/`: app Flutter web con UI modular, `go_router`, `Riverpod` y mocks listos para integrar Firebase.
- `backend/`: placeholder para futura implementación backend.

## Frontend

```bash
cd frontend
flutter pub get
flutter run -d chrome
```

## Estado actual

- UI web dark/lila basada en los frames de Figma provistos.
- Router centralizado con rutas nombradas.
- Arquitectura por features con capas `presentation / domain / data`.
- Repositorios y datasources mock preparados para reemplazo futuro por Firebase.
>>>>>>> 3150238 (Initial commit MonkDoc UI)
