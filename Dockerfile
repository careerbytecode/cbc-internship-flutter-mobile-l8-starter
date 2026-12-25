FROM dart:stable AS build
WORKDIR /app
COPY . .
RUN dart compile exe bin/serve.dart -o /app/server

FROM debian:stable-slim
WORKDIR /app
COPY --from=build /app/server /app/server
COPY --from=build /app/data/app.json /app/data/app.json
ENV PORT=8000
EXPOSE 8000
RUN useradd -m app && chown -R app /app/data
USER app
CMD ["/app/server"]   # built from bin/serve.dart
