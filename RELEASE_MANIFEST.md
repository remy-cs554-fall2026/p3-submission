# CS 554 Project 3 release manifest

- **Approved implementation** `2436721f46218f95cb4a7905a67752a27b96fac2`
- **Source packaging commit** `7729c5c5e6c8b1cad533bf980714e81c2675301e` on `release/p3-submission-package` in the workbench
- **Published RC1 commit** `78912fef0c79150aa1a528df29120c9beea0b9f1`
- **Imported RC2 candidate** `c025487e2e4ff44e382d4697c855a1a9689bd892`, tree `bef3163fea6415658c9721bab38a480d7f6ff8bb`
- **Student-tested corrected walkthrough commit** `877a00f02af1842d6569e30d154189e05f32ed50`, tree `02a83345bff64bb25539c1e9224ac614ca46f8bf`
- **RC2 distribution payload tree** `efc6a34eb47f088ee1f99d80b76fd858a503657d`

The payload tree is the distribution tree with this manifest excluded from the calculation (avoiding a self-referential hash). Run the command from the repository root at the grading revision to verify the value above. A documentation-only packaging commit preserves the tested Terraform files and executable README blocks.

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
project-3-terraform/evidence/10-codex-cloud-t03.md
project-3-terraform/evidence/11-codex-cloud-t04.md
project-3-terraform/evidence/12-codex-http-retry.md
project-3-terraform/evidence/13-student-rc2-codespaces-acceptance.md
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

## Excluded records

- The official handout and rubric are available through the Fall 2026 CS 454 / CS 554 course materials. The workbench verified the source PDF SHA-256 `a499b8cfb636696ffd6fcb1e3465f3608471d8da4e402c780995e8be903c613a`. The payload omits `reference/assignment-complete.pdf` pending redistribution authorization.
- The private engineering workspace retains unsanitized evidence. The payload excludes raw assurance records, credentials, generated state, saved binary plans, provider caches, and private variable files.

## Evidence sanitization

Records 01–08 preserve historical commands, plan actions, exit codes, assertions, API and Redis counts, tool versions, checksums, and Git provenance. Record 09 preserves the student's adapted fresh Codespaces summary. Records 10–11 preserve the earlier RC2 run output, tested command ranges and revisions, and the initial isolated-runner failure. Record 12 identifies the corrected README blob and captures the focused retry and counter results. Record 13 records the 61 student PASS outputs, source revision, original raw recording SHA-256, and observed results; the raw recording stays outside the distribution. Historical records use aliases for repeated runtime IDs, hostnames, state lineages, and internal addresses. [Evidence index](project-3-terraform/evidence/README.md)

## Implementation integrity

The 13 approved paths match the implementation commit's Git blob IDs and file modes. The workbench import also matched the original RC2 candidate tree exactly. Run this diff in Bash from the workbench repository root. Expect no output and exit `0`.

```bash
git diff --exit-code 2436721f46218f95cb4a7905a67752a27b96fac2 HEAD -- \
  project-3-terraform/{.terraform.lock.hcl,main.tf,outputs.tf,variables.tf,versions.tf,terraform.tfvars.example} \
  project-3-terraform/app/{Dockerfile,app.js} \
  project-3-terraform/environments/{dev,test}.tfvars.example \
  project-3-terraform/modules/redis/{main.tf,outputs.tf,variables.tf}
```

The earlier revised T03 run at `78ef0d99` and the corrected student run at `877a00f0` passed formatting and validation. The retry correction has focused Bash and jq verification. [Earlier T03 evidence](project-3-terraform/evidence/10-codex-cloud-t03.md) · [Focused tests](project-3-terraform/evidence/12-codex-http-retry.md) · [Student acceptance](project-3-terraform/evidence/13-student-rc2-codespaces-acceptance.md)

## Acceptance scope

- Codex ran the applicable Bash blocks verbatim at `c025487e` and `78ef0d99` in separate fresh Linux amd64 runners on Codex Cloud with Terraform `1.14.0`, Docker `29.10.1`, and Docker provider `4.6.0`. [Earlier T03 evidence](project-3-terraform/evidence/10-codex-cloud-t03.md) · [Earlier T04 evidence](project-3-terraform/evidence/11-codex-cloud-t04.md)
- The student used adapted commands at `7729c5c5` in a fresh Linux amd64 GitHub Codespace and recovered from curl error 52. The student subsequently ran the corrected README at `877a00f0` in a fresh Codespace, passing 61/61 assertions including the optional Redis durability test, with no recorded curl diagnostics. Native Windows, Ubuntu VMware, macOS and Linux arm64 runtime tests are not recorded. [Corrected student acceptance](project-3-terraform/evidence/13-student-rc2-codespaces-acceptance.md). [Codespaces evidence](project-3-terraform/evidence/09-fresh-codespaces-acceptance.md) · [Platform matrix](TEST_RESULTS.md)
- The student directed the work and retains submission authority. [AI assistance](README.md#ai-assistance)
