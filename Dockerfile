# 1. Image de départ : nginx sur Alpine Linux, déjà prêt à servir des pages web
FROM nginx:alpine

# 2. Numéro de version, donné au moment du build (« dev » si on l'oublie)
ARG VERSION=dev

# 3. On copie UNIQUEMENT les fichiers du site dans le dossier servi par nginx
COPY *.html *.css /usr/share/nginx/html/

# 4. On écrit la version dans le pied de page de chaque page
RUN sed -i "s/__VERSION__/${VERSION}/g" /usr/share/nginx/html/*.html

# 5. Documentation : nginx écoute sur le port 80 dans le conteneur
EXPOSE 80
