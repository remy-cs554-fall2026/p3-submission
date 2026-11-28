# CS 554 Project 3 — Reproducible Infrastructure with Terraform

Terraform runs the instructor’s HTTP API and Redis on one Docker daemon. The API listens on container port `3000` and uses Docker DNS to resolve the Redis container name from `REDIS_HOST`. Each HTTP request increments both an in-process counter and the Redis key `requests`. [Submission overview](../README.md) · [Starter provenance](../SOURCE_BASELINE.md) · [Sanitized execution evidence](evidence/README.md)

```mermaid
flowchart LR
    client[Host shell or Codespaces terminal]
    endpoint["127.0.0.1:host_port"]
    subgraph docker[Local Docker daemon]
        subgraph net[Dedicated user-defined Docker bridge]
            api["Instructor HTTP API · TCP 3000"]
            redis["Redis · TCP 6379"]
        end
        volume["Named Redis volume · /data"]
    end
    client -->|HTTP| endpoint
    endpoint -->|Published API port| api
    api -->|Docker DNS and Redis protocol| redis
    redis -->|Append-only persistence| volume
```

**Figure 1. Local API and Redis traffic and storage.** A host shell sends HTTP to `127.0.0.1:<host_port>`, which Docker forwards to the API on container port `3000`. The API resolves Redis by name on the shared bridge and connects to Redis on port `6379`. Redis appends writes to files in the named volume mounted at `/data`.

Only the API has a published host port, bound to IPv4 loopback. Redis is reachable by both containers on the dedicated bridge. The bridge allows normal Docker egress, and processes with Docker access can attach other containers to it. Terraform waits for the Redis `PING` health check before starting the API. Each API request opens a Redis connection and reports any connection failure in `redisError`, so the verification checks the JSON as well as the HTTP status.

## Prerequisites and configuration

Use Terraform `1.9.0` or later, a reachable Docker daemon running Linux containers, Bash, `curl`, and `jq`. Run Docker and Terraform from the same shell so they use the same daemon. The first setup needs network access to download the provider and Docker images. The lifecycle was tested on Linux amd64 with Terraform `1.14.0`, Docker Engine `29.9.2`, and Docker provider `4.6.0`. [Remediation verification](evidence/08-remediation.md)

- **Ubuntu.** Install and start Docker Engine. Use an account that can run `docker info` against the daemon, and install Terraform and the shell tools. If you use a rootless daemon, point Terraform to its socket as shown below.
- **macOS.** Start Docker Desktop, install the Terraform build for your Mac's CPU, and use Bash for the walkthrough. If Desktop uses a socket under your home directory, set `DOCKER_HOST` as shown below.
- **Windows.** Start Docker Desktop in Linux-container mode. For WSL 2, enable Desktop integration for your distro, install Terraform and the shell tools inside it, and run the walkthrough there. Native Windows amd64 Terraform can also use Docker Desktop's named pipe from a Bash environment with `curl` and `jq`. The provider defaults to `npipe:////./pipe/docker_engine` and accepts the Desktop context's endpoint through `DOCKER_HOST` when needed.
- **Codespaces.** Open `remy-cs554-fall2026/p3-submission` on GitHub and select the branch designated in the course submission. Create a Codespace from **Code → Codespaces** on that branch and confirm it with `git branch --show-current`. Use its terminal for the Docker build and Terraform commands. Verify `docker info` reaches a Linux daemon and `command -v bash curl jq unzip sha256sum` finds the setup tools. If Docker is unavailable, use a Codespace configured with Docker support or one of the local setups above.

Check daemon access before starting. When the selected Docker context uses a nondefault endpoint and `DOCKER_HOST` is unset, export that endpoint so the provider can use it too. If you already set `DOCKER_CONTEXT` or `DOCKER_HOST`, make sure it selects the daemon you intend to use.

```bash
docker info --format 'Docker Engine {{.ServerVersion}} ({{.OSType}})'
docker context inspect "$(docker context show)" --format '{{.Endpoints.docker.Host}}'
# For a nondefault endpoint, with no existing Docker endpoint override:
# export DOCKER_HOST="$(docker context inspect "$(docker context show)" --format '{{.Endpoints.docker.Host}}')"
```

If the Codespace has no suitable Terraform CLI, install `1.14.0` for the current terminal session. This downloads the Linux build for the Codespace architecture and checks its SHA-256 digest before extraction.

```bash
tf_install=$(mktemp -d)
case "$(uname -m)" in
  x86_64) tf_arch=amd64 ;;
  aarch64|arm64) tf_arch=arm64 ;;
  *) printf 'Unsupported Codespace architecture\n' >&2; exit 1 ;;
esac
(
  set -e
  cd "$tf_install"
  tf_url=https://releases.hashicorp.com/terraform/1.14.0
  tf_zip="terraform_1.14.0_linux_${tf_arch}.zip"
  curl -fsSLO "$tf_url/$tf_zip"
  curl -fsSLO "$tf_url/terraform_1.14.0_SHA256SUMS"
  sha256sum --check --ignore-missing terraform_1.14.0_SHA256SUMS
  unzip -q "$tf_zip"
) && export PATH="$tf_install:$PATH" && terraform version
```

The committed lockfile pins Docker provider `4.6.0`. Terraform authenticated provider package checksums for `linux_amd64`, `linux_arm64`, `darwin_amd64`, `darwin_arm64`, and `windows_amd64`. The Docker lifecycle scenarios, fresh `terraform init -lockfile=readonly`, and `terraform validate` ran on Linux amd64. Coverage for the other four targets is limited to authenticated provider checksums. Fresh Codespaces bootstrap and core lifecycle subsequently passed with a recovered HTTP startup observation. [Acceptance record](evidence/09-fresh-codespaces-acceptance.md). [Platform verification](evidence/08-remediation.md)

| Root input | Type | Default | Purpose |
| --- | --- | --- | --- |
| `environment` | string | `dev` | Name suffix used to distinguish stacks and identify the API service. Must match the selected named workspace. |
| `host_port` | number | `18080` | Free unprivileged host TCP port forwarding to the API. |
| `api_image` | string | `cs454-project3-api:1.0` | Locally available API image tag or digest. Build the supplied Dockerfile for the default. |

| Configuration | Terraform workspace | Variable file | API port | Docker name prefix |
| --- | --- | --- | --- | --- |
| dev | `dev` | `environments/dev.tfvars.example` | `18080` | `cs554-p3-dev-` |
| test | `test` | `environments/test.tfvars.example` | `18082` | `cs554-p3-test-` |

The `.tfvars.example` files contain public example values. Pass the scenario file explicitly with `-var-file`. Terraform checks that the workspace and environment match during plan, apply, and destroy, including operations that target the Redis image. Select `dev` with `environment = "dev"` and `test` with `environment = "test"`. For a custom stack, select or create a named workspace matching the `environment` value in your variable file. Existing matching named workspaces can be reused with their current state. Create and apply each saved plan in the same named workspace. Saved plans embed the configuration that created them, so discard old saved plans and generate new ones after upgrading.

Workspace validation is an operational safeguard against accidental workspace and environment mismatches. Filesystem and Docker daemon permissions enforce the security boundary for state and Docker resources. Direct state overrides, including the legacy `-state` option, are outside the supported workflow.

The `default` workspace is reserved. If an earlier checkout has a stack in `default`, use its original configuration, state, and inputs to review and tear down that stack before starting the named-workspace walkthrough. The new workspace starts with its own state.

Run one environment at a time and destroy it before applying the other. The Redis module owns a Redis container, image reference, and named volume and can be reused on another Docker network. [Redis module inputs and outputs](modules/redis/README.md)

## 1. Build, deploy, and verify dev

Start from the repository root with an empty dev workspace and free loopback ports 18080, 18081, and 18082. Use a dedicated Bash session. Keep that session open through the walkthrough so the functions, input arrays, and temporary plan directory remain available. Commands stop on an error, and the assertions print a named `PASS` or `FAIL`.

```bash
set -e -o pipefail

verify() {
  local label=$1
  shift
  if "$@"; then
    printf 'PASS: %s\n' "$label"
  else
    printf 'FAIL: %s\n' "$label" >&2
    return 1
  fi
}

plan_actions() {
  terraform show -json "$1" | jq -e --argjson expected "$2" '
    [.resource_changes[]? | select(.change.actions != ["no-op"]) |
      [.address, .change.actions]] | sort == ($expected | sort)
  ' >/dev/null
}

api_get() {
  local url
  url=$(terraform output -raw api_url) || return
  curl --noproxy 127.0.0.1 --fail --silent --show-error \
    --retry 8 --retry-connrefused --retry-delay 1 --max-time 5 "$url"
}

volume_identity() {
  docker volume inspect "$1" --format '{{.Name}} {{.CreatedAt}}'
}

has_redis_data_mount() {
  docker container inspect "$1" --format '{{json .Mounts}}' |
    jq -e --arg volume "$2" '
      any(.[]; .Type == "volume" and .Name == $volume and .Destination == "/data")
    ' >/dev/null
}

refuses_connection() {
  local status=0
  curl --noproxy 127.0.0.1 --silent --max-time 3 "$1" >/dev/null || status=$?
  test "$status" -eq 7
}

cd project-3-terraform
docker version
terraform version
docker build -t cs454-project3-api:1.0 ./app
docker image inspect cs454-project3-api:1.0 --format '{{.Id}}'

verify 'locked provider initialization' terraform init -lockfile=readonly
verify 'Terraform formatting' terraform fmt -check -recursive
verify 'Terraform configuration' terraform validate
terraform workspace select -or-create dev

dev=(-var-file=environments/dev.tfvars.example)
plans=$(mktemp -d)
create_stack='[
  ["docker_network.private", ["create"]],
  ["docker_container.api", ["create"]],
  ["module.redis.docker_container.redis", ["create"]],
  ["module.redis.docker_image.redis", ["create"]],
  ["module.redis.docker_volume.data", ["create"]]
]'
terraform plan "${dev[@]}" -out="$plans/dev-initial.tfplan"
verify 'dev plan creates exactly five stack resources' plan_actions "$plans/dev-initial.tfplan" "$create_stack"
terraform apply "$plans/dev-initial.tfplan"
terraform output
terraform state list
```

Pause other requests during the counter assertions. `api_get` retries connection refusals during API startup. A fresh Codespaces run also observed curl error 52 (empty reply) immediately after test provisioning; subsequent calls succeeded. If this occurs, allow bounded retries using `curl --noproxy 127.0.0.1 --retry 5 --retry-all-errors --retry-delay 1 --max-time 5 -fsS "$(terraform output -raw api_url)"`. Then compare two successful responses, since retry requests can increment counters. If errors persist, inspect Docker container status and API logs before continuing. The five managed addresses in state are the bridge, API container, Redis container, Redis volume, and Redis image. The API image is a local prerequisite that the API container references.

```bash
first=$(api_get)
second=$(api_get)
printf '%s\n%s\n' "$first" "$second"
printf '%s\n%s\n' "$first" "$second" | verify 'HTTP calls increment the same Redis key' jq -e -s '
  length == 2 and
  all(.[]; .redisError == null and (.redisCount | type) == "number") and
  .[1].redisCount == .[0].redisCount + 1
'

api=$(terraform output -raw api_container_name)
redis=$(terraform output -raw redis_container_name)
network=$(terraform output -raw network_name)
volume=$(terraform output -raw redis_volume_name)
network_info=$(docker network inspect "$network")
api_binding=$(docker port "$api" 3000/tcp)
redis_bindings=$(docker port "$redis")
requests=$(docker exec "$redis" redis-cli --raw GET requests)
http_count=$(jq -er .redisCount <<< "$second")

verify 'bridge contains only API and Redis' jq -e --arg api "$api" --arg redis "$redis" '
  .[0] | .Driver == "bridge" and
  ([.Containers[].Name] | sort) == ([$api, $redis] | sort)
' <<< "$network_info"
verify 'API publishes only on 127.0.0.1:18080' test "$api_binding" = '127.0.0.1:18080'
verify 'Redis has no published host port' test -z "$redis_bindings"
verify 'Redis mounts the named volume at /data' has_redis_data_mount "$redis" "$volume"
verify 'HTTP response identifies the API and Redis DNS name' jq -e --arg api "$api" --arg redis "$redis" '
  .service == $api and .redisHost == $redis
' <<< "$second"
verify 'Redis directly reports the HTTP response count' test "$requests" = "$http_count"
```

## 2. Change only the published HTTP port

The first plan should be empty. Docker sets port bindings at container creation, so the next plan should replace only the API container. Its name and internal port `3000` are stable. Use the changed port override for subsequent dev plans and teardown.

```bash
verify 'dev is converged before the port change' \
  terraform plan -no-color -detailed-exitcode "${dev[@]}" | tee "$plans/dev-before-port.txt"
dev_changed=("${dev[@]}" -var=host_port=18081)
api_replacement='[["docker_container.api", ["delete", "create"]]]'
api_id_before_port=$(docker container inspect "$api" --format '{{.Id}}')
terraform plan "${dev_changed[@]}" -out="$plans/dev-port.tfplan"
terraform show -no-color "$plans/dev-port.tfplan" | tee "$plans/dev-after-port.txt"
verify 'port change replaces only the API' plan_actions "$plans/dev-port.tfplan" "$api_replacement"
```

**Apply the API replacement.** This deletes the old API container and briefly interrupts HTTP service.

```bash
terraform apply "$plans/dev-port.tfplan"
```

```bash
api_url=$(terraform output -raw api_url)
api_binding=$(docker port "$api" 3000/tcp)
api_id=$(docker container inspect "$api" --format '{{.Id}}')
verify 'Terraform now reports port 18081' test "$api_url" = 'http://127.0.0.1:18081'
verify 'Docker now publishes on loopback port 18081' test "$api_binding" = '127.0.0.1:18081'
verify 'port change created a new API container' test "$api_id" != "$api_id_before_port"
verify 'old port 18080 refuses connections' refuses_connection 'http://127.0.0.1:18080'
api_get | verify 'new endpoint reaches Redis' jq -e '.redisError == null and (.redisCount | type) == "number"'
```

## 3. Replace the API and verify counter persistence

Capture the API and Redis IDs, volume identity, and latest counters before forcing a replacement of `docker_container.api`. Pause other requests during this test. The first GET through the new API should return `localCount` of 1 and advance the existing Redis count by one.

```bash
before=$(api_get)
api_id_before=$(docker container inspect "$api" --format '{{.Id}}')
redis_id_before=$(docker container inspect "$redis" --format '{{.Id}}')
volume_before=$(volume_identity "$volume")

terraform plan "${dev_changed[@]}" -replace=docker_container.api -out="$plans/dev-replace.tfplan"
terraform show -no-color "$plans/dev-replace.tfplan"
verify 'forced replacement affects only the API' plan_actions "$plans/dev-replace.tfplan" "$api_replacement"
```

**Apply the forced API replacement.** HTTP service is interrupted briefly while Redis keeps running.

```bash
terraform apply "$plans/dev-replace.tfplan"
```

```bash
after=$(api_get)
printf '%s\n%s\n' "$before" "$after"
printf '%s\n%s\n' "$before" "$after" | verify 'local count resets and Redis count advances' jq -e -s '
  length == 2 and
  all(.[]; .redisError == null and (.redisCount | type) == "number") and
  .[1].localCount == 1 and .[1].redisCount == .[0].redisCount + 1
'
api_id=$(docker container inspect "$api" --format '{{.Id}}')
redis_id=$(docker container inspect "$redis" --format '{{.Id}}')
volume_after=$(volume_identity "$volume")
verify 'API container ID changed' test "$api_id" != "$api_id_before"
verify 'Redis container ID stayed the same' test "$redis_id" = "$redis_id_before"
verify 'Redis volume stayed the same' test "$volume_after" = "$volume_before"
```

### Terraform state and container lifecycle

The `.tf` files and selected inputs define the desired infrastructure. Terraform state maps resource addresses to Docker object IDs and stores attributes observed by the provider. The dev or test state lists the Docker bridge, the API container, and the Redis module's image, container, and named volume as five managed resources. The externally built API image is a prerequisite.

A normal plan reads the current objects from Docker and compares their attributes with the configuration. Changing the API restart policy outside Terraform creates drift. The provider can restore that policy in place on apply. Changing the published port replaces the API because Docker sets port bindings when it creates a container.

An API replacement clears the API's in-process counter. The Redis counter continues because the Redis container stays up and keeps its volume. Redis-container replacement exercises disk recovery separately by starting a new Redis process with the existing volume and checking that it reads a previously persisted value. A full destroy removes the two containers, bridge, and named volume, including Redis data. Both Docker images remain available locally. Verify cleanup with the workspace's state list and Docker inspection.

### Optional Redis disk-durability experiment

Run this separately after the required API replacement test while dev is still deployed. Keep HTTP requests paused. Redis 7.2 and later supports `WAITAOF`. Sending it on the same connection as `SET` confirms the local append-only file was synchronized through that write. The expected replies are `OK`, one local AOF synchronization, and zero replica synchronizations. Skip the optional experiment if the Redis image lacks the command. Redis is configured to synchronize the AOF about once per second. An abrupt failure before synchronization can lose recent writes. This exercise demonstrates recovery of confirmed data after a Terraform-managed Redis replacement.

```bash
redis_durability_plan=
waitaof_info=$(docker exec "$redis" redis-cli --raw COMMAND INFO WAITAOF)
if [[ ${waitaof_info%%$'\n'*} == waitaof ]]; then
  sentinel="project3-$(date +%s)-$$"
  sentinel_key="project3:durability:$sentinel"
  requests_before=$(docker exec "$redis" redis-cli --raw GET requests)
  redis_id_disk_before=$(docker container inspect "$redis" --format '{{.Id}}')
  volume_disk_before=$(volume_identity "$volume")
  aof_result=$(printf 'SET %s %s\nWAITAOF 1 0 5000\n' "$sentinel_key" "$sentinel" |
    docker exec -i "$redis" redis-cli --raw)
  printf '%s\n' "$aof_result"
  verify 'Redis acknowledged the sentinel and synchronized the local AOF' test "$aof_result" = $'OK\n1\n0'

  redis_replacement='[["module.redis.docker_container.redis", ["delete", "create"]]]'
  redis_durability_plan="$plans/dev-redis-replace.tfplan"
  terraform plan "${dev_changed[@]}" -replace=module.redis.docker_container.redis -out="$redis_durability_plan"
  terraform show -no-color "$redis_durability_plan"
  verify 'only the Redis container is marked for replacement' plan_actions "$redis_durability_plan" "$redis_replacement"
else
  printf 'SKIP: this Redis image does not support WAITAOF\n'
fi
```

**Apply the optional Redis replacement.** This deletes and recreates the Redis container, briefly interrupting Redis service. Review the plan before running this block.

```bash
if [[ -n ${redis_durability_plan:-} ]]; then
  terraform apply "$redis_durability_plan"
fi
```

```bash
if [[ -n ${redis_durability_plan:-} ]]; then
  redis_id_disk_after=$(docker container inspect "$redis" --format '{{.Id}}')
  volume_disk_after=$(volume_identity "$volume")
  recovered_sentinel=$(docker exec "$redis" redis-cli --raw GET "$sentinel_key")
  requests_after=$(docker exec "$redis" redis-cli --raw GET requests)
  verify 'Redis container ID changed' test "$redis_id_disk_after" != "$redis_id_disk_before"
  verify 'Redis volume identity stayed the same' test "$volume_disk_after" = "$volume_disk_before"
  verify 'replacement Redis mounts that volume at /data' has_redis_data_mount "$redis" "$volume"
  verify 'replacement Redis recovered the sentinel' test "$recovered_sentinel" = "$sentinel"
  verify 'replacement Redis recovered the request counter' test "$requests_after" = "$requests_before"
fi
```

## 4. Introduce and reconcile drift

The API declares Docker restart policy `no`. A scoped Docker update changes it to `always` while the container keeps running. Terraform should detect the difference and change the policy back in place.

```bash
verify 'dev is converged before drift' terraform plan -no-color -detailed-exitcode "${dev_changed[@]}"
id_before_drift=$(docker container inspect "$api" --format '{{.Id}}')
restart_before=$(docker container inspect "$api" --format '{{.HostConfig.RestartPolicy.Name}}')
verify 'declared restart policy is no' test "$restart_before" = no

docker update --restart=always "$api"
restart_drifted=$(docker container inspect "$api" --format '{{.HostConfig.RestartPolicy.Name}}')
verify 'Docker now reports restart-policy drift to always' test "$restart_drifted" = always
terraform plan "${dev_changed[@]}" -out="$plans/dev-drift.tfplan"
terraform show -no-color "$plans/dev-drift.tfplan"
verify 'Terraform plans only an in-place API update' plan_actions "$plans/dev-drift.tfplan" '[["docker_container.api", ["update"]]]'
```

Review and apply the update.

```bash
terraform apply "$plans/dev-drift.tfplan"
restart_after=$(docker container inspect "$api" --format '{{.HostConfig.RestartPolicy.Name}}')
id_after_drift=$(docker container inspect "$api" --format '{{.Id}}')
verify 'Terraform restored restart policy no' test "$restart_after" = no
verify 'API kept its original container ID' test "$id_after_drift" = "$id_before_drift"
api_get | verify 'API still reaches Redis after reconciliation' jq -e '.redisError == null and (.redisCount | type) == "number"'
verify 'follow-up plan is empty' terraform plan -no-color -detailed-exitcode "${dev_changed[@]}"
```

If interrupted before applying the recovery plan, restore the policy with `docker update --restart=no "$api"` and run a normal plan to verify convergence. The run observed one in-place API update from `always` to `no`. Docker reported the same API container ID before and after reconciliation, the endpoint still reached Redis, and the follow-up plan was empty. [Sanitized drift transcript](evidence/04-drift.txt)

## 5. Destroy dev and run test separately

The local API image and cached Redis image remain available for reuse. Check Terraform state and Docker after each teardown before moving to the next workspace.

**Destroy dev.** Review the destroy plan and enter `yes` at its confirmation prompt. This deletes the API and Redis containers, the bridge, and the volume that holds dev Redis data.

```bash
terraform destroy "${dev_changed[@]}"
```

```bash
verify_cleanup() {
  local state containers networks volumes
  state=$(terraform state list)
  containers=$(docker container ls -a --format '{{.Names}}')
  networks=$(docker network ls --format '{{.Name}}')
  volumes=$(docker volume ls --format '{{.Name}}')
  verify 'workspace state is empty' test -z "$state"
  verify 'API container is absent' name_absent "$api" "$containers"
  verify 'Redis container is absent' name_absent "$redis" "$containers"
  verify 'Docker bridge is absent' name_absent "$network" "$networks"
  verify 'Redis data volume is absent' name_absent "$volume" "$volumes"
  verify 'former API port refuses connections' refuses_connection "$1"
}

name_absent() {
  [[ $'\n'"$2"$'\n' != *$'\n'"$1"$'\n'* ]]
}

verify_cleanup 'http://127.0.0.1:18081'

terraform workspace select -or-create test
test_config=(-var-file=environments/test.tfvars.example)
terraform plan "${test_config[@]}" -out="$plans/test-initial.tfplan"
verify 'test plan creates exactly five stack resources' plan_actions "$plans/test-initial.tfplan" "$create_stack"
terraform apply "$plans/test-initial.tfplan"
terraform output
terraform state list
api_url=$(terraform output -raw api_url)
verify 'test deploy uses port 18082' test "$api_url" = 'http://127.0.0.1:18082'
api_get | verify 'test API resolves its own Redis and increments the counter' jq -e '
  .service == "cs554-p3-test-api" and .redisHost == "cs554-p3-test-redis" and
  .redisError == null and (.redisCount | type) == "number"
'

api=$(terraform output -raw api_container_name)
redis=$(terraform output -raw redis_container_name)
network=$(terraform output -raw network_name)
volume=$(terraform output -raw redis_volume_name)
```

**Destroy test.** Review the destroy plan and enter `yes` at its confirmation prompt. This deletes the test stack and its Redis volume data.

```bash
terraform destroy "${test_config[@]}"
```

```bash
verify_cleanup 'http://127.0.0.1:18082'
terraform workspace select default
```

The default local backend stores named workspace state under `terraform.tfstate.d/<workspace>/`. Each workspace tracks its own objects. Terraform still uses the configured Docker daemon and its permissions, and separate checkouts can contend for the same Docker names or ports. Select the workspace and supply its corresponding variable file together for each plan, apply, and destroy. Use separate checkouts and Docker daemons when teammates need independent environments.

For a shared environment, designate an apply owner or use a shared, access-controlled, encrypted backend with locking, separate state per environment, and reviewed plans in a serialized pipeline. Local locks coordinate access to the same state file on a machine. They cannot prevent two independent checkouts from making conflicting changes on the same Docker daemon. Terraform's `sensitive` setting mainly redacts CLI display. State and saved plans can still contain sensitive values, and container environment variables may appear in Docker inspection. Use a secret manager and scoped runtime identities for a real team deployment. Keep state, binary plans, Terraform caches, and private variable files out of Git, and review evidence for sensitive data before committing it. This local exercise uses only nonproduction counter data and needs no remote backend.

## Docker Compose and cloud equivalents

Docker Compose defines an application stack in a single service-oriented model and can start it with `docker compose up`. It offers service DNS, named volumes, and convenient logs and rebuilds for local development. Terraform also declares a dependency graph, records provider object identities in state, and shows proposed updates, replacements, and deletions before applying. Its modules and provider model let teams use a common workflow for infrastructure spanning Docker, cloud networking, storage, and managed services.

### Local infrastructure and cloud equivalents

Infrastructure as code (IaC) is the practice of defining and managing infrastructure through versioned configuration. Here Terraform applies that configuration to a Docker daemon. Docker supplies the local container runtime and host-level networking. A cloud orchestrator manages workload placement, rolling updates, and recovery across its compute capacity. Infrastructure as a service (IaaS) provides primitives such as virtual machines and virtual networking. A team running Docker on IaaS virtual machines would operate the OS and container runtime. Fargate and Azure Container Apps manage the runtime hosts while the team owns the application and its deployment settings.

| Local component | AWS equivalent | Azure equivalent |
| --- | --- | --- |
| API and Redis containers on one Docker host | Amazon ECS services declare desired task counts and deployment settings. Fargate supplies managed compute for the tasks. | Two Azure Container Apps in a shared environment run API and Redis revisions. Container Apps manages replica placement and scaling. |
| Dedicated Docker bridge | A VPC with private subnets places task network interfaces on private addresses. Security groups can permit TCP `6379` only from the API task's security group. | A VNet-integrated Container Apps environment places the apps on private network infrastructure. Internal TCP ingress exposes Redis within the environment, and keeps the Redis endpoint private. |
| Docker name resolution on the bridge | AWS Cloud Map registers running Redis tasks and provides a private DNS name the API can use when task addresses change. | Container Apps provides environment-local service discovery. The API can use the Redis app name and its internal TCP ingress port. |
| Redis named volume mounted at `/data` | A Fargate Redis task can mount an Amazon EFS file system at `/data`. The file system has its own lifecycle and can outlive the task. | A Redis Container App can mount an Azure Files share at `/data`. The share can outlive the container replica or revision. |
| Loopback HTTP port forwarded to the API | An HTTPS Application Load Balancer can route public requests to healthy API tasks on port `3000` in private subnets. Its listener provides the external endpoint. | Managed external HTTPS ingress can route public requests to the API's container port `3000`. To keep the endpoint private, choose internal ingress. |

On Docker, the bridge limits Redis access to attached containers, and the API's loopback binding limits callers to the host. A cloud deployment controls reachability with routing, subnet placement, and ingress rules. An externally reachable API would need controls appropriate to its callers, such as TLS and authentication. Health checks and multiple API replicas can improve API availability. A single Redis process is still a dependency whose outage can interrupt requests. Persistent storage lets a replacement Redis process recover data. Give Redis one writer per data directory, including during deployments. Replication and failover require separate design. A team self-hosting Redis owns its upgrades, backups, and recovery and should verify the selected storage's persistence semantics and performance before relying on append-only files. These mappings are design examples. The project's deployment runs on local Docker.
