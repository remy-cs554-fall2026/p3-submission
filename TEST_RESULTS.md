# Test results and remaining acceptance plan

## Evidence baseline

The independently reviewed implementation is `2436721f46218f95cb4a7905a67752a27b96fac2`. The fresh student Codespaces run tested workbench package `7729c5c5e6c8b1cad533bf980714e81c2675301e`. Release RC1 `78912fef0c79150aa1a528df29120c9beea0b9f1` preserves that implementation, adds a sanitized acceptance summary and documentation, and excludes private engineering history.

| Environment / scenario | Status | Evidence |
| --- | --- | --- |
| Codex Cloud Linux amd64, Terraform 1.14.0, Docker 29.9.2, provider 4.6.0 | Historical lifecycle pass | [Evidence index](project-3-terraform/evidence/README.md) |
| Independent Linux amd64 review | Approved with nonblocking findings; focused workspace regression 20/20 at Terraform 1.14.0 and 1.9.0; not a verbatim rewritten README run | Private assurance record; [remediation context](project-3-terraform/evidence/08-remediation.md) |
| Fresh GitHub Codespaces default Linux amd64, Terraform 1.14.0, Docker 29.9.2-2 | Core lifecycle pass after recovered initial test HTTP error 52; adapted commands | [09](project-3-terraform/evidence/09-fresh-codespaces-acceptance.md) |
| Redis disk durability | Historical pass; not repeated in fresh Codespaces | [08](project-3-terraform/evidence/08-remediation.md) |
| Linux arm64, macOS amd64/arm64, Windows amd64 provider packages | Authenticated checksums only, not native runtime execution | [08](project-3-terraform/evidence/08-remediation.md) |
| Second fresh Codespace, exact README | NOT RUN | Pending |
| Windows native Terraform + Docker Desktop Linux containers | NOT RUN | Pending |
| Ubuntu VMware guest with Docker Engine | NOT RUN | Pending |

Historical evidence predates the latest candidate in places; no assertion that all tests ran on the final distribution. The historical remediation record's statement that fresh Codespaces is untested reflects its original date and is superseded by record 09. Startup error 52 resolved without infrastructure changes; root cause was not proven. Legacy direct state overrides are outside the supported workflow.

## Additional test sequence (student-operated)

For each target, use a disposable clean checkout pinned to the candidate being evaluated. Do not use a shared production Docker daemon. Record commit, OS/architecture, Terraform and Docker client/server versions and provider version; verify free ports 18080, 18081, 18082 and project names. Do not record credentials, state contents, private endpoints or tokens. Keep raw logs private; publish sanitized excerpts.

1. Second fresh Codespace: follow the project README from prerequisites through step 5, in the same Bash session. Paste code blocks only, not Markdown fences. Use the documented literal terraform destroy confirmations. Record every named PASS/FAIL and any deviation, including old-port refusal and final cleanup. If a startup HTTP error occurs, follow the documented recovery, record it and do not label the run verbatim.
2. Optional disk test: while dev exists, follow the README's optional WAITAOF procedure if supported. Capture acknowledged write, new Redis identity, same volume and recovered counter/sentinel. Skip with reason if unsupported; do not claim crash-proof durability.
3. Windows: Docker Desktop Linux containers, native Windows amd64 Terraform and compatible Bash utilities; verify daemon context/socket and published loopback access. Run the same walkthrough. WSL2 is a separate Linux-userland test and must not be described as native Windows Terraform.
4. Ubuntu VMware: use an isolated guest with Docker Engine and Terraform installed. Run the same walkthrough inside the guest; no bridged/public exposure is required. Record distro, VM architecture and tool versions.
5. For each run verify final empty states, absence of project containers, bridge and named volumes, cached image behavior, and clean Git status. Record any incomplete test honestly. Do not remove unrelated objects.

## Release gates

- RC1: frozen accepted implementation and evidence; no course submission.
- RC2: TA guide, documentation clarity, and recorded results of any extra tests actually performed. No implementation changes unless a verified defect warrants a new reviewed candidate.
- Final: validate live LMS requirements and AI disclosure policy; ensure TA has access; verify manifest payload, all relative links and GitHub Mermaid rendering; obtain student approval. Tag a new final version only when ready. Never move an existing release tag.

The student should prioritize the literal README run and rubric/access check before cross-platform experiments. A release candidate is not a promise of a particular grade.
