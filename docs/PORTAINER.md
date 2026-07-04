# Portainer

## Local

1. Run `mise run portainer-up`.
2. Open `http://localhost:9000`.
3. Register the local Docker environment.
4. Add `runtime/local/docker-compose.yml` as a stack.
5. Use Portainer logs and restart actions to inspect Hermes services.

## VPS

1. Run Portainer CE Server on the management VPS.
2. Run Portainer Agent on each Hermes VPS.
3. Register each remote environment from Portainer CE.
4. Deploy `runtime/stacks/hermes-stack.yml` from the Git repository.

Portainer is a control plane. Hermes containers are not dependent on Portainer
after deployment.
