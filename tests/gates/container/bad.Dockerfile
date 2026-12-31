# Deliberately bad: a floating tag and a root user.
FROM node:latest
COPY src /src
USER root
CMD ["node", "/src/main.ts"]
