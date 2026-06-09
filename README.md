# MonkDoc

Repositorio del MVP de MonkDoc dividido por capas:

- `frontend/`: app Flutter web con UI modular, `go_router`, `Riverpod` y mocks listos para integrar Firebase.
- `backend/`: placeholder para futura implementación backend.

## Frontend

```bash
cd frontend
flutter pub get
cp .env.example .env
flutter run -d chrome --dart-define-from-file=.env
```

## Estado actual

- UI web dark/lila basada en los frames de Figma provistos.
- Router centralizado con rutas nombradas.
- Arquitectura por features con capas `presentation / domain / data`.
- Repositorios y datasources mock preparados para reemplazo futuro por Firebase.
