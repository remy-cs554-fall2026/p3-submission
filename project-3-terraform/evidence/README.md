# Execution evidence

Records 01–08 preserve historical sanitized execution evidence. Record 09 summarizes the student-operated fresh Codespaces run. The private workbench history retains the originals.

Host and scratch paths are shown as relative placeholders. Aliases stand in for runtime container and bridge IDs, derived hostnames, internal bridge addresses, state lineage IDs, and local state digests. Matching aliases preserve the identity comparisons in the original records. Loopback addresses and ports document the API bindings. Public distribution endpoints identify the tool and provider sources.

Transcripts 01–07 were collected through an execution harness in the p3-workbench Codex Cloud environment on November 27, 2026. The harness ran the Terraform, Docker, and HTTP commands and added assertions. The README describes a manual walkthrough of the same scenarios. Terraform 1.14.0 used `kreuzwerker/docker` 4.6.0 with Docker Engine 29.9.2.

The original transcripts record workbench `main` at `e2c380dd564423087e28151596458dd15d82e5f4` as `HEAD`, with the implementation in the working tree. Claude independently reviewed the subsequent implementation commit `dd3026c6128850d8844779254bea5c7274a720cc`. The later remediation commit adds a separate verification record. The provisioning transcript records the original instructor application and Dockerfile hashes. [Remediation verification](08-remediation.md)

| Rubric | Transcript | Checks and observations |
| --- | --- | --- |
| A · Declare and provision | [Dev provisioning](01-provision.txt) | Image build, init, format check, and validate passed. Plan and apply created five resources. Calls to port 18080 returned Redis counts 1 and 2 with `redisError: null`. Docker showed Redis DNS discovery, an empty Redis port binding map, and the named volume at `/data`. |
| B · Parameterize and evolve | [Controlled port change](02-port-change.txt) | A plan with the original inputs had no changes. Setting `host_port=18081` replaced only the API because Docker sets the mapping at creation. The new endpoint worked, the old port refused connections, and Redis, network, and volume identities matched. |
| C · State, persistence, and lifecycle | [Dev provisioning](01-provision.txt) · [API replacement](03-api-persistence.txt) · [Destroy and test](05-cleanup-and-test.txt) | State listed the five managed addresses. Explicit API replacement produced a new API ID and reset the local counter from 2 to 1. The Redis counter advanced from 4 to 5 with the same Redis container and volume. Teardown checked empty state, resource removal in Docker, and connection refusal on the old API endpoints. |
| D · Engineering explanation | [Project README](../README.md) | Architecture, prerequisites and teardown, Docker Compose comparison, and AWS and Azure mappings. |
| E · Evidence and hygiene | [Clean provider initialization](06-clean-provider-init.txt) · [Terraform bootstrap](07-codespace-tool-bootstrap.txt) | A scratch copy installed the signed provider from the registry with the checked-in lockfile in read-only mode. The documented CLI download passed its checksum check in the canonical environment. These transcripts contain text output and selected assertions. |

| CS 554 extension | Result |
| --- | --- |
| Reusable module | The Redis module owns the Redis container, image resource, and volume. Its contract is documented. [Module README](../modules/redis/README.md) |
| Nonconcurrent environments | Dev was destroyed before test applied with separate resource names, port 18082, and a separate state lineage. [Destroy and test](05-cleanup-and-test.txt) |
| Reversible drift | Docker reported the manual restart-policy change from `no` to `always`. Terraform planned and applied one in-place API update back to `no`. The API ID stayed the same, its Redis call still worked, and the follow-up plan was empty. [Drift and recovery](04-drift.txt) |
| State, secrets, and team collaboration | The walkthrough covers local workspace isolation, sensitive state and plan data, shared-backend controls, and apply ownership. [Project README](../README.md#5-destroy-dev-and-run-test-separately) |

The original persistence experiment kept Redis running during API replacement. The remediation run separately replaced the Redis container and verified on-disk recovery. The Codespaces bootstrap commands ran in the canonical Cloud environment. Fresh Codespaces bootstrap and core lifecycle passed with a recovered HTTP startup observation. [Acceptance record](09-fresh-codespaces-acceptance.md). [Remediation verification](08-remediation.md) · [Walkthrough prerequisites](../README.md#prerequisites-and-configuration)
