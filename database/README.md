# database/ — carpeta simple (no es submódulo)

Vive en el repo padre porque solo contiene schema y migraciones.

## Cómo usar

- Edita `init.sql` para el schema inicial.
- Migraciones futuras: `001_descripcion.sql`, `002_...`, aplicadas en orden numérico.
- Nunca guardes credenciales aquí: usa `.env` (ignorado por git) y documenta
  las variables en un `.env.example` cuando exista el stack.

## Cuando haya docker-compose

El servicio `postgres` montará este `init.sql` en `/docker-entrypoint-initdb.d/`.
