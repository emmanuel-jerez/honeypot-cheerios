# 0002. Local models only for AI features

- Status: Accepted. Proposed by Emmanuel, confirmed by Oscar (recorded 2026-11-18)
- Date: 2026-11-10

## Context

Several projects use AI: alert triage notes, finding explanations, and a helpdesk agent that can reset passwords and change groups. The lab imitates a clinic, and healthcare employers ask whether patient data reaches outside AI services. Self-hosted model servers are also a growing attack surface. Ollama, the most common one, has no authentication by default. 2026 internet scans found thousands to hundreds of thousands of exposed servers, depending on method. CVE-2026-7482 ("Bleeding Llama") let anyone who could reach an Ollama server read its process memory without logging in, and it was fixed in version 0.17.1 on February 25, 2026.

## Options considered

- **Local open-weight models in the lab.** Data stays in the lab. The model server becomes a real asset to secure, scan, log, and attack. Costs: needs a GPU for useful speed, and local models make malformed tool calls more often than frontier cloud models, so the agent needs retries and validation.
- **Cloud model APIs.** Stronger models and no hardware. Rejected: lab data leaves the lab, and there is no model server to defend.
- **Both, with cloud as a fallback.** Rejected for now: it weakens the data-stays-local story and doubles the setup.

## Decision

Every AI feature runs on an open-weight model hosted in the lab, never a cloud API. The server sits on its own network, behind an authenticating proxy, from the first day. Model files come from known publishers and are recorded with their SHA-256 hashes; pickle-format weights are avoided.

Which server (Ollama, llama.cpp, vLLM, or another) and which model are chosen in Week 2, after testing two or three models on our own tool-calling tasks. Record that choice as its own decision.

## Trade-offs

The quality ceiling is lower than cloud models, and the GPU is a hardware dependency. In exchange, the project shows how to run AI without sending data out, and how to defend the server that does it.

## Revisit when

The workstation has no usable GPU, or local models can't drive the helpdesk agent reliably even with retries.

## Sources

- [LeakIX: exposed Ollama servers, February 2026](https://blog.leakix.net/2026/02/ollama-exposed/)
- [Cloud Security Alliance: exposed self-hosted AI infrastructure](https://labs.cloudsecurityalliance.org/research/csa-research-note-exposed-ai-infrastructure-selfhosted-secur/)
- [Indusface: CVE-2026-7482](https://www.indusface.com/blog/cve-2026-7482-bleeding-llama-vulnerability/)
- [Virtualization Howto: Ollama with a GPU on Proxmox](https://www.virtualizationhowto.com/2025/05/run-ollama-with-nvidia-gpu-in-proxmox-vms-and-lxc-containers/)
