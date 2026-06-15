# Production Web Dockerfile that ACCEPTS the VITE_* env vars as build args
# and threads them into the build stage. Mirrors timiimit's upstream
# UT4MasterServer.Web/.docker/Dockerfile but with ARG/ENV declarations so
# that --build-arg actually reaches Vite.
#
# Vite's loadEnv() reads process.env for keys prefixed with VITE_, so making
# them real ENVs at build time is sufficient — no .env file needed.

FROM node:lts-alpine AS build-stage

ARG VITE_API_URL
ARG VITE_BASIC_AUTH
ARG VITE_RECAPTCHA_SITE_KEY
ENV VITE_API_URL=${VITE_API_URL}
ENV VITE_BASIC_AUTH=${VITE_BASIC_AUTH}
ENV VITE_RECAPTCHA_SITE_KEY=${VITE_RECAPTCHA_SITE_KEY}

WORKDIR /app/
COPY package*.json /app/
COPY tsconfig*.json /app/
RUN npm ci
COPY ./ /app/
RUN npm run build

FROM nginxinc/nginx-unprivileged
COPY --from=build-stage /app/dist/ /usr/share/nginx/html
COPY nginx.conf /etc/nginx/nginx.conf
ENTRYPOINT ["nginx", "-g", "daemon off;"]
EXPOSE 80
