# Étape de build : Node est utilisé uniquement pour générer les fichiers statiques
FROM node:20-alpine AS build
WORKDIR /workspace

COPY package*.json ./
RUN npm ci

COPY . .
RUN npm run build

# Image finale : Nginx uniquement, sans Node ni npm
FROM nginx:1.27-alpine

COPY --from=build /workspace/dist /usr/share/nginx/html
COPY nginx.conf.template /etc/nginx/templates/default.conf.template

EXPOSE 80
