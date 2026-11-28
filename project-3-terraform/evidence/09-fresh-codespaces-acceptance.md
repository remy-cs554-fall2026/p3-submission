# Fresh Codespaces acceptance — November 27–28, 2026

**PASS with recovered HTTP startup observation.**

The student executed an adapted acceptance sequence in a newly created default-image Linux amd64 GitHub Codespace at workbench package commit `7729c5c5e6c8b1cad533bf980714e81c2675301e` (tree `433d5aa8ac5b49b5a1ab1cf9a243c6a3fcd139c0`). The approved implementation commit is `2436721f46218f95cb4a7905a67752a27b96fac2`. ChatGPT supplied commands and reviewed the student-provided terminal output. This is a sanitized summary and selected observed messages, not a continuous raw transcript.

| Test | Observed result |
| --- | --- |
| Preflight | Correct branch and commit; clean working tree; Docker client/server 29.9.2-2; required shell utilities available. |
| Bootstrap | Terraform initially absent; documented Linux amd64 download checksum passed; Terraform 1.14.0 installed. |
| Initialization | API image built; read-only lockfile initialization installed Docker provider 4.6.0; fmt reported no errors; validate succeeded. |
| Dev | Five resources created; five managed addresses listed; API loopback port 18080; Redis healthy, no published host port; HTTP Redis counts 1 and 2, no Redis errors. |
| Change | Baseline plan empty; host port 18080 to 18081; JSON plan check confirmed only API replacement; Docker port check passed. |
| Persistence | Forced API replacement; API ID changed; local count 1 after replacement; Redis count 3 to 4; Redis ID and named volume identity unchanged; no Redis errors. |
| Drift | Restart policy manually changed to always; plan exactly one API in-place update; restored no; same API ID; subsequent plan empty. |
| Dev teardown | Exactly five resources destroyed; state empty before test started. |
| Test | Separate workspace and names, port 18082; exactly five resources created; first HTTP call returned curl error 52. Later calls on same API container succeeded, counts 1 and 2; correct test Redis DNS name, no Redis error, no Redis host ports; plan empty. |
| Cleanup | Test destroy removed exactly five resources; both states empty; no project-named containers, networks or volumes; default workspace selected; Git working tree clean. |

Selected terminal messages (intervening output omitted):

```text
terraform_1.14.0_linux_amd64.zip: OK
Terraform v1.14.0
Terraform has been successfully initialized!
Success! The configuration is valid.
Apply complete! Resources: 5 added, 0 changed, 0 destroyed.
PASS: API port changed to 18081
PASS: API replaced
PASS: Redis container unchanged
PASS: Redis volume unchanged
PASS: Redis counter preserved
PASS: Drift corrected without replacing API
PASS: Development state empty
curl: (52) Empty reply from server
PASS: Test API and Redis operational
Apply complete! Resources: 0 added, 0 changed, 5 destroyed.
PASS: Both environments cleaned up
PASS: Repository unchanged
=== FINAL RUNTIME ACCEPTANCE PASSED ===
```

The cause of the first empty reply was not established; the timing is consistent with API startup readiness. Subsequent requests succeeded without changing infrastructure. The recovery used bounded curl retries with proxy bypass. See [walkthrough](../README.md) for the troubleshooting guidance. Retry requests can increment counters: compare two successful calls rather than assume the initial count after retry.

This run was not a verbatim execution of the full README; some assertions, including former-port refusal and the optional Redis disk-recovery experiment, were not repeated. The subsequent corrected student run also exercised these scenarios. [Corrected acceptance](13-student-rc2-codespaces-acceptance.md). Native Windows and Ubuntu VMware remain untested. Documentation-only changes in the distribution do not constitute another runtime test.
