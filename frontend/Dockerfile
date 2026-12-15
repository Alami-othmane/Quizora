FROM debian:bookworm-slim AS build
ARG FLUTTER_VERSION=3.47.8
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl git unzip xz-utils && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch ${FLUTTER_VERSION} https://github.com/flutter/flutter.git /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}"
RUN flutter config --no-analytics --no-enable-linux-desktop --no-enable-android && flutter precache --web
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN --mount=type=cache,target=/root/.pub-cache flutter pub get --enforce-lockfile
COPY . .
RUN --mount=type=cache,target=/root/.pub-cache flutter build web --release --no-pub --no-web-resources-cdn

FROM nginxinc/nginx-unprivileged:1.28-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/build/web /usr/share/nginx/html
EXPOSE 8080
