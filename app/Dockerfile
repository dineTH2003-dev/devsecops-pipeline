# Build stage: has npm and the compiler, and is thrown away.
FROM node:26.15.1-trixie-slim@sha256:a74d637856659a6f5bb7e8e815a0c9c0be1901711ae0d0279c1e8a53e8d0c27e AS build
WORKDIR /src
COPY package.json package-lock.json .npmrc ./
RUN npm ci --no-audit --no-fund
COPY tsconfig.json tsconfig.build.json ./
COPY src ./src
RUN npm run build

# Final stage: Node.js only. No shell, package manager or compiler.
FROM gcr.io/distroless/nodejs26-debian13:nonroot@sha256:1999add58ac3e8267655ac284abb7a518edd4bc39c2d41fa77beb50844421661
WORKDIR /app
ENV NODE_ENV=production
# The service has no runtime dependencies, so node_modules is not needed.
COPY --from=build /src/package.json ./
COPY --from=build /src/dist ./dist
# Numeric, so that Kubernetes can check runAsNonRoot without reading /etc/passwd.
USER 65532:65532
EXPOSE 8080
# The base image's entrypoint is node.
CMD ["dist/main.js"]
