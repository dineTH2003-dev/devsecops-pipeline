# Deliberately outdated: Node.js 18 on Alpine 3.16, both past end of life.
FROM node:18.12.0-alpine3.16@sha256:1f09c210a17508d34277971b19541a47a26dc5a641dedc03bd28cff095052996
WORKDIR /app
COPY src ./src
USER 1000:1000
CMD ["node", "src/main.ts"]
