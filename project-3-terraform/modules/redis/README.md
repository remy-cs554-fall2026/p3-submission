# Redis Docker module

Runs one Redis container on a caller-managed Docker network. The module downloads the tagged Redis image, mounts a named Docker volume at `/data`, enables append-only persistence, and waits for the `redis-cli ping` health check. The image stays in the local Docker cache after destroy. The container listens on TCP `6379` on its Docker network. It has no published host ports.

## Inputs

| Name | Type | Required | Description |
| --- | --- | --- | --- |
| `name` | string | Yes | Unique container name and Docker DNS hostname. The module appends `-data` for the volume name. |
| `network_name` | string | Yes | Existing Docker network to join. Pass a network resource's name to declare the dependency. |
| `image` | string | No | Redis Docker image with an explicit tag or digest. Defaults to `redis:7-alpine`. Requires the Redis server and `redis-cli`. |

## Outputs

| Name | Type | Description |
| --- | --- | --- |
| `container_name` | string | Container name a client on the same network can use for `REDIS_HOST`. |
| `volume_name` | string | Name of the Redis data volume managed by Terraform. |

For example, a caller with a `docker_network.services` resource can use the module as follows.

```hcl
module "redis" {
  source       = "./modules/redis"
  name         = "example-redis"
  network_name = docker_network.services.name
}
```

Use a distinct name for each instance sharing a Docker daemon. The caller supplies the `kreuzwerker/docker` provider and controls the network and any client services. The volume is an independent Terraform resource, so an application-container replacement leaves it available. Destroying the module removes the volume and its data.
