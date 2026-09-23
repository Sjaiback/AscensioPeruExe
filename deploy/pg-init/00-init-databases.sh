#!/bin/bash
# Crea las dos bases del proyecto en el PostgreSQL único y carga los dumps
# según la base destino. Se ejecuta una sola vez al crear el contenedor.
set -e

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
	CREATE DATABASE "CRM_Ascencio";
	CREATE DATABASE ascencio;
EOSQL

echo ">> cargando 01_cmr_ascencio.sql -> CRM_Ascencio"
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "CRM_Ascencio" -f /seed/01_cmr_ascencio.sql

echo ">> cargando 04_vistas_crm.sql -> CRM_Ascencio"
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "CRM_Ascencio" -f /seed/04_vistas_crm.sql

echo ">> cargando 02_ascencio_schema.sql -> ascencio"
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "ascencio" -f /seed/02_ascencio_schema.sql

echo ">> cargando 03_ascencio_seed.sql -> ascencio"
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "ascencio" -f /seed/03_ascencio_seed.sql

echo ">> seed completo"