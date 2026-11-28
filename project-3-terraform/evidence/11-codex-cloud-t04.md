# T04 · Redis disk durability

Codex operated these runs on November 27, 2026 (US Eastern), following the applicable Bash blocks verbatim at the revisions below. The successful runs used Terraform `1.14.0`, `kreuzwerker/docker` `4.6.0`, Redis `7.4.12` from `redis:7-alpine`, and Linux amd64 on Codex Cloud. [Walkthrough run record](10-codex-cloud-t03.md)

| Test | Commit and tree | Platform and result |
| --- | --- | --- |
| T04 initial isolated attempt | `c025487e2e4ff44e382d4697c855a1a9689bd892` / `bef3163fea6415658c9721bab38a480d7f6ff8bb` | **NOT RUN**. Alpine 3.24.4, Docker `29.10.1`. The preceding dev apply exited `1` on a cgroup error. [T03 failure](10-codex-cloud-t03.md#failure-and-runner-preparation) |
| T04 clean original RC2 | Same original commit and tree | **PASS**. Disposable rootless Docker `29.10.1` on Alpine 3.24.4. Optional blocks `11`–`13` exited `0`. The following documented HTTP check verified restored API connectivity. |
| T04 revised walkthrough on managed daemon | `78ef0d9953eb5722ba6d39fdce85420f03207788` / `f879e7daae463b0d7109eee22bfd1fb18a6cddfe` | **PASS**. Debian 13, managed Docker `29.9.2`. Optional blocks `11`–`13` exited `0`, including the direct API restoration and counter-advance assertion. |
| T04 clean revised walkthrough | `78ef0d9953eb5722ba6d39fdce85420f03207788` / `f879e7daae463b0d7109eee22bfd1fb18a6cddfe` | **PASS**. A separate fresh rootless Docker `29.10.1` runner on Alpine 3.24.4. Blocks `11`–`13` exited `0`, including the direct API checks. |

## Commands and observations

The original optional blocks are lines 279–299, 305–307, and 311–321. The revised blocks are lines 362–382, 388–390, and 394–410. The original post-reconciliation `api_get` is in lines 345–351. The runner sourced these sections in the documented dev session, with no additional HTTP requests during the write and recovery checks.

| Command or assertion | Expected result | Actual result |
| --- | --- | --- |
| `docker exec "$redis" redis-cli --raw COMMAND INFO WAITAOF` | Redis supports `WAITAOF`. | Supported. Block entered the optional branch. |
| `printf 'SET %s %s\nWAITAOF 1 0 5000\n' "$sentinel_key" "$sentinel" \| docker exec -i "$redis" redis-cli --raw` | One connection acknowledges the sentinel and waits for one local AOF synchronization. Zero replicas are required. | `OK`, `1`, `0`. The exact-match assertion exited `0`. |
| `terraform plan "${dev_changed[@]}" -replace=module.redis.docker_container.redis -out="$redis_durability_plan"` and `terraform apply "$redis_durability_plan"` | Delete and create only `module.redis.docker_container.redis`. | Plan assertion and apply exited `0`. Exactly one resource added and one destroyed. |
| Before/after `docker container inspect`, `volume_identity`, and `has_redis_data_mount` | Redis ID changes. The named volume and its creation timestamp match. The new container mounts it at `/data`. | All identity and mount assertions exited `0`. |
| `docker exec "$redis" redis-cli --raw GET "$sentinel_key"` and `docker exec "$redis" redis-cli --raw GET requests` | Sentinel matches exactly. Request counter is unchanged before another HTTP call. | Exact sentinel assertion exited `0`. Counter was `5` before and `5` recovered. |
| Revised `api_get` and `docker container inspect "$api" --format '{{.Id}}'` | The API retains its ID, has no Redis error, and advances beyond the recovered count. | Both assertions exited `0`. The original run's next documented HTTP check also reached Redis. |

## Selected console output

This excerpt is from the clean revised walkthrough. The original clean run also returned `OK`, `1`, `0` and recovered the same count. Runtime identifiers and nonessential progress are omitted.

```text
OK
1
0
PASS: Redis acknowledged the sentinel and synchronized the local AOF
Plan: 1 to add, 0 to change, 1 to destroy.
Plan: 1 to add, 0 to change, 1 to destroy.
PASS: only the Redis container is marked for replacement
RC2_BLOCK_EXIT block-11.bash 0
Apply complete! Resources: 1 added, 0 changed, 1 destroyed.
RC2_BLOCK_EXIT block-12.bash 0
PASS: Redis container ID changed
PASS: Redis volume identity stayed the same
PASS: replacement Redis mounts that volume at /data
PASS: replacement Redis recovered the sentinel
PASS: replacement Redis recovered the request counter
PASS: the API container kept its ID
PASS: the API reaches the replacement Redis and advances the recovered count
RC2_BLOCK_EXIT block-13.bash 0
RC2_AOF_COUNTER before=5 recovered=5
```

The required API replacement test kept Redis running and showed that application restarts preserve the Redis-backed count. This optional experiment confirmed recovery of AOF-synchronized data when Terraform replaced Redis and reused its volume. Redis synchronizes the AOF at approximately one-second intervals in this configuration. Recent unconfirmed writes can be lost on abrupt failure, and a full destroy removes the volume. [Terraform lifecycle and durability steps](../README.md#terraform-state-and-container-lifecycle)
