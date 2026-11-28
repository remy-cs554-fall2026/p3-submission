# CS 554 Project 3 · Reproducible Infrastructure with Terraform

Terraform deploys the instructor HTTP API and Redis to a dedicated Docker bridge. Docker publishes the API on a configurable IPv4 loopback port. Redis uses a named data volume and has no published host port. The walkthrough deploys and destroys `dev` before deploying `test` in a separate Terraform workspace.

## Review and reproduce

- Start with the grading guide for Parts A–E and the four CS 554 extensions. Review platform-specific test scope before choosing a runner. [TA grading guide](TA_GRADING_GUIDE.md) · [Test results](TEST_RESULTS.md)
- Follow the architecture diagram, prerequisites, and Bash walkthrough to provision dev, change its port, verify API replacement persistence, reconcile drift, and destroy both stacks. Run the optional Redis disk experiment while dev is still deployed. [Project walkthrough](project-3-terraform/README.md)
- Review recorded plan actions, HTTP and Redis results, and cleanup assertions at their tested revisions. [Execution evidence](project-3-terraform/evidence/README.md)
- Inspect the reusable Redis module, instructor source provenance, and release payload identity. [Redis module](project-3-terraform/modules/redis/README.md) · [Source baseline](SOURCE_BASELINE.md) · [Release manifest](RELEASE_MANIFEST.md)

Use Terraform `1.14.0` and the checked-in Docker provider `4.6.0` lockfile for the reference run. The Terraform version constraint is `>= 1.9.0`. For GitHub Codespaces, create a Codespace from the designated branch and verify the checkout's commit before running the commands. [Setup and platform notes](project-3-terraform/README.md#prerequisites-and-configuration)

The student ran an adapted core lifecycle in a fresh Linux amd64 GitHub Codespace at workbench package `7729c5c5`. The first HTTP request in the test workspace returned curl error 52 and later requests succeeded. Codex ran the applicable Bash blocks verbatim on Linux amd64 in Codex Cloud at the original RC2 candidate `c025487e` and the earlier revised walkthrough `78ef0d99`. Codex separately verified the retry correction with simulated failures and counter fixtures. On November 28, 2026, the student executed the corrected walkthrough at `877a00f02af1842d6569e30d154189e05f32ed50` in a fresh Linux amd64 GitHub Codespace. All 61 recorded assertions passed (52 required and 9 optional); the test HTTP checks passed without a recorded curl error. [Current student acceptance](project-3-terraform/evidence/13-student-rc2-codespaces-acceptance.md). [Student Codespaces record](project-3-terraform/evidence/09-fresh-codespaces-acceptance.md) · [Codex walkthrough records](project-3-terraform/evidence/10-codex-cloud-t03.md) · [Focused retry evidence](project-3-terraform/evidence/12-codex-http-retry.md) · [Platform matrix](TEST_RESULTS.md)

The authoritative course handout and rubric are titled *Project 3: Reproducible Infrastructure with Terraform*, CS 454 / CS 554 Cloud Computing, Fall 2026. Access them through the course materials.

## AI assistance

The student directed the work, ran both the adapted and corrected GitHub Codespaces sequences described above, and retains final submission authority. OpenAI ChatGPT assisted with architecture, requirements interpretation, acceptance commands, evidence review, and release preparation. OpenAI Codex assisted with the Terraform implementation, verification, documentation, and packaging. Anthropic Claude independently reviewed the implementation, ran focused workspace regression checks, and reviewed the earlier walkthroughs. The student-operated acceptance is distinct from those independent tests. [Execution evidence and provenance](project-3-terraform/evidence/README.md)
