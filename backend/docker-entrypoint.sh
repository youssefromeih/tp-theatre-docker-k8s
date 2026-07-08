#!/bin/sh
set -eu

# Permet d'utiliser des secrets montés en fichier, sans mettre les mots de passe dans l'image.
if [ -n "${SPRING_DATASOURCE_PASSWORD_FILE:-}" ] && [ -f "${SPRING_DATASOURCE_PASSWORD_FILE}" ]; then
  export SPRING_DATASOURCE_PASSWORD="$(cat "$SPRING_DATASOURCE_PASSWORD_FILE")"
fi

if [ -n "${JWT_SECRET_FILE:-}" ] && [ -f "${JWT_SECRET_FILE}" ]; then
  export JWT_SECRET="$(cat "$JWT_SECRET_FILE")"
fi

exec java ${JAVA_OPTS:-} -jar /app/app.jar
