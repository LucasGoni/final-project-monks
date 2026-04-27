# MonkDoc Backend

Backend serverless orientado a Firebase Functions para la capa de negocio.

## Alcance actual

Esta implementación cubre solamente el dominio de `auth/login`:

- provisionar perfil interno al crear un usuario en Firebase Auth
- sincronizar estado de sesión de negocio
- asignar rol inicial
- exponer una sesión bootstrap segura para el frontend
- permitir cambios administrativos de rol y estado

## Estructura

```text
backend/
  functions/
    package.json
    tsconfig.json
    src/
      index.ts
      config/
      core/
      shared/
      users/
      auth/
```

## Idea de arquitectura

- `Firebase Auth` resuelve autenticación técnica.
- `Cloud Functions` resuelve autorización y negocio.
- `Firestore` persiste perfiles internos.
- `Frontend` consume la sesión bootstrap y nunca asigna roles por sí solo.

## Funciones expuestas

- `onAuthUserCreated`
- `onAuthUserDeleted`
- `bootstrapUserSession`
- `setUserRole`
- `setUserStatus`

## Próximo paso operativo

1. Entrar a `backend/functions/`
2. Instalar dependencias
3. Inicializar `firebase.json` y `.firebaserc` en la raíz del repo
4. Deployar funciones al proyecto `monkdoc-17a9f`

## Notas

- Este backend está desacoplado del frontend actual.
- La integración del frontend con estas funciones se puede hacer en un siguiente paso.
