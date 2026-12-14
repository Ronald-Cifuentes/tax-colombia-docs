FROM zensical/zensical:0.1.6@sha256:5cbe3581f57808251c178b4ec5176f73a4c4189d485b2579d25126a31ea91f9d AS build
WORKDIR /docs
COPY mkdocs.yml ./
COPY content ./content
RUN ["zensical", "build", "--strict"]

FROM nginxinc/nginx-unprivileged:1.31.7-alpine3.24-slim@sha256:a8cb0f33d51fa107c96fd2bd3a71aaf564ec131e9d2bdf8700944f0ed8b170d7
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /docs/site /usr/share/nginx/html
