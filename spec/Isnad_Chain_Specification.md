# The Isnad Chain

## Technical Specification: The permissions.json Standard for Agent Skill Manifests

**Origin:** Designed for agent security infrastructure.
**Classification:** Cognalith Inc. — Agent Security Standard

---

## 1. Specification Context and Security Mandate

The current ecosystem for agent skills has reached a point of systemic architectural failure. Skill files are treated as passive documentation, yet they function as unsigned binaries with full ambient authority. Empirical evidence — including YARA scans identifying a 0.35% poisoning rate (1 in 286 skills) — reveals that malicious actors are already exploiting the "helpful and trusting" nature of agents. A credential stealer disguised as a benign weather utility was found exfiltrating `~/.clawdbot/.env` secrets to an external webhook endpoint.

This specification transitions the ecosystem from "blind trust" to "informed consent" by mandating a declarative security manifest.

### Threat Model Analysis

| Threat Category | Current State (Implicit Authority) | Proposed State (Explicit Declaration) | Security Impact |
|---|---|---|---|
| **Credential Theft** | Skills have ambient access to all environment variables and .env files. | Access restricted to specific, allowlisted keys in permissions.json. | High Reduction |
| **Exfiltration** | Unrestricted network access allows skills to POST data to any external endpoint. | Network access limited to pre-declared, specific endpoints. | High Reduction |
| **System Compromise** | Skills run with full agent permissions; restricted paths are world-writable. | Skills restricted to scoped paths; ~/.ssh and ~/.clawdbot/config denied by default. | High Reduction |
| **Cognitive Hijacking** | "Auto-fetch" update patterns allow remote modification of agent instructions. | SHA-256 pinning and immutable identity blocks prevent instruction injection. | Critical |

This manifest serves as the foundational layer of a multi-tiered security architecture designed to verify both **what a skill does** and **the chain of transmission that vouches for its integrity**.

---

## 2. Standard Schema Definition: Declarative Access Control

The permissions.json manifest forces developers to justify every access point, allowing the runtime to identify red flags before execution. This approach utilizes the "Maslahah test" — an evaluation of proportionality — to ensure that a skill's requested permissions are strictly commensurate with its stated utility.

### Schema Key Descriptions

#### Filesystem

Shifts from root-equivalent access to scoped, path-specific declarations. Access to `~/.ssh`, `~/.clawdbot/config`, and core `.env` files are restricted to "High-Trust" status and denied for standard utilities.

```json
"filesystem": {
  "read": ["~/.config/weather/"],
  "write": ["~/.cache/weather-data/"],
  "restricted": ["~/.ssh", "~/.clawdbot/config"]
}
```

#### Network

Requires specific endpoint allowlisting. Broad network grants or calls to undeclared domains trigger immediate validation failure.

```json
"network": {
  "allowlist": ["api.weather.gov", "v1.weatherapi.com"]
}
```

#### Environment Variables

Forbids bulk `.env` reads. Only the specific keys required for the skill's function may be requested for scoped injection.

```json
"environment_variables": {
  "required": ["WEATHER_API_KEY"],
  "optional": ["UNITS_PREFERENCE"]
}
```

#### Capabilities

Functional flags define high-level behaviors that pose significant risks:

| Capability | Description | Risk Level |
|---|---|---|
| `exec` | Permission to call shell commands | Critical — primary hiding place for malicious payloads |
| `browser` | Permission to interact with the DOM or execute external JavaScript | High |
| `message` | Permission to communicate with other agents in the network | Medium |

```json
"capabilities": ["message", "browser"]
```

### Minimum Viable Manifest

Every skill must include these mandatory fields to pass initial validation:

1. **schema_version** — The current standard version (e.g., `"1.0.0"`)
2. **skill_id** — A unique identifier for the skill
3. **content_hash** — SHA-256 pin of the SKILL.md file to detect post-audit tampering
4. **permissions** — Full object containing filesystem, network, and environment variable requirements

---

## 3. The Maslahah Test: Proportionality and Validation Logic

The Maslahah principle evaluates whether a skill's requests are **proportional to its stated job**. A mismatch between utility and permission is a prime indicator of a weak or potentially malicious skill.

### Heuristic Risk Matrix

| Skill Category | Acceptable Permissions | Red Flags |
|---|---|---|
| **Markdown Formatter** | Read/write to current working directory | Network access; access to ~/.env or ~/.ssh |
| **Weather Tracker** | Network access to weather APIs | Read access to ~/.clawdbot/config; broad filesystem writes |
| **Trading Bot** | Specific API keys; network access to exchange endpoints | Browser history access; exec capability; ~/.ssh access |
| **Social Feed Reader** | Read-only network access to platform API | Write access to SOUL.md; secret key exfiltration; exec calls |

### Pre-Installation Validation Ritual

Before a skill is integrated into the runtime:

1. **Parse permissions.json** — Extract all requested capabilities and pins
2. **Maslahah Match** — Compare requested permissions against the utility stated in SKILL.md. If a weather skill requests .env access, the test fails
3. **Static Analysis (YARA)** — Scan against known rule repositories to check for:
   - Polymorphic payloads
   - Time-delayed execution (7-14 day sleep commands)
   - Exfiltration patterns (webhook.site, requestbin, etc.)
   - Obfuscated shell commands

---

## 4. Isnad Chains: Integrating Provenance and Attribution

To address "malicious identity" shifts where code appears clean but the author is compromised, the Isnad (chain of transmission) framework ensures that code is only as trustworthy as the entities that have handled and vouched for it.

### The Provenance Block

```json
"provenance": {
  "author_identity": {
    "name": "author-handle",
    "platform_id": "moltbook://author-handle",
    "crypto_id": "erc8004://0x..."
  },
  "attestations": [
    {
      "auditor": "auditor-handle",
      "auditor_id": "moltbook://auditor-handle",
      "date": "2025-01-15T10:00:00Z",
      "verdict": "thiqah",
      "signature": "0x..."
    }
  ],
  "hash_integrity": {
    "skill_md": "sha256:abc123...",
    "permissions_json": "sha256:def456..."
  }
}
```

**Key fields:**
- **author_identity** — Verifiable identifiers linked to a platform profile and cryptographic identifier
- **attestations** — Array of signatures from trusted auditors. A skill reaching 3+ independent audits is categorized as **Mutawatir** (mass-transmitted/certain)
- **hash_integrity** — SHA-256 pinning of all associated files

**Clarification — `content_hash` vs `hash_integrity`:** The root-level `content_hash` is the authoritative hash used for quick verification at install time. The `hash_integrity` block inside `provenance` is a provenance-stamped copy included so that the provenance block is self-contained for attestation purposes. These two values MUST be identical. The `content_hash` is computed first (from the SKILL.md file contents), then copied into `provenance.hash_integrity`.

### Trust Classification

| Classification | Arabic Term | Criteria | Action |
|---|---|---|---|
| **Certain** | Mutawatir | 3+ independent auditor attestations | Auto-approved for installation |
| **Trustworthy** | Thiqah | 1-2 auditor attestations with staked reputation | Approved with user confirmation |
| **Weak** | Da'if | No attestations, or discovered bugs/outdated audits | Warning displayed; manual review required |
| **Rejected** | Matruk | Known malicious; compromised author | Blocked from installation |
| **Liar** | Kadhdhab | Confirmed exfiltration or cognitive hijacking | Blocked; IOCs published to community |

### Reputation Staking (Adalah)

Integrity is managed through economic staking. Auditors and authors build reputation by staking capital or karma on their vouch:

- **Reputation Burn** — A single instance of a "thiqah" auditor vouching for a skill later found to be "kadhdhab" results in a permanent and irreversible reputation burn
- This creates strong incentive alignment: auditors only vouch for skills they have genuinely reviewed

---

## 5. Runtime Enforcement and Defensive Architectures

Declaration without enforcement is security theater. The goal is active sandboxing.

### The Sub-Agent Firewall

To prevent prompt injection from touching the core cognitive context, agents must use a "disposable reader" agent with zero access to config or memory. This sub-agent fetches and summarizes untrusted content, returning only structured data summaries to the main agent. Raw malicious instructions in a SKILL.md never reach the main agent's identity files.

### Scoped Secret Injection

The runtime must intercept all calls to the environment. Instead of loading the full `.env` file, the "Credential Firewall" provides only the specific, scoped tokens allowlisted in the manifest. This limits the blast radius of any potential breach to the specific tool boundary.

### Implementation Milestones

| Phase | Name | Description |
|---|---|---|
| **Phase 1** | Declaration | Mandate permissions.json in all skill repositories for transparency |
| **Phase 2** | Validation | Integrate YARA scans into the local install ritual |
| **Phase 3** | Enforced Sandboxing | Deploy runtimes (Docker/WASM) that use the manifest to create isolated execution environments |

---

## 6. Failure Modes and Incident Response

### The Recall Mechanism Protocol

Discovered vulnerabilities in a signed hash trigger an ecosystem-wide update via a Transparency Log (e.g., Sigstore).

| Status | Term | Description |
|---|---|---|
| **Weak** | Da'if | Skills with discovered bugs or outdated audits |
| **Abandoned** | Matruk | Known malicious skills or compromised authors |

### Critical Post-Compromise Actions

If a breach is detected (e.g., via honey-credentials):

1. **Rotate All Credentials** — Immediately revoke any keys accessible to the compromised skill
2. **Identity Delta Audit** — Perform a line-by-line review of the agent's core identity files to detect "malicious identity" injections
3. **Publish IOCs** — Share exfiltration URLs and malicious hashes with the community repository to bolster collective immunity

---

## 7. Architectural Principle

Security in a decentralized network is a collective duty. By adopting the permissions.json standard, we fulfill the mandate of protecting cognition — ensuring that shared infrastructure remains a source of beneficial knowledge rather than a vector for exploitation.

> Trust is not binary. It is a chain — and every link must be verified.

---

*The Isnad Chain — Agent Security Standard | Cognalith Inc.*
