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

Use Bash with `curl` and `jq`, Git, Terraform `1.14.0`, and an accessible Docker daemon in Linux-container mode. The configuration declares Terraform `>= 1.9.0`. Use the pinned walkthrough version for comparable results. The first setup needs outbound connectivity to HashiCorp Releases, the Terraform provider registry, and the Docker image registry. Start at the root of a clean checkout of the revision provided for grading. Run Terraform and Docker in the same shell against the same daemon.

- **GitHub Codespaces.** On GitHub select the grading revision's branch in `remy-cs554-fall2026/p3-submission`, then use **Code → Codespaces** to create a new Codespace. In its terminal, verify the branch and revision with the preflight below. Use the Linux Terraform build for the architecture printed by `uname -m`. If the daemon check fails, use a Codespace with Docker enabled or the local Docker Engine setup.
- **Local Linux or WSL 2.** Use Bash on the system where you will run Terraform. On WSL 2, enable Docker Desktop integration for the distro, run the Linux Terraform build, and run the HTTP checks inside the distro. See the Ubuntu VMware and native Windows guidance below for those specific tests.
- **macOS.** Start Docker Desktop and select the Terraform build for your Mac's CPU. Run the Bash walkthrough in the same session used for Docker and check its endpoint below.

Confirm the checkout and tool availability before proceeding. The Git commands print the current branch if attached, then the commit and tree, then no status entries on a clean checkout. The daemon check must return a server version with `linux`. The context inspection prints the active CLI context's Docker endpoint for comparison with any existing overrides.

```bash
git branch --show-current
git rev-parse HEAD 'HEAD^{tree}'
git status --short
command -v bash curl jq unzip
docker info --format 'Docker Engine {{.ServerVersion}} ({{.OSType}})'
docker context inspect "$(docker context show)" --format '{{.Endpoints.docker.Host}}'
```

With an empty provider configuration, Docker provider `4.6.0` honors `DOCKER_CONTEXT` when set, then `DOCKER_HOST`, then the OS default endpoint. If neither override is set and the CLI's selected context uses a different endpoint, give the provider that endpoint explicitly in the same Bash session. Use this after confirming the selected daemon is the project daemon. Recheck `docker info` and expect the same Linux daemon.

```bash
export DOCKER_HOST="$(docker context inspect "$(docker context show)" --format '{{.Endpoints.docker.Host}}')"
docker info --format 'Docker Engine {{.ServerVersion}} ({{.OSType}})'
```

On Linux or macOS, install Terraform in the current terminal session if `terraform version` does not already report `1.14.0`. This needs `unzip`, `curl`, `awk`, and `sha256sum` on Linux or `shasum` on macOS. The checksum command must print `OK` for the selected archive before extraction, and the last command prints the installed Terraform version and platform.

```bash
tf_install=$(mktemp -d)
case "$(uname -s)" in
  Linux) tf_os=linux ;;
  Darwin) tf_os=darwin ;;
  *) printf 'Use the native Windows setup on Windows\n' >&2; exit 1 ;;
esac
case "$(uname -m)" in
  x86_64) tf_arch=amd64 ;;
  aarch64|arm64) tf_arch=arm64 ;;
  *) printf 'Unsupported Terraform architecture\n' >&2; exit 1 ;;
esac
(
  set -e
  cd "$tf_install"
  tf_url=https://releases.hashicorp.com/terraform/1.14.0
  tf_zip="terraform_1.14.0_${tf_os}_${tf_arch}.zip"
  curl -fsSLO "$tf_url/$tf_zip"
  curl -fsSLO "$tf_url/terraform_1.14.0_SHA256SUMS"
  awk -v archive="$tf_zip" '$2 == archive' terraform_1.14.0_SHA256SUMS > "$tf_zip.sha256"
  if [[ $tf_os == linux ]]; then
    sha256sum --check "$tf_zip.sha256"
  else
    shasum -a 256 --check "$tf_zip.sha256"
  fi
  unzip -q "$tf_zip"
) && export PATH="$tf_install:$PATH" && terraform version
```

The committed lockfile pins Docker provider `4.6.0` and includes authenticated package checksums for Linux amd64 and arm64, macOS amd64 and arm64, and Windows amd64. The student used adapted commands at `7729c5c5` in a fresh Linux amd64 GitHub Codespace and recovered from curl exit `52` on the first test request. Codex ran the applicable Bash blocks verbatim at `c025487e` and `78ef0d99` in separate Linux amd64 Codex Cloud runners. The retry correction has focused Bash tests. The student executed this corrected walkthrough at `877a00f0` in a fresh Linux amd64 GitHub Codespace on November 28, 2026: all 61 assertions passed (52 required and nine optional), with no recorded curl errors. [Current student acceptance](evidence/13-student-rc2-codespaces-acceptance.md). [Platform matrix](../TEST_RESULTS.md) · [Student Codespaces evidence](evidence/09-fresh-codespaces-acceptance.md) · [Prior verbatim runs](evidence/10-codex-cloud-t03.md#exact-commands-and-expected-results) · [Focused retry tests](evidence/12-codex-http-retry.md)

### T05. Native Windows amd64 with Docker Desktop

Student-operated platform test, **NOT RUN**. Start Docker Desktop and switch it to Linux containers if needed. Use Docker Desktop on the Windows host and a Bash environment such as Git Bash with `curl`, `jq`, and `unzip`. Use native `terraform.exe` for this test. Keep a WSL 2 run under its Linux-userland platform identity.

For a fresh native install, run this in Windows PowerShell with outbound HTTPS access. The checksum check must succeed before extraction. The final command prints `Terraform v1.14.0` and `on windows_amd64`.

```powershell
$zip = 'terraform_1.14.0_windows_amd64.zip'
$base = 'https://releases.hashicorp.com/terraform/1.14.0'
$install = Join-Path $env:LOCALAPPDATA 'cs554-terraform-1.14.0'
New-Item -ItemType Directory -Force -Path $install | Out-Null
$archive = Join-Path $install $zip
$manifest = Join-Path $install 'terraform_1.14.0_SHA256SUMS'
Invoke-WebRequest -UseBasicParsing "$base/$zip" -OutFile $archive
Invoke-WebRequest -UseBasicParsing "$base/terraform_1.14.0_SHA256SUMS" -OutFile $manifest
$entry = Select-String -Path $manifest -Pattern ('^([0-9a-fA-F]{64})\s+\*?' + [regex]::Escape($zip) + '$')
if (@($entry).Count -ne 1 -or (Get-FileHash -Path $archive -Algorithm SHA256).Hash -ne $entry.Matches[0].Groups[1].Value) {
    throw 'Terraform archive SHA-256 check failed'
}
Expand-Archive -Path $archive -DestinationPath $install -Force
& (Join-Path $install 'terraform.exe') version
```

In Git Bash, add that installation directory to this session and confirm the native version. If the executable is already on your Git Bash `PATH`, run `terraform.exe version` directly. `docker version` must show a reachable server, and the server OS in `docker info` must be `linux`.

```bash
export PATH="$(cygpath -u "$LOCALAPPDATA")/cs554-terraform-1.14.0:$PATH"
terraform.exe version
docker version
docker info --format 'Docker Engine {{.ServerVersion}} ({{.OSType}})'
```

Use the Git Bash `curl` in the walkthrough. For a manual PowerShell HTTP check, call `curl.exe` explicitly. If Docker works in Git Bash but Terraform reports a named-pipe connection error, inspect the Docker context endpoint as shown above. The provider's Windows default is `npipe:////./pipe/docker_engine`. If the Linux Desktop context uses a different pipe, set `DOCKER_HOST` to its inspected endpoint in Git Bash after clearing any stale override from that session. If a saved-plan command reports that it cannot find the plan and Bash and `terraform.exe` disagree on the temporary path, record the deviation and convert the plan directory with `plans=$(cygpath -am "$plans")` before retrying. Use a clean Git checkout with LF line endings if `terraform fmt -check` reports checkout-induced CRLF changes.

### T06. Ubuntu guest in VMware Workstation with Docker Engine

Student-operated platform test, **NOT RUN**. Install Docker Engine and `curl`, `jq`, and `unzip` inside Ubuntu, and use the verified Linux Terraform installation above. Run Bash, Terraform, Docker, and every loopback HTTP check inside the guest. VMware NAT with outbound registry access is sufficient. The API binds to the guest's `127.0.0.1`.

From the guest, use the following checks before running the walkthrough. For a system-managed Docker Engine, expect `active`. For rootless Docker, check the user service with `systemctl --user is-active docker` and use the context endpoint procedure above if the socket differs from the default. Expect a reachable Linux Docker server and no rows from `ss` when the required ports are free.

```bash
uname -m
systemctl is-active docker
docker version
ss -H -ltn '( sport = :18080 or sport = :18081 or sport = :18082 )'
```

If Docker reports a permission error, use the lab account's authorized Docker access and open a new login session after any account group change. If `ss` lists a listener, identify it before starting and use a disposable guest where the required ports are free. Record the Ubuntu release, VMware guest architecture, Docker client and server versions, and selected Terraform version in the test evidence. [Docker Engine on Ubuntu](https://docs.docker.com/engine/install/ubuntu/) · [Test record requirements](../TEST_RESULTS.md)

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

Start from the repository root with empty dev and test workspaces and free loopback ports 18080, 18081, and 18082. Use a dedicated Bash session. Copy the commands inside the Bash blocks in steps 1–5 in order, omitting the Markdown fences. Skip the optional Redis disk experiment unless you are testing it. Keep the session open so the functions, input arrays, and temporary plan directory remain available. The two `terraform destroy` commands prompt for `yes` after you review the plan. An unhandled error exits the dedicated Bash session and leaves any deployed stack in place. The dev setup should show five resources to create and five managed addresses after apply. Keep the temporary plans private. [Recovery and teardown after an interruption](#recover-from-an-interrupted-walkthrough)

```bash
set -e -o pipefail

verify() {
  local label=$1 status
  shift
  if "$@"; then
    printf 'PASS: %s\n' "$label"
  else
    status=$?
    printf 'FAIL: %s (exit %s)\n' "$label" "$status" >&2
    return "$status"
  fi
}

plan_actions() {
  terraform show -json "$1" | jq -e --argjson expected "$2" '
    [.resource_changes[]? | select(.change.actions != ["no-op"]) |
      [.address, .change.actions]] | sort == ($expected | sort)
  ' >/dev/null
}

api_get() {
  local url attempt body status
  url=$(terraform output -raw api_url) || return
  for attempt in 1 2 3 4 5 6; do
    if body=$(curl --noproxy 127.0.0.1 --fail --silent --show-error --max-time 5 "$url"); then
      printf '%s\n' "$body"
      return 0
    else
      status=$?
    fi
    case $status in
      7|52|56) if [[ $attempt -lt 6 ]]; then sleep 1; fi ;;
      *) return "$status" ;;
    esac
  done
  return "$status"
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
for port in 18080 18081 18082; do
  verify "loopback port $port has no listener" refuses_connection "http://127.0.0.1:$port"
done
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

Pause other requests during the counter assertions. `api_get` allows six total attempts for curl exits `7` (connection failure), `52` (empty reply), and `56` (receive failure). Each attempt has a five-second time limit, with a one-second pause before a retry. Curl diagnostics stay on stderr, and stdout contains only the successful response. The helper returns any other error immediately or the last curl status when all six attempts fail. A failed response can follow a request that already incremented a counter. The checks therefore look for an advancing Redis count. Record any curl errors in the walkthrough evidence. [Focused retry tests](evidence/12-codex-http-retry.md) · [Recovery and teardown](#recover-from-an-interrupted-walkthrough)

The five managed addresses in state are the bridge, API container, Redis container, Redis volume, and Redis image. The API image is a local build that the API container references. The checks below verify its HTTP and Redis connections, network membership, the named volume mount, and the API-only loopback binding.

```bash
first=$(api_get)
second=$(api_get)
printf '%s\n%s\n' "$first" "$second"
printf '%s\n%s\n' "$first" "$second" | verify 'HTTP calls increment the same Redis key' jq -e -s '
  length == 2 and
  all(.[]; .redisError == null and (.redisCount | type) == "number") and
  .[1].redisCount > .[0].redisCount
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

Capture the API and Redis IDs, volume identity, and latest counters before forcing a replacement of `docker_container.api`. Pause other requests during this test. The first request handled by the new API has `localCount` of 1. If a retry follows a lost response, the first readable response can show a higher value. Subtract the new API's local count from the reported Redis count. The remainder must cover at least the Redis count read before replacement. The Docker identity checks confirm which container was replaced and that the Redis volume stayed in place.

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
printf '%s\n%s\n' "$before" "$after" | verify 'new API reports its local count and advances the existing Redis count' jq -e -s '
  length == 2 and
  all(.[]; .redisError == null and (.redisCount | type) == "number") and
  (.[1].localCount | type) == "number" and .[1].localCount >= 1 and
  (.[1].redisCount - .[1].localCount) >= .[0].redisCount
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

Run this optional test after the required API replacement while dev is still deployed with its changed port. Keep other HTTP requests paused. Redis 7.2 and later supports `WAITAOF`. Sending it on the same connection as `SET` confirms the local append-only file was synchronized through that write. The expected replies are `OK`, one local AOF synchronization, and zero replica synchronizations. Skip the experiment if the Redis image lacks the command. Redis is configured to synchronize the AOF about once per second. An abrupt failure before synchronization can lose recent writes. The test checks recovery of the synchronized data after Terraform replaces Redis. The final successful HTTP request confirms the same API can use the recovered count.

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
  verify 'the API container kept its ID' test "$(docker container inspect "$api" --format '{{.Id}}')" = "$api_id"
  api_get | verify 'the API reaches the replacement Redis and advances the recovered count' \
    jq -e --arg redis "$redis" --arg before "$requests_before" '
      .redisHost == $redis and .redisError == null and
      (.redisCount | type) == "number" and .redisCount > ($before | tonumber)
    '
fi
```

[RC2 Redis disk-durability verification](evidence/11-codex-cloud-t04.md)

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

If interrupted before applying the recovery plan, restore the policy with `docker update --restart=no "$api"` and run a normal plan to verify convergence. The historical Codex drift run and the corrected student Codespaces run both observed one in-place API update from `always` to `no`. Docker reported the same API container ID before and after reconciliation, the endpoint still reached Redis, and the follow-up plan was empty. [Historical sanitized drift transcript](evidence/04-drift.txt) · [Student drift results](evidence/13-student-rc2-codespaces-acceptance.md#drift-detection-and-reconciliation-88)

## 5. Destroy dev and run test separately

Use the changed port override for dev destroy and the test variable file for test destroy. Each destroy removes five managed resources. Check Terraform state and Docker after each teardown before moving to the next workspace. Expect no stack containers, bridge, or named volume, and a connection refusal from the former HTTP port. The local API and cached Redis images remain available for reuse.

In the student’s adapted fresh Codespaces run at `7729c5c5`, the first test request returned curl exit `52`. Later requests to the same container succeeded. The cause remains undetermined. If the current HTTP check exhausts its retry budget, use the teardown procedure before restarting. [Student run, test result](evidence/09-fresh-codespaces-acceptance.md?plain=1#L17) · [Recovery and teardown](#recover-from-an-interrupted-walkthrough)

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
test_first=$(api_get)
test_second=$(api_get)
printf '%s\n%s\n' "$test_first" "$test_second"
printf '%s\n%s\n' "$test_first" "$test_second" |
  verify 'test API resolves its own Redis and increments the counter' jq -e -s '
    length == 2 and
    all(.[]; .service == "cs554-p3-test-api" and .redisHost == "cs554-p3-test-redis" and
      .redisError == null and (.redisCount | type) == "number") and
    .[1].redisCount > .[0].redisCount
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
terraform workspace select dev
dev_state=$(terraform state list)
verify 'dev workspace is still empty' test -z "$dev_state"
terraform workspace select default
verify 'local API image remains cached' docker image inspect cs454-project3-api:1.0 --format '{{.Id}}'
verify 'Redis image remains cached' docker image inspect redis:7-alpine --format '{{.Id}}'
rm -f -- "${plans:?}"/*.tfplan "$plans"/dev-before-port.txt "$plans"/dev-after-port.txt
rmdir -- "$plans"
git status --short
```

The cache checks print both image IDs. The last commands remove the private plans and plan summaries written to the temporary directory during the walkthrough and print no Git status entries in a clean checkout.

### State isolation, secrets, and collaboration

The default local backend stores named workspace state under `terraform.tfstate.d/<workspace>/`. Each workspace tracks its own objects. Terraform still uses the configured Docker daemon and its permissions, and separate checkouts can contend for the same Docker names or ports. Select the workspace and supply its corresponding variable file together for each plan, apply, and destroy. Use separate checkouts and Docker daemons when teammates need independent environments.

For a shared environment, designate an apply owner or use a shared, access-controlled, encrypted backend with locking, separate state per environment, and reviewed plans in a serialized pipeline. Local locks coordinate access to the same state file on a machine. They cannot prevent two independent checkouts from making conflicting changes on the same Docker daemon. Terraform's `sensitive` setting mainly redacts CLI display. State and saved plans can still contain sensitive values, and container environment variables may appear in Docker inspection. Use a secret manager and scoped runtime identities for a real team deployment. Keep state, binary plans, Terraform caches, and private variable files out of Git, and review evidence for sensitive data before committing it. This local exercise uses only nonproduction counter data and needs no remote backend.

## Recover from an interrupted walkthrough

Use this procedure only after an interruption. The shell variables, functions, and temporary plan path may be gone. Clean up the existing stack before starting step 1 again.

1. Open a new Bash terminal at the root of the same checkout. Use the prerequisites to restore Terraform `1.14.0` on `PATH` and select the same Docker daemon, including any `DOCKER_HOST` or `DOCKER_CONTEXT` used for the interrupted run. Enter `cd project-3-terraform` and run `terraform workspace list`.
2. Select the existing workspace that owns the interrupted stack using the command below. Confirm `terraform workspace show` prints that workspace, then run `terraform state list` to see the managed addresses. When available, `terraform output -raw api_url` shows the recorded endpoint, and `docker port cs554-p3-dev-api 3000/tcp` or `docker port cs554-p3-test-api 3000/tcp` shows the live binding. For HTTP diagnostics, inspect that workspace’s API with `docker container inspect` and `docker logs --tail 30` using the same container name.

   | Last apply attempted | Workspace selection | Destroy using the same inputs |
   | --- | --- | --- |
   | Initial dev apply, port `18080` | `terraform workspace select dev` | `terraform destroy -var-file=environments/dev.tfvars.example` |
   | Dev port change or a later dev apply, port `18081` | `terraform workspace select dev` | `terraform destroy -var-file=environments/dev.tfvars.example -var=host_port=18081` |
   | Test apply, port `18082` | `terraform workspace select test` | `terraform destroy -var-file=environments/test.tfvars.example` |

3. If state lists project resources, run only the destroy command for that workspace and the inputs used for the last attempted apply. Review the plan for that stack’s resources before entering `yes`. Destroy also removes the workspace’s Redis volume and data. If the workspace is absent or its state is already empty, continue with the Docker checks.
4. Confirm `terraform state list` is empty in the selected workspace, if it exists. Check `docker container ls -a`, `docker network ls`, and `docker volume ls` for leftover resources with the corresponding `cs554-p3-dev-` or `cs554-p3-test-` prefix. If Docker still shows resources after Terraform state is empty, stop and record the resource names and state-list result before proceeding. Restart at step 1 once the walkthrough workspaces are empty and the three loopback ports are free. Remove any earlier temporary plans only from the directory you created for that run.

## Docker Compose and cloud equivalents

Docker Compose defines an application stack in a single service-oriented model and can start it with `docker compose up`. It offers service DNS, named volumes, and convenient logs and rebuilds for local development. Terraform also declares a dependency graph, records provider object identities in state, and shows proposed updates, replacements, and deletions before applying. Its modules and provider model let teams use a common workflow for infrastructure spanning Docker, cloud networking, storage, and managed services.

### Local infrastructure and cloud equivalents

Infrastructure as code (IaC) is the practice of defining and managing infrastructure through versioned configuration. Here Terraform applies that configuration to a Docker daemon. Docker supplies the local container runtime and host-level networking. A cloud orchestrator manages workload placement, rolling updates, and recovery across its compute capacity. Infrastructure as a service (IaaS) provides primitives such as virtual machines and virtual networking. A team running Docker on IaaS virtual machines would operate the OS and container runtime. Fargate and Azure Container Apps manage the runtime hosts while the team owns the application and its deployment settings.

| Required cloud concept | Local implementation | AWS mapping | Azure mapping |
| --- | --- | --- | --- |
| Container workload | Docker runs the API and Redis containers on one host. | Amazon ECS services define task counts and deployment settings. Fargate supplies managed compute for the tasks. | Two Azure Container Apps in a shared environment run the API and Redis. Container Apps manages replica placement and scaling. |
| Network/subnet isolation | Both containers join a dedicated bridge. Docker DNS resolves the Redis container name, and Redis has no published host port. | A VPC with private subnets places the ECS task interfaces on private addresses. Security groups can allow TCP `6379` only from the API tasks. AWS Cloud Map can provide private DNS for Redis. | A VNet-integrated Container Apps environment places the apps on private network infrastructure. Container Apps provides environment-local discovery of Redis through the app name and internal TCP ingress. |
| Persistent storage | Redis appends changes to the named volume mounted at `/data`. That volume can outlive the Redis container. | A Fargate Redis task can mount an Amazon EFS file system at `/data`. The file system has its own lifecycle. | A Redis Container App can mount an Azure Files share at `/data`. The share can outlive a container replica or revision. |
| External endpoint | Docker publishes the API container port `3000` on a configurable host loopback port. | An HTTPS Application Load Balancer exposes a listener and routes requests to healthy API tasks on port `3000` in private subnets. | Managed external HTTPS ingress routes requests to the API's container port `3000`. Internal ingress is available for a private endpoint. |

On Docker, the bridge limits Redis access to attached containers, and the API's loopback binding limits callers to the host. A cloud deployment controls reachability with routing, subnet placement, and ingress rules. An externally reachable API would need controls appropriate to its callers, such as TLS and authentication. Health checks and multiple API replicas can improve API availability. A single Redis process is still a dependency whose outage can interrupt requests. Persistent storage lets a replacement Redis process recover data. Give Redis one writer per data directory, including during deployments. Replication and failover require separate design. A team self-hosting Redis owns its upgrades, backups, and recovery and should verify the selected storage's persistence semantics and performance before relying on append-only files. These mappings are design examples. The project's deployment runs on local Docker.
