# Student RC2 Codespaces acceptance — T03 and T04

**Result: PASS — 61/61 recorded assertions (52 required, 9 optional).**

Student-operated interactive acceptance of the corrected README in a fresh GitHub Codespace on November 28, 2026. ChatGPT (Architect) supplied the commands and reviewed the recording; it did not execute the infrastructure commands. This is an architect-verified student evidence record, not an independent reviewer disposition.

## Provenance

| Field | Value |
| --- | --- |
| Tested workbench branch | `codex/rc2-ta-readiness` |
| Tested commit | `877a00f02af1842d6569e30d154189e05f32ed50` |
| Tested tree | `02a83345bff64bb25539c1e9224ac614ca46f8bf` |
| Tested project README blob | `4fe0d72ad3e3cd8686eaa69cc2300fd2d4187f88` |
| Platform | GitHub Codespaces, Linux amd64 |
| Terraform | 1.14.0; downloaded archive checksum passed |
| Docker client and engine | 29.9.2-2 |
| Docker context / endpoint | default / unix:///var/run/docker.sock |
| Provider | kreuzwerker/docker 4.6.0; read-only lock initialization |
| Recording start (UTC) | 2026-11-28 11:49:19 |
| Recording end (UTC) | 2026-11-28 12:10:38 |
| Recording exit code | 0 |
| Original recording | rc2-codespaces-acceptance.log |
| Original bytes | 289846 |
| Original SHA-256 | `1fea49bc1e286068a506581aefcc7311e55f8063926d126ac53d5ad7b59c2080` |

The Architect recomputed the uploaded raw recording hash and verified an exact match to the checksum printed by the student. This proves consistency with the supplied checksum, not cryptographic proof of operator identity. The raw capture remains separate from the distribution; the student can supply it directly to the independent reviewer if required.

## Verification method

The Architect retrieved the README from the exact tested commit and compared the 19 applicable Bash blocks (preflight, Linux Terraform installation, and steps 1–5 including optional Redis replacement) with the recorded command echoes. After normalization of ANSI controls, prompt prefixes, redraw duplicates, blank lines and trailing whitespace, lengths and FNV-1a 32-bit fingerprints matched 19/19. This checks command-echo consistency rather than supplying an independent execution trace or cryptographic equivalence proof. Conditional Docker endpoint override, Windows and VMware setup were not applicable.

The Architect counted 61 actual PASS output lines, excluding command echoes and definitions. No emitted FAIL, Terraform error or curl error diagnostic was found; the recording ended with exit code 0. Individual command exit statuses were not independently captured. Both literal destroy commands were confirmed with yes; no manual recovery or command adaptations were observed. Final Git status had no entries before the temporary evidence-download copy was created.

## Results

| Scope | Passed | Outcome |
| --- | ---: | --- |
| Build, provision and validate dev | 7/7 | Five resources; three free ports; locked init, fmt and validate |
| HTTP, Redis, network and volume | 7/7 | Local and Redis counts 1 to 2; API-only loopback binding; named volume |
| Controlled port change | 7/7 | 18080 to 18081, API only replaced; old port refusal |
| Forced API replacement | 5/5 | Local count 2 to 1; Redis count 4 to 5; same Redis and volume |
| Optional Redis disk durability (T04) | 9/9 | WAITAOF OK, 1, 0; Redis-only replacement; sentinel and count recovered; same API |
| Drift detection and reconciliation | 8/8 | no to always to no; one in-place update; same API; empty plan |
| Dev cleanup | 6/6 | Five destroyed; state and Docker stack absent; old port refusal |
| Test provisioning and verification | 3/3 | Five created; port 18082; test counters 1 to 2; no Redis errors |
| Test cleanup and final convergence | 9/9 | Five destroyed; both states empty; default workspace; both cached images; clean Git status |
| **Total** | **61/61** | **PASS** |

## Assertion output index

Selected output labels in order, with raw LF-delimited original file line numbers (not a text viewer's reformatted lines). ANSI escapes and leading carriage returns are removed. The labels are not rewritten.

### Build, provision and validate dev (7/7)

```text
103: PASS: loopback port 18080 has no listener
104: PASS: loopback port 18081 has no listener
105: PASS: loopback port 18082 has no listener
1011: PASS: locked provider initialization
1012: PASS: Terraform formatting
1015: PASS: Terraform configuration
1208: PASS: dev plan creates exactly five stack resources
```

### HTTP, Redis, network and volume (7/7)

```text
1322: PASS: HTTP calls increment the same Redis key
1324: PASS: bridge contains only API and Redis
1325: PASS: API publishes only on 127.0.0.1:18080
1326: PASS: Redis has no published host port
1327: PASS: Redis mounts the named volume at /data
1329: PASS: HTTP response identifies the API and Redis DNS name
1330: PASS: Redis directly reports the HTTP response count
```

### Controlled port change (7/7)

```text
1358: PASS: dev is converged before the port change
1550: PASS: port change replaces only the API
1582: PASS: Terraform now reports port 18081
1583: PASS: Docker now publishes on loopback port 18081
1584: PASS: port change created a new API container
1585: PASS: old port 18080 refuses connections
1587: PASS: new endpoint reaches Redis
```

### API replacement and persistence (5/5)

```text
1786: PASS: forced replacement affects only the API
1856: PASS: new API reports its local count and advances the existing Redis count
1857: PASS: API container ID changed
1858: PASS: Redis container ID stayed the same
1859: PASS: Redis volume stayed the same
```

### Optional Redis disk durability (9/9)

```text
1909: PASS: Redis acknowledged the sentinel and synchronized the local AOF
2102: PASS: only the Redis container is marked for replacement
2159: PASS: Redis container ID changed
2160: PASS: Redis volume identity stayed the same
2161: PASS: replacement Redis mounts that volume at /data
2162: PASS: replacement Redis recovered the sentinel
2163: PASS: replacement Redis recovered the request counter
2164: PASS: the API container kept its ID
2166: PASS: the API reaches the replacement Redis and advances the recovered count
```

### Drift detection and reconciliation (8/8)

```text
2201: PASS: dev is converged before drift
2202: PASS: declared restart policy is no
2204: PASS: Docker now reports restart-policy drift to always
2251: PASS: Terraform plans only an in-place API update
2278: PASS: Terraform restored restart policy no
2279: PASS: API kept its original container ID
2281: PASS: API still reaches Redis after reconciliation
2291: PASS: follow-up plan is empty
```

### Dev cleanup (6/6)

```text
2643: PASS: workspace state is empty
2644: PASS: API container is absent
2645: PASS: Redis container is absent
2646: PASS: Docker bridge is absent
2647: PASS: Redis data volume is absent
2648: PASS: former API port refuses connections
```

### Test provisioning and verification (3/3)

```text
2841: PASS: test plan creates exactly five stack resources
2872: PASS: test deploy uses port 18082
2896: PASS: test API resolves its own Redis and increments the counter
```

### Test cleanup and final convergence (9/9)

```text
3184: PASS: workspace state is empty
3185: PASS: API container is absent
3186: PASS: Redis container is absent
3187: PASS: Docker bridge is absent
3188: PASS: Redis data volume is absent
3189: PASS: former API port refuses connections
3191: PASS: dev workspace is still empty
3194: PASS: local API image remains cached
3196: PASS: Redis image remains cached
```

## Interpretation and limitations

The earlier adapted student run at 7729c5c5 encountered curl exit 52 after test provisioning. This corrected run passed without a recorded curl error or manual recovery; it is live regression evidence, not an observed invocation of the retry branch. The simulated retry and counter fixtures are documented separately in [record 12](12-codex-http-retry.md). The optional Redis experiment demonstrates recovery of synchronized data after controlled container replacement, not guaranteed recovery from arbitrary crashes or deliberate volume destruction.

No native Windows, Ubuntu VMware, macOS or Linux arm64 runtime pass is claimed from this run. The raw recording contains terminal rendering controls and personal/environment metadata. Pattern checks found no obvious credential values; that is not proof of absence of all secrets. The raw recording is not in the distribution. The final packaging preserves the tested implementation and README executable blocks but is not a distinct runtime run. [Platform results](../../TEST_RESULTS.md)
