# TA grading guide — CS 554 Project 3

This guide is a navigation aid for the Fall 2026 handout, not a substitute grading rubric or a claim of full credit. The handout allocates 100 points across five parts; the graduate extensions have no separate printed weights. The course materials remain authoritative.

**Start here:** [Architecture and executable walkthrough](project-3-terraform/README.md) · [Evidence index](project-3-terraform/evidence/README.md) · [Platform and test results](TEST_RESULTS.md) · [Source provenance](SOURCE_BASELINE.md).

## Required environment and scenario

| Requirement | Implementation | Evidence / expected result |
| --- | --- | --- |
| Reuse the unchanged Exercise 03 API | [app.js](project-3-terraform/app/app.js), [Dockerfile](project-3-terraform/app/Dockerfile), [source baseline](SOURCE_BASELINE.md) | Build the documented local API image; source provenance identifies the pinned instructor commit. |
| Terraform-managed application, Redis, dedicated network and persistent volume | [main.tf](project-3-terraform/main.tf), [Redis module](project-3-terraform/modules/redis/main.tf) | [Provisioning](project-3-terraform/evidence/01-provision.txt): five managed addresses, including the Redis image resource. |
| Name-based connectivity and environment variables | Root configuration and module | HTTP response identifies the expected Redis hostname and increasing counter. |
| Configurable API port only; no host Redis port | Root configuration and [variables](project-3-terraform/variables.tf) | API loopback binding; Redis has no published host port. Dedicated bridge is not a defense against a privileged Docker operator. |
| Explicit images and external build documented | Root and module configuration; walkthrough prerequisites | API image tag and Redis 7-alpine; local Docker build required. Tags can move. No paid cloud deployment. |

## Part A — Declare and provision (35 points)

| Criterion | Where to inspect | Expected observation |
| --- | --- | --- |
| Valid configuration; pinned provider | [versions.tf](project-3-terraform/versions.tf), [lockfile](project-3-terraform/.terraform.lock.hcl) | Docker provider exactly 4.6.0, Terraform >= 1.9.0. |
| Meaningful names; no machine-specific paths | Root/module configuration and variables | Names derive from environment; no hard-coded host path. |
| init, fmt, validate, plan, apply | [Walkthrough step 1](project-3-terraform/README.md#1-build-deploy-and-verify-dev), [01](project-3-terraform/evidence/01-provision.txt), [06](project-3-terraform/evidence/06-clean-provider-init.txt) | All commands succeed; plan five creates, apply five added. |
| Working HTTP API communicates with Redis | [01](project-3-terraform/evidence/01-provision.txt), [09](project-3-terraform/evidence/09-fresh-codespaces-acceptance.md) | Two successful calls advance Redis count; redisError null. |

## Part B — Parameterize and evolve (20 points)

| Criterion | Where to inspect | Expected observation |
| --- | --- | --- |
| At least two inputs, including host_port; example variable file | [variables.tf](project-3-terraform/variables.tf), [example](project-3-terraform/terraform.tfvars.example), [dev example](project-3-terraform/environments/dev.tfvars.example), [test example](project-3-terraform/environments/test.tfvars.example) | Three inputs: environment, host_port, api_image. |
| Output usable endpoint | [outputs.tf](project-3-terraform/outputs.tf) | terraform output -raw api_url gives loopback HTTP endpoint. |
| Change nonsecret input; save readable plan; apply and show new settings | [Step 2](project-3-terraform/README.md#2-change-only-the-published-http-port), [02](project-3-terraform/evidence/02-port-change.txt), [09](project-3-terraform/evidence/09-fresh-codespaces-acceptance.md) | Port 18080 to 18081; API alone replaced (1 add, 1 destroy); new binding works; old port refuses in historical evidence. |
| Explain update versus replacement | Step 2 and lifecycle discussion | Docker port mapping is creation-time; restart policy can update in place. |

## Part C — State, persistence and lifecycle (20 points)

| Criterion | Where to inspect | Expected observation |
| --- | --- | --- |
| State list and identify managed objects | [Step 1](project-3-terraform/README.md#1-build-deploy-and-verify-dev), [01](project-3-terraform/evidence/01-provision.txt) | API, bridge, Redis container, image and volume. |
| Counter survives API replacement; Redis and volume intact | [Step 3](project-3-terraform/README.md#3-replace-the-api-and-verify-counter-persistence), [03](project-3-terraform/evidence/03-api-persistence.txt), [09](project-3-terraform/evidence/09-fresh-codespaces-acceptance.md) | API ID changes; local count resets; Redis count increases; Redis and volume identities stable. Fresh Codespaces count 3 to 4. |
| Explain additional Redis disk-durability test | [Optional experiment](project-3-terraform/README.md#optional-redis-disk-durability-experiment), [08](project-3-terraform/evidence/08-remediation.md) | Synchronize sentinel to AOF; replace Redis alone; same volume, new Redis ID and recovered sentinel/count. Not repeated in fresh Codespaces. |
| Explain configuration vs state and manual change | [Lifecycle explanation](project-3-terraform/README.md#terraform-state-and-container-lifecycle), [Step 4](project-3-terraform/README.md#4-introduce-and-reconcile-drift) | Desired configuration vs recorded resource mapping; refresh detects restart policy change; normal plan restores it. |
| Destroy and verify removal; explain cleanup | [Step 5](project-3-terraform/README.md#5-destroy-dev-and-run-test-separately), [05](project-3-terraform/evidence/05-cleanup-and-test.txt), [09](project-3-terraform/evidence/09-fresh-codespaces-acceptance.md) | Both environments destroyed sequentially, empty states, no project containers/networks/volumes; Redis data deleted, images cached. Walkthrough uses literal terraform destroy; fresh acceptance used saved destroy plans and apply. |

## Part D — Engineering explanation (15 points)

| Criterion | Location |
| --- | --- |
| Concise architecture diagram | [Project README](project-3-terraform/README.md), opening Mermaid diagram and caption. |
| Prerequisites and reproducible setup/teardown | [Prerequisites](project-3-terraform/README.md#prerequisites-and-configuration), steps 1–5. |
| Terraform versus Docker Compose | [Comparison](project-3-terraform/README.md#docker-compose-and-cloud-equivalents). |
| Container workload, network/subnet isolation, storage, external endpoint; AWS and Azure mappings | [Cloud mapping](project-3-terraform/README.md#local-infrastructure-and-cloud-equivalents). AWS ECS/Fargate, VPC/security groups, Cloud Map, EFS, ALB; Azure Container Apps, VNet/internal ingress, service discovery, Azure Files, HTTPS ingress. Conceptual mappings only. |

## Part E — Evidence and repository hygiene (10 points)

| Requested evidence | Location |
| --- | --- |
| Validate, plan, apply, HTTP tests, state list | [01](project-3-terraform/evidence/01-provision.txt) |
| Controlled change | [02](project-3-terraform/evidence/02-port-change.txt) |
| Persistence | [03](project-3-terraform/evidence/03-api-persistence.txt) |
| Destroy and cleanup | [05](project-3-terraform/evidence/05-cleanup-and-test.txt) |
| Provider lock and clean initialization | [06](project-3-terraform/evidence/06-clean-provider-init.txt), [lockfile](project-3-terraform/.terraform.lock.hcl) |
| State, caches, private tfvars, plans, credentials excluded | [Ignore rules](project-3-terraform/.gitignore), [manifest](RELEASE_MANIFEST.md); tracked file list contains no such generated files. |

## Graduate extensions — required for CS 554

| Extension | Implementation and evidence |
| --- | --- |
| Reusable component with documented inputs/outputs | [Redis module](project-3-terraform/modules/redis/README.md), called once per selected environment from root. |
| Two nonconcurrent configurations with distinct names and ports | [Step 5](project-3-terraform/README.md#5-destroy-dev-and-run-test-separately), [dev/test examples](project-3-terraform/environments), [05](project-3-terraform/evidence/05-cleanup-and-test.txt), [09](project-3-terraform/evidence/09-fresh-codespaces-acceptance.md). Same implementation, separate workspace state. |
| Safe drift experiment with expected/observed plan and recovery | [Step 4](project-3-terraform/README.md#4-introduce-and-reconcile-drift), [04](project-3-terraform/evidence/04-drift.txt), [09](project-3-terraform/evidence/09-fresh-codespaces-acceptance.md). Expected one in-place change; observed one; restore restart policy no, then empty plan. |
| State isolation, secrets and collaboration risks | [Step 5](project-3-terraform/README.md#5-destroy-dev-and-run-test-separately), final discussion; workspace validation is not an authorization boundary; state and plans require protection; shared locking and apply ownership discussed. No remote backend required. |

## Submission and safety

Repository URL or approved archive; include exact commands, versions, source, diagram and evidence. Use nonproduction sample data, unprivileged loopback ports, no datastore host publication, no billable deployment for a grade, no credentials. Codespaces may consume a personal allowance or incur charges depending on account settings; use local Docker if avoiding any metered usage. The course handout is not redistributed here.

**Remaining verification:** student to compare this guide against the live LMS handout and any separate rubric, confirm instructor access to the private repository, and authorize submission. The captured handout was three pages; the reviewer noted that an additional uncaptured page could not be ruled out. No separate rubric was available to this audit. See [test results](TEST_RESULTS.md) for execution limits.
