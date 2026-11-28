# CS 554 Project 3 · Reproducible Infrastructure with Terraform

Terraform deploys the unchanged instructor HTTP API and Redis to a dedicated Docker bridge. The API is reachable on a configurable loopback port. Redis has no published host port and stores its data in a named volume. The walkthrough deploys dev and test in separate Terraform workspaces, one at a time.

## Reproduce and review

- Start with the [TA grading guide](TA_GRADING_GUIDE.md) for requirement-to-evidence navigation and [test results](TEST_RESULTS.md) for the platform verification scope.

- Follow the architecture diagram and walkthrough to build the API image, provision dev, change its port, verify counter persistence, reconcile drift, and tear down both environments. [Architecture, setup, verification, and teardown](project-3-terraform/README.md)
- Review the rubric mapping and sanitized execution records for the observed plan actions, HTTP responses, and cleanup checks. [Execution evidence](project-3-terraform/evidence/README.md)
- Inspect the reusable Redis module, instructor source provenance, and package integrity results. [Redis module](project-3-terraform/modules/redis/README.md) · [Instructor source provenance](SOURCE_BASELINE.md) · [Release manifest](RELEASE_MANIFEST.md)

The lifecycle was tested on Linux amd64 with Terraform `1.14.0`, Docker Engine `29.9.2`, and Docker provider `4.6.0`. The configuration requires Terraform `1.9.0` or later. Coverage for Linux arm64, macOS amd64 and arm64, and Windows amd64 is limited to authenticated provider checksums.

For GitHub Codespaces, open `remy-cs554-fall2026/p3-submission` and select the branch designated in the course submission before creating the Codespace. Fresh Codespaces bootstrap and core lifecycle passed with a recovered HTTP startup observation. [Acceptance record](project-3-terraform/evidence/09-fresh-codespaces-acceptance.md). [Prerequisites and Codespaces setup](project-3-terraform/README.md#prerequisites-and-configuration)

Workspace validation is an operational safeguard against selecting the wrong environment. Filesystem and Docker daemon permissions enforce the security boundary. Direct state overrides, including the legacy `-state` option, are outside the supported workflow.

The official assignment and grading rubric are external course materials titled *Project 3: Reproducible Infrastructure with Terraform*, CS 454 / CS 554 Cloud Computing, Fall 2026.

## AI assistance

OpenAI ChatGPT assisted with architecture, requirements interpretation, acceptance commands, evidence review and release preparation. The student directed the work, executed fresh Codespaces acceptance and retains final submission authority. OpenAI Codex assisted with the Terraform implementation, verification, documentation, and submission packaging. Anthropic Claude provided a separate review of the implementation. The evidence records the results of the Terraform, Docker, and HTTP commands run during verification. [Execution evidence and provenance](project-3-terraform/evidence/README.md)
