FROM node:20-alpine
WORKDIR /app
COPY package*.json ./
RUN npm install --omit=dev
COPY . .
ARG APP_VERSION=1.0.0
ARG APP_BANNER="Cats vs Dogs"
ENV APP_VERSION=$APP_VERSION APP_BANNER=$APP_BANNER PORT=3000
USER node
EXPOSE 3000
CMD ["node", "server.js"]
