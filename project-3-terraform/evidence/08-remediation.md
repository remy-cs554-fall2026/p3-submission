# Remediation verification

Sanitized copy of the original remediation verification record. See the [evidence index](README.md) for provenance and alias conventions.

Executed on November 27, 2026 in p3-workbench Codex Cloud on Linux amd64 with Terraform 1.14.0, Docker Engine 29.9.2, and Docker provider 4.6.0. The reviewed implementation was `dd3026c6128850d8844779254bea5c7274a720cc`. The run used a scratch copy and an execution harness. It initialized the updated lockfile, created dev state using the reviewed resource configuration, then loaded the remediated validation without changing that state. The API and Redis images were already cached.

## Provider and configuration

Terraform retrieved the official 4.6.0 packages for all five platforms below. It authenticated each with publisher key `0DCE698927DAF8EC`.

```bash
terraform providers lock \
  -platform=linux_amd64 -platform=linux_arm64 \
  -platform=darwin_amd64 -platform=darwin_arm64 -platform=windows_amd64
terraform fmt -check -recursive
terraform init -lockfile=readonly -input=false -no-color
terraform validate -no-color
```

All four commands exited 0. Initialization installed the signed provider in an empty Terraform data directory on Linux amd64. The other four targets have authenticated package checksums. Native initialization on those four targets remains untested. The Codespaces bootstrap snippet downloaded, checksum-verified, and ran Terraform 1.14.0 on Linux amd64. Fresh Codespaces startup remains untested.

## Workspace validation

The matrix uses the repository's example variable files. The first plan for `dev/dev` after enabling validation exited 0 with no changes to the preexisting stack. The `test/test` plan created five resources, the saved plan applied successfully, and a follow-up plan exited 0 with no changes. Matching-input dev plans and applies also passed during the lifecycle checks below.

```bash
dev=(-var-file=environments/dev.tfvars.example)
test_cfg=(-var-file=environments/test.tfvars.example)
```

| Workspace and inputs | Commands executed | Observed result |
| --- | --- | --- |
| `dev` with test inputs | `terraform plan -input=false -no-color -detailed-exitcode "${test_cfg[@]}" -out=../mismatch-dev.tfplan` | Exit 1. JSON for the saved artifact reported `errored: true` and `applyable: false`. |
| `dev` with test inputs, saved plan | `terraform apply -input=false -no-color ../mismatch-dev.tfplan` | Exit 1, `Cannot apply incomplete plan`. |
| `dev` with test inputs | `terraform plan -destroy -input=false -no-color -detailed-exitcode "${test_cfg[@]}"`, `terraform apply -input=false -no-color "${test_cfg[@]}"`, `terraform destroy -input=false -no-color "${test_cfg[@]}"` | All exited 1 with the workspace/environment validation diagnostic. |
| `test` with dev inputs | `terraform plan -input=false -no-color -detailed-exitcode "${dev[@]}"`, `terraform plan -destroy -input=false -no-color -detailed-exitcode "${dev[@]}"`, `terraform apply -input=false -no-color "${dev[@]}"`, `terraform destroy -input=false -no-color "${dev[@]}"` | All exited 1 with the workspace/environment validation diagnostic. |
| `default` with dev inputs or `default` as the explicit environment | `terraform plan -input=false -no-color -detailed-exitcode "${dev[@]}"`, `terraform plan -input=false -no-color -detailed-exitcode -var=environment=default` | Both exited 1 with the workspace/environment validation diagnostic. `terraform validate -no-color` in `default` exited 0. |

The diagnostic read “Select a named Terraform workspace that matches environment before running plan, apply, or destroy. The default workspace is reserved.”

Before and after each workspace's mismatch set, the harness compared API, Redis and bridge IDs, the volume name and creation time, the API host binding and restart policy, the Redis `requests` value, the project Docker inventory, and the SHA-256 of the persisted local state file. Both comparisons via `cmp` exited 0. The state digests were identical before and after the rejected commands.

| Workspace | Persisted state SHA-256 before and after | Redis count before and after |
| --- | --- | --- |
| dev | `dev-state-digest` | 3 |
| test | `test-state-digest` | 1 |

An isolated Terraform-only simulation using `terraform_data` also passed default-workspace validation, a valid dev apply, and rejection of a mismatched destroy plan on Terraform 1.9.0. The Docker lifecycle below ran on Terraform 1.14.0.

## Docker lifecycle

| Check | Observed result |
| --- | --- |
| Resource graph and connectivity | State had the bridge, API container, Redis container, Redis volume, and Redis image resource. Both containers shared the dedicated bridge. The API published only to loopback, Redis published no host port, and Redis mounted its named volume at `/data`. HTTP responses reported the expected Redis hostname and advancing counts. |
| Port change | `-var=host_port=18081` replaced only `docker_container.api`. Port 18080 refused the connection. Port 18081 reached Redis. The Redis, volume, and bridge identities stayed the same. |
| Required API replacement | `-replace=docker_container.api` replaced only the API. Its first response returned `localCount: 1` and advanced `redisCount` from 4 to 5. The Redis container and volume stayed the same. |
| Drift and recovery | `docker update --restart=always cs554-p3-dev-api` changed the observed value from `no` to `always`. The plan contained one in-place API update from `always` to `no`. Applying it preserved API ID `remediation-dev-api-id`. The next HTTP call reached Redis and the follow-up plan exited 0 with no changes. |
| Optional Redis disk durability | Redis 7.4.12 returned `OK`, `1`, and `0` for `SET` and `WAITAOF 1 0 5000` on one connection. `-replace=module.redis.docker_container.redis` replaced only Redis. The new instance used the same named volume at `/data` and recovered the sentinel and count. The API ID stayed the same and the next API request advanced the recovered count. |
| Sequential teardown | Valid dev destroy removed five resources before test deployed. The test endpoint on port 18082 resolved its own Redis. Valid test destroy removed its five resources. Both workspace states were empty after their respective destroys. Docker inspection confirmed both stacks' containers, bridges, and volumes were removed. |

The unchanged Mermaid block rendered locally with Mermaid 11.12.2 in Chromium 156 on Linux, with five nodes, two groups, and four edges. GitHub's rendering remains untested.
