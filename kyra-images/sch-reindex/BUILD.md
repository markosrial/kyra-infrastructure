# Deploying the Logstash ETL Pipeline

This document describes how to build and publish a new version of the **KYRA Elastic book-trackers-extended reindex** Docker image.

---

## 1. Define the image version

Choose the version to publish.

```bash
DOCKERHUB_REPO=markosrial
SCH_VERSION=1.0
```

> **Note:** Replace `1.0` with the desired version (for example `1.1` or `2.0`).

---

## 2. Build the Docker image

Build the Docker image locally.

```bash
docker build --platform linux/amd64 -t kyra-es-reindexer:<SCH_VERSION> .
```

---

## 3. Authenticate with Docker Hub

Log in to Docker Hub.

```bash
docker login
```

---

## 4. Tag the image

Tag the image with both the version number and the `latest` tag.

```bash
docker tag kyra-es-reindexer:<SCH_VERSION> <DOCKERHUB_REPO>/kyra-es-reindexer:<SCH_VERSION>

docker tag kyra-es-reindexer:<SCH_VERSION> <DOCKERHUB_REPO>/kyra-es-reindexer:latest
```

---

## 5. Push the image to Docker Hub

Publish both tags.

```bash
docker push <DOCKERHUB_REPO>/kyra-es-reindexer:<SCH_VERSION>

docker push <DOCKERHUB_REPO>/kyra-es-reindexer:latest
```

---

# Deploy

The deployment is managed from the infrastructure repository.

Repository:

```text
kyra-data-infra/es-reindexer
```

Update the image version in the `docker-compose.yml` if necessary:

```yaml
image: <DOCKERHUB_REPO>/kyra-es-reindexer:<SCH_VERSION>
```

Start (or update) the service:

```bash
docker compose up -d
```

If the service is already running and a new image has been published, pull the latest version before starting it:

```bash
docker compose pull
docker compose up -d
```

---

## Verify the deployment

Check that the container is running correctly:

```bash
docker ps
```

Inspect the logs:

```bash
docker logs -f <container_name>
docker exec <container_name> reindex.sh
```

The script should start successfully and execute according to the configured environment variables.