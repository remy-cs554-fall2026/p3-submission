# CS 554 Project 3 release manifest

- **Approved implementation SHA** `2436721f46218f95cb4a7905a67752a27b96fac2`
- **Distribution package SHA** `b0c4dfc3c73c028c1078906b51b18b22bb237ef9`
- **Source packaging commit** `7729c5c5e6c8b1cad533bf980714e81c2675301e` on `release/p3-submission-package` in the private workbench
- **Release candidate** RC2 documentation work in progress (not submitted)
- **RC1 baseline commit** `78912fef0c79150aa1a528df29120c9beea0b9f1`

The distribution SHA is the SHA-1 Git tree ID for all files listed below except this manifest. The manifest records the payload ID without including itself in that calculation. At the packaging commit, the following command reconstructs that tree ID.

```bash
git ls-tree HEAD | awk -F '\t' '$2 != "RELEASE_MANIFEST.md"' | git mktree
```

## Included files

```text
README.md
RELEASE_MANIFEST.md
SOURCE_BASELINE.md
TA_GRADING_GUIDE.md
TEST_RESULTS.md
project-3-terraform/.gitignore
project-3-terraform/.terraform.lock.hcl
project-3-terraform/README.md
project-3-terraform/app/Dockerfile
project-3-terraform/app/app.js
project-3-terraform/environments/dev.tfvars.example
project-3-terraform/environments/test.tfvars.example
project-3-terraform/evidence/01-provision.txt
project-3-terraform/evidence/02-port-change.txt
project-3-terraform/evidence/03-api-persistence.txt
project-3-terraform/evidence/04-drift.txt
project-3-terraform/evidence/05-cleanup-and-test.txt
project-3-terraform/evidence/06-clean-provider-init.txt
project-3-terraform/evidence/07-codespace-tool-bootstrap.txt
project-3-terraform/evidence/08-remediation.md
project-3-terraform/evidence/09-fresh-codespaces-acceptance.md
project-3-terraform/evidence/README.md
project-3-terraform/main.tf
project-3-terraform/modules/redis/README.md
project-3-terraform/modules/redis/main.tf
project-3-terraform/modules/redis/outputs.tf
project-3-terraform/modules/redis/variables.tf
project-3-terraform/outputs.tf
project-3-terraform/terraform.tfvars.example
project-3-terraform/variables.tf
project-3-terraform/versions.tf
```

## Excluded files and records

- `reference/assignment-complete.pdf`. The official Project 3 handout and grading rubric are available through the Fall 2026 CS 454 / CS 554 course materials. Redistribution authorization was unverified.
- Original unsanitized versions of the evidence records. The exact originals are retained in the private workbench history at the approved implementation commit.
- Private agent prompts, internal governance artifacts, raw assurance records, and generated Terraform state, saved plans, caches, or private variable files.

## Evidence sanitization

The eight historical labeled distribution records preserve the historical Terraform commands, plan actions, exit codes, assertions, API and Redis counts, tool versions, source and provider checksums, and Git provenance. Repeated runtime identities use consistent aliases where the evidence compares them. Host-specific paths, runtime identifiers, private bridge addresses, state lineages, and state digests were replaced with aliases or placeholders. The review also checked for outbound addresses, proxy configuration, and agent session identifiers. The loopback ports and public dependency sources are retained. [Evidence index](project-3-terraform/evidence/README.md)

## Implementation integrity

- All seven Terraform configuration files, the Docker provider lockfile, both application files, and all three variable examples matched the approved candidate byte for byte and retained their Git file modes.
- The application and Dockerfile Git blob IDs matched the original instructor-source checksums in the provisioning transcript. [Starter provenance](SOURCE_BASELINE.md) · [Provisioning transcript](project-3-terraform/evidence/01-provision.txt)
- Terraform `1.14.0` on Linux amd64 passed `terraform fmt -check -recursive project-3-terraform` and a formatting check on each of the three `.tfvars.example` files.
- Repository-relative documentation links resolved to included paths and headings. The packaging diff passed `git diff --check`.

## Remaining limitations

- The historical Docker lifecycle and initialization runs used Terraform `1.14.0` on Linux amd64. Historical verification of Terraform `1.9.0` was an isolated Terraform-only workspace simulation. Terraform authenticated provider package checksums for Linux arm64, macOS amd64 and arm64, and Windows amd64. Native execution on those targets remains untested. A subsequent fresh Codespaces core lifecycle passed with a recovered initial HTTP error; the walkthrough was adapted rather than followed verbatim. [Acceptance record](project-3-terraform/evidence/09-fresh-codespaces-acceptance.md). [Remediation verification](project-3-terraform/evidence/08-remediation.md)
- The historical transcripts predate the approved candidate's final targeted Redis image workspace check. This packaging verification covered byte identity, formatting, and documentation links.
- The original packaging did not verify the final repository branch. The release candidate is promoted separately from workbench history; use the release tag or branch designated at final submission. [Codespaces setup](project-3-terraform/README.md#prerequisites-and-configuration)
- The AI disclosure records ChatGPT, Codex, Claude, and the student's roles. A separate course-wide disclosure format could not be verified. [AI assistance](README.md#ai-assistance)
