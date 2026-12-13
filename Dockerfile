FROM zensical/zensical:0.1.6@sha256:5cbe3581f57808251c178b4ec5176f73a4c4189d485b2579d25126a31ea91f9d AS build
WORKDIR /docs
COPY mkdocs.yml ./
COPY content ./content
RUN ["zensical", "build", "--strict"]

FROM nginxinc/nginx-unprivileged:1.30.6-alpine3.24-slim@sha256:5d8bb9437d74a600ec5dbf90c035451c724dc33eac8d3a71078f6f8612c345f6
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /docs/site /usr/share/nginx/html
