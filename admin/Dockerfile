# Back-office (INTAKE §15, ADR-004): the React build served by nginx, as an unprivileged user.
# Built from the repository root (docker-compose.yml): it uses the shared theme renderer and the
# app's fonts and logos. /config.js (API address and public key) is written at start-up.

FROM node:24-alpine AS build
WORKDIR /repo/admin
COPY admin/package.json admin/package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY shared/theme-schema/src /repo/shared/theme-schema/src
COPY mobile/assets/fonts /repo/mobile/assets/fonts
COPY assets/branding /repo/assets/branding
COPY admin/ ./
RUN npm run build

FROM nginxinc/nginx-unprivileged:1.29-alpine
COPY admin/nginx/default.conf.template /etc/nginx/templates/default.conf.template
COPY --from=build /repo/admin/dist /usr/share/nginx/html
EXPOSE 8080
