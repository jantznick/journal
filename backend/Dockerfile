FROM node:24-alpine

WORKDIR /app

COPY package*.json ./
COPY prisma ./prisma/

RUN npm ci

RUN npx prisma generate

COPY . .
# npm is only needed to build; without it (and its bundled libraries) there is less to attack at run time
RUN rm -rf /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/corepack /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack /opt/yarn* /usr/local/bin/yarn /usr/local/bin/yarnpkg
# Alpine's security fixes since this base image was published
RUN apk upgrade --no-cache

EXPOSE 3001

CMD ["node", "server.js"]
