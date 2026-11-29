# Réponses au TP Docker : Orbitask dans un conteneur

## Étape 1

**1. À quoi sert chaque morceau de `docker run -d --name web -p 8080:80 nginx:alpine` ?**

- `docker run` : crée un conteneur à partir d'une image, puis le démarre.
- `-d` (detached) : le conteneur tourne en arrière-plan, le terminal reste libre.
- `--name web` : donne le nom « web » au conteneur (sinon Docker en invente un).
- `-p 8080:80` : publie un port, le port 8080 de ma machine est redirigé vers le port 80 du conteneur.
- `nginx:alpine` : l'image utilisée (nginx, version basée sur Alpine Linux).

**2. Pourquoi `web3` échoue-t-il, alors que `web` et `web2` écoutent tous les deux sur le port 80 ?**

Le port 80 est celui du *conteneur* : chaque conteneur a son propre réseau isolé, donc deux conteneurs peuvent tous les deux écouter sur leur port 80 sans conflit. Le conflit vient du port *de la machine hôte* : 8080 est déjà pris par `web`, et un port de l'hôte ne peut être publié que par un seul conteneur. Docker renvoie « port is already allocated » et `web3` reste à l'état *Created* (créé mais jamais démarré) dans Docker Desktop.

**3. Que donnent les deux `uname -r` ? Où tourne le noyau Linux ? Conteneur vs machine virtuelle ?**

Les deux (Alpine et Ubuntu) affichent la même version de noyau (du type `5.15.x-microsoft-standard-WSL2` sous Windows, ou `x.y.z-linuxkit` sous macOS), alors que les distributions sont différentes. Ce noyau n'est pas celui de Windows ou macOS : c'est celui de la petite machine virtuelle Linux lancée par Docker Desktop (WSL 2 sous Windows). Tous les conteneurs **partagent le noyau** de cette VM. Un conteneur n'embarque donc pas son propre noyau : il n'est qu'un processus isolé (avec ses fichiers, son réseau) qui utilise le noyau de l'hôte. Une machine virtuelle, elle, embarque un système complet avec son propre noyau et du matériel simulé : elle est plus lourde et plus lente à démarrer, alors qu'un conteneur est léger et démarre en quelques secondes.

## Étape 2

**4. Pourquoi ne pas simplement écrire `COPY . /usr/share/nginx/html/` ?**

Parce que tout ce qui est dans le dossier serait copié dans le dossier servi par nginx, donc téléchargeable par n'importe quel visiteur : l'historique `.git` (tout le code, d'anciennes versions, parfois des secrets), `tests`, le `Dockerfile`, `compose.yaml`, `.github`... Cela expose des informations internes et alourdit l'image. Avec `COPY *.html *.css`, on ne copie que ce que le site publie réellement.

**5. À l'étape 2.5, le pied de page affiche `dev`. Pourquoi ?**

On a construit l'image sans `--build-arg VERSION=...`. L'`ARG VERSION=dev` prend alors sa valeur par défaut, `dev`, et le `sed` remplace `__VERSION__` par `dev` dans les pages.

**6. Pourquoi passer la version avec `--build-arg` plutôt que l'écrire directement dans le Dockerfile ?**

Un seul Dockerfile sert pour toutes les versions : il ne change jamais. La version vient de Git (`git describe --tags`), donc elle est toujours cohérente avec le code construit, sans modification manuelle, sans risque d'oubli ou d'erreur et sans commit supplémentaire à chaque release.

## Étape 3

**7. Après `rm -f` puis `run`, la modification a disparu. Pourquoi ? Comment corrige-t-on un site en production ?**

Une image est en lecture seule. Le conteneur ajoute dessus une fine couche d'écriture temporaire, où est allée la modification faite à la main. Quand on supprime le conteneur, cette couche est détruite ; le nouveau conteneur repart de l'image d'origine, intacte. En production, on ne modifie donc jamais un conteneur à la main : on corrige les fichiers sources, on commite (et on crée un tag), on reconstruit une nouvelle image, puis on remplace l'ancien conteneur par un nouveau issu de cette image. Le changement est ainsi tracé, reproductible et identique partout.

**8. Qu'est-ce qu'une image, qu'est-ce qu'un conteneur ?**

- Une **image** est un modèle figé, en lecture seule, qui contient le programme et tout ce dont il a besoin pour tourner.
- Un **conteneur** est une instance en cours d'exécution (ou arrêtée) d'une image, comme un objet est créé à partir d'une classe.

## Étape 4

(4.1 : `CACHED` signifie que Docker a réutilisé la couche déjà construite, car ni l'instruction ni les fichiers concernés n'ont changé, au lieu de la refaire.)

**9. Après la modification de `style.css`, quelles étapes ont été refaites, et pourquoi ?**

`FROM` et `ARG` restent en `CACHED` : rien n'y a changé. L'étape `COPY *.html *.css` est refaite, car le contenu d'un des fichiers copiés a changé. Comme chaque couche dépend de la précédente, toutes les étapes qui suivent sont également refaites : le `RUN sed` est réexécuté (le `EXPOSE` ne fait qu'ajouter une métadonnée, instantanée). Les étapes situées avant le changement sont reprises du cache.

## Étape 5

**10. Pourquoi la modification de `index.html` apparaît-elle sur 8082 sans reconstruire, mais pas sur 8080 ?**

Sur 8082, le dossier du projet est monté (volume / bind mount) : nginx lit directement les fichiers de ma machine, donc toute modification enregistrée est visible immédiatement. Sur 8080, nginx sert la copie des fichiers faite dans l'image au moment du `docker build` : cette copie est figée. Pour voir le changement, il faut reconstruire l'image et recréer le conteneur.

**11. Quel est l'avantage d'un `compose.yaml` par rapport à trois commandes `docker run` ?**

Toute l'installation (images, ports, volumes) est décrite dans un seul fichier, lisible, versionné avec Git et partageable. Un seul `docker compose up -d` lance tout, un seul `docker compose down` arrête et supprime tout, sans retaper de longues commandes ni risquer de faire une erreur de port ou de nom. L'environnement est reproductible à l'identique par tous les membres de l'équipe.

## Bonus

Le service `local` du `compose.yaml` utilise `build:` avec `context: .` et `args: VERSION: local`, sur le port 8083. Lancement : `docker compose up -d --build`.
