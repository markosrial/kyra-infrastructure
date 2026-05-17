# kyra-common-infra

This contains all the middleware services used by KYRA services.

## Inventory

- Common infrastructure:
  - Keycloak: IAM service (+Postgres as Database)
- IA infrastructure:
  - Ollama & Open-WebUI: AI services

## Usage for local development 

- Open a Terminal
- Navigate to the `dev` folder for the desired component to install
- Run command `docker-compose up -d`
  - (Optional) Change the compose name in the `.env` file

### Useful commands

- Get a keycloak token:
  ```shell
  curl -X POST 'http://localhost:9010/realms/<realm>/protocol/openid-connect/token' -H 'Content-Type: application/x-www-form-urlencoded' -d 'client_id=<clientID>' -d 'username=<username>' -d 'password=<password>' -d 'grant_type=password'
  ```
