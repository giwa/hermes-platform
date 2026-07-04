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

## Admin Console Use

Use Portainer for prepared runtime actions:

- Add a prepared VPS: register its Portainer Agent from `Environments`.
- Deploy or redeploy Hermes: use Git-backed Stacks.
- Restart services: use `Containers` or `Stacks`.
- Inspect logs: use `Containers` logs.
- Remove deployed stacks: remove the Stack from the target Environment.

Use command-line tasks for infrastructure lifecycle and disaster recovery:

```bash
STACK=prod mise run server:add
mise run recover:vps
STACK=prod CONFIRM_DELETE=destroy mise run server:delete
```

Portainer does not replace restic restore. Restore backups on the target host,
then use Portainer to verify Stacks, Containers, Volumes, Grafana, and Uptime
Kuma.
