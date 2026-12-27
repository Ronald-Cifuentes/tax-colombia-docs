FROM zensical/zensical:0.1.7@sha256:15a49523da2c9c2b306f7aa757ce97dbfab7b7aede0fc157e322a2013c01f75c AS build
WORKDIR /docs
COPY mkdocs.yml ./
COPY content ./content
RUN ["zensical", "build", "--strict"]

FROM nginxinc/nginx-unprivileged:1.31.7-alpine3.24-slim@sha256:a8cb0f33d51fa107c96fd2bd3a71aaf564ec131e9d2bdf8700944f0ed8b170d7
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /docs/site /usr/share/nginx/html
