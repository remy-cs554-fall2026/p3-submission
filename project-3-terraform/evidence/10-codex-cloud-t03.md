# T03 · Verbatim walkthrough verification

Codex operated these runs on November 27, 2026 (US Eastern). The two successful isolated execution environments were disposable Linux amd64 containers hosted in Codex Cloud. Each had a fresh rootless Docker daemon with independent storage and loopback networking. The runner's Linux userland was Alpine 3.24.4. Terraform `1.14.0` and `kreuzwerker/docker` `4.6.0` came from the documented download and read-only init. Docker client and server were `29.10.1`. The selected daemon started with no images, containers, or volumes and the three default Docker networks. Terraform, its working cache, and workspace state were absent. The three required loopback ports initially refused connections.

| Test | Commit and tree | Status and exit |
| --- | --- | --- |
| T03 Codespaces availability | Workbench repository, preflight only | **NOT RUN**. `gh codespace list --repo remy-cs554-fall2026/p3-workbench` and `gh api repos/remy-cs554-fall2026/p3-workbench/codespaces/machines` each exited `1` with `Forbidden`. |
| T03 initial isolated Docker attempt | `c025487e2e4ff44e382d4697c855a1a9689bd892` / `bef3163fea6415658c9721bab38a480d7f6ff8bb` | **FAIL**, shell exit `1` in dev apply. The Alpine amd64 container used Docker client/server `29.10.1` with `cgroupfs`. |
| T03 clean original RC2 | `c025487e2e4ff44e382d4697c855a1a9689bd892` / `bef3163fea6415658c9721bab38a480d7f6ff8bb` | **PASS**, shell exit `0` in a fresh rootless runner. The exact workbench import has the same tree. |
| T03 revised walkthrough on the managed Cloud daemon | `78ef0d9953eb5722ba6d39fdce85420f03207788` / `f879e7daae463b0d7109eee22bfd1fb18a6cddfe` | **PASS** for execution, shell exit `0`. Debian 13 Linux amd64, Docker client/server `29.9.2`, fresh checkout and Terraform setup. The managed daemon started with cached project images, so this run does not meet the clean-daemon condition. |
| T03 clean earlier revised walkthrough | `78ef0d9953eb5722ba6d39fdce85420f03207788` / `f879e7daae463b0d7109eee22bfd1fb18a6cddfe` | **PASS**, shell exit `0` in a second fresh rootless runner with independent Docker storage. The applicable Bash blocks also matched the prior PR head `6e613ed9c23bbf3252902175a4f4789373f6c788`. |

The later RC2-01 correction has focused test evidence. The student subsequently ran the corrected walkthrough end to end in a fresh Codespace with 61/61 recorded assertions passing. [Corrected student acceptance](13-student-rc2-codespaces-acceptance.md). [Historical student run with adapted commands](09-fresh-codespaces-acceptance.md) · [Focused retry tests](12-codex-http-retry.md) · [Platform matrix](../../TEST_RESULTS.md)

## Exact commands and expected results

The line ranges below specify the complete commands in `project-3-terraform/README.md` at each tested revision. The PTY driver sourced the contents of each applicable Bash fence unchanged in one Bash process and entered `yes` at each Terraform destroy prompt. Each block in the successful runs exited `0`. Optional platform-specific startup branches did not apply. All three successful runs selected the documented Linux installation and included the optional Redis disk experiment. The driver added preflight, output capture and final Docker inventory. These observations did not change the project or its state. · [Current walkthrough](../README.md)

| Block | Original lines | Revised lines | Expected and observed in the successful runs |
| --- | --- | --- | --- |
| 01–02 | 38–41, 47–62 | 37–42, 55–80 | Docker reachable, archive SHA-256 `OK`, Terraform `1.14.0` on `linux_amd64`. |
| 03–04 | 91–159, 165–194 | 158–238, 248–277 | API image built. `terraform init -lockfile=readonly`, recursive `fmt -check`, and validate passed. Dev plan and apply created five resources. State listed five addresses. HTTP Redis count went `1 → 2` with a null error. Docker reported the loopback binding, private bridge membership, no Redis host port, and the named volume mount. |
| 05–07 | 202–209, 215, 219–226 | 285–292, 298, 302–309 | Converged before change. `host_port=18081` replaced only the API. The old port's curl returned `7`, and the new port reached Redis. |
| 08–10 | 234–241, 247, 251–263 | 317–324, 330, 334–346 | Explicit API replacement changed the API ID and kept the Redis ID and volume. API local count reset `2 → 1`. Redis count advanced `4 → 5`. |
| 11–13 | 279–299, 305–307, 311–321 | 362–382, 388–390, 394–410 | Redis disk durability assertions passed. The revised block also directly verifies the API identity and restored connectivity. [T04 record](11-codex-cloud-t04.md) |
| 14–15 | 329–339, 345–351 | 420–430, 436–442 | `docker update --restart=always` produced one Terraform in-place update. Apply restored `no`, kept the API ID, and left a follow-up plan with no changes. |
| 16–17 | 363, 367–404 | 454, 458–501 | Literal `terraform destroy "${dev_changed[@]}"` removed five managed resources. Dev state and Docker cleanup passed before test created five resources at port `18082`. Test reached its own Redis. The revised walkthrough also verified successive Redis counts `1 → 2`. |
| 18–19 | 410, 414–415 | 507, 511–520 | Literal `terraform destroy "${test_config[@]}"` removed five managed resources. Test state emptied, project containers, bridge and volume were absent, and the former port refused connections. The revised blocks also verified that dev stayed empty, both image tags remained cached, and Git was clean after temporary plan cleanup. |

## Failure and runner preparation

The first isolated daemon started and accepted the build and plan, then failed during Redis container creation. Later blocks of that attempt were **NOT RUN**. Its disposable runner and storage were removed. An explicit standalone rootless startup probe then exited `1` because it lacked RootlessKit. The corrected environment used the Docker rootless runner image under RootlessKit, a compatible subordinate UID/GID range, a Unix-only Docker listener, and fresh storage for each run. The initial Alpine package fetch returned HTTP `403` (exit `5`) and curl's first HTTPS probe returned `60`. Runner preparation supplied the existing Cloud shell utilities and the Cloud CA bundle before the walkthrough. The project's Terraform archive and provider still downloaded through their documented commands with verification enabled. Neither clean walkthrough needed an out-of-band intervention. The separate managed-daemon check restored the pre-existing API image tag after verification.

```text
PASS: locked provider initialization
PASS: Terraform formatting
PASS: Terraform configuration
PASS: dev plan creates exactly five stack resources
Error: Unable to start container: Error response from daemon: failed to create task for container: failed to create shim task: OCI runtime create failed: runc create failed: unable to start container process: unable to apply cgroup configuration: mkdir /sys/fs/cgroup/docker: permission denied
RC2_EXIT block-03.bash 1
```

## Selected console output

The excerpt below comes from the clean original run. Unrelated console progress and runtime identifiers are omitted. The initial failure appears in the separate excerpt above.

```text
18080 7
18081 7
18082 7
terraform_1.14.0_linux_amd64.zip: OK
Terraform v1.14.0
on linux_amd64
- Installed kreuzwerker/docker v4.6.0 (self-signed, key ID 0DCE698927DAF8EC)
PASS: locked provider initialization
PASS: Terraform formatting
PASS: Terraform configuration
PASS: dev plan creates exactly five stack resources
Apply complete! Resources: 5 added, 0 changed, 0 destroyed.
docker_container.api
docker_network.private
module.redis.docker_container.redis
module.redis.docker_image.redis
module.redis.docker_volume.data
PASS: HTTP calls increment the same Redis key
PASS: Redis has no published host port
Apply complete! Resources: 1 added, 0 changed, 1 destroyed.
PASS: Terraform now reports port 18081
PASS: old port 18080 refuses connections
Apply complete! Resources: 1 added, 0 changed, 1 destroyed.
PASS: local count resets and Redis count advances
PASS: Redis container ID stayed the same
PASS: Redis volume stayed the same
Apply complete! Resources: 1 added, 0 changed, 1 destroyed.
PASS: Terraform plans only an in-place API update
Apply complete! Resources: 0 added, 1 changed, 0 destroyed.
PASS: Terraform restored restart policy no
PASS: follow-up plan is empty
Destroy complete! Resources: 5 destroyed.
PASS: workspace state is empty
PASS: Docker bridge is absent
PASS: Redis data volume is absent
PASS: former API port refuses connections
Apply complete! Resources: 5 added, 0 changed, 0 destroyed.
PASS: test deploy uses port 18082
PASS: test API resolves its own Redis and increments the counter
Destroy complete! Resources: 5 destroyed.
PASS: workspace state is empty
PASS: Docker bridge is absent
PASS: Redis data volume is absent
PASS: former API port refuses connections
Final Docker images:
cs454-project3-api:1.0
redis:7-alpine
Final Docker containers:
Final Docker volumes:
Final Docker networks:
bridge
host
none

RC2_EXIT postflight 0
```

The revised clean run added these assertions.

```text
PASS: the API reaches the replacement Redis and advances the recovered count
PASS: test API resolves its own Redis and increments the counter
PASS: dev workspace is still empty
PASS: local API image remains cached
PASS: Redis image remains cached
RC2_EXIT postflight 0
```
