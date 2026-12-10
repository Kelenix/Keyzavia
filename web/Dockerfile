# Public pages (INTAKE §19, ADR-054): privacy policy, account deletion and the sign-in code
# e-mail read by the auth service. Static files served by nginx as an unprivileged user; built
# from the repository root (docker-compose.yml) to take the logo. /config.js (API address and
# public key) is written at start-up.
FROM nginxinc/nginx-unprivileged:1.29-alpine
COPY web/nginx/default.conf.template /etc/nginx/templates/default.conf.template
COPY web/public /usr/share/nginx/html
COPY assets/branding/keyzavia-logo-horizontal.svg /usr/share/nginx/html/logo.svg
EXPOSE 8080
