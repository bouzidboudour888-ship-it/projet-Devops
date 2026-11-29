ARG NODE_VERSION=24
FROM node:${NODE_VERSION}-alpine

WORKDIR /app
COPY server.js .
USER node

EXPOSE 3000
CMD ["node", "server.js"]