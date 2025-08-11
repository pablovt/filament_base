#syntax=docker/dockerfile:1

##
## Base FrankenPHP (PHP 8.3)
##
FROM dunglas/frankenphp:1-php8.3 AS base

WORKDIR /app

# libs úteis p/ Laravel
RUN apt-get update && apt-get install -y --no-install-recommends \
    acl file git unzip curl nano \
    libjpeg62-turbo-dev libpng-dev libfreetype6-dev libzip-dev libonig-dev libicu-dev libpq-dev \
 && rm -rf /var/lib/apt/lists/*

# extensões comuns
RUN set -eux; \
    install-php-extensions @composer \
        apcu intl gd exif zip bcmath pdo_mysql pdo_pgsql opcache redis pcntl sockets

ENV COMPOSER_ALLOW_SUPERUSER=1
ENV PHP_INI_SCAN_DIR=":$PHP_INI_DIR/app.conf.d"
COPY frankenphp/conf.d/10-app.ini $PHP_INI_DIR/app.conf.d/

# Caddy/FrankenPHP
COPY frankenphp/Caddyfile /etc/caddy/Caddyfile

# Script de entrada: cria projeto se faltar /app/artisan e ajusta permissões
COPY frankenphp/docker-entrypoint.sh /usr/local/bin/docker-entrypoint
RUN chmod +x /usr/local/bin/docker-entrypoint
ENTRYPOINT ["docker-entrypoint"]

EXPOSE 8080
HEALTHCHECK --start-period=60s CMD curl -f http://localhost:2019/metrics || exit 1

##
## DEV (com Xdebug e watch)
##
FROM base AS dev
ENV APP_ENV=dev XDEBUG_MODE=off XDEBUG_CLIENT_HOST=host.docker.internal XDEBUG_CLIENT_PORT=9003
RUN mv "$PHP_INI_DIR/php.ini-development" "$PHP_INI_DIR/php.ini"
RUN install-php-extensions xdebug
COPY frankenphp/conf.d/20-app.dev.ini $PHP_INI_DIR/app.conf.d/
CMD [ "frankenphp", "run", "--config", "/etc/caddy/Caddyfile", "--watch" ]

##
## PROD
##
FROM base AS prod
ENV APP_ENV=prod
RUN mv "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini"
COPY frankenphp/conf.d/20-app.prod.ini $PHP_INI_DIR/app.conf.d/
CMD [ "frankenphp", "run", "--config", "/etc/caddy/Caddyfile" ]
