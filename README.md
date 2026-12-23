# Ansible Collection - zjleblanc.security

Security automation for Ansible, with a focus on zero-trust principles. Reusable roles and patterns for deploying and managing control-plane building blocks such as secrets management, with a layout that can grow as more components are added.

[Galaxy](https://galaxy.ansible.com/ui/repo/published/zjleblanc/security/) | [Changelog](CHANGELOG.md)

> This collection was previously developed as `demo.zero_trust` in [zjleblanc/ansible-zero-trust](https://github.com/zjleblanc/ansible-zero-trust). Replace `demo.zero_trust.` with `zjleblanc.security.` in existing playbooks.

## Installation

```bash
ansible-galaxy collection install zjleblanc.security
```

## Requirements

- ansible-core >= 2.17
- Collections (installed automatically as dependencies): `containers.podman`, `community.general`, `kubernetes.core`

## Contents

### Roles

| Role | Description | Documentation |
| --- | --- | --- |
| [`vault`](roles/vault/) | Install and initialize HashiCorp Vault (RPM, Podman Quadlet, or Kubernetes/OpenShift) via discrete task entry points | [README](roles/vault/README.md) |
| [`cloudflare`](roles/cloudflare/) | Create Cloudflare Tunnels, deploy cloudflared via Podman Quadlet, configure hostnames and Access policies | [README](roles/cloudflare/README.md) |
| [`spire`](roles/spire/) | Install the SPIRE agent on Linux hosts (with SELinux support for AAP execution environments) and fetch JWT/X.509 SVIDs in playbooks | [README](roles/spire/README.md) |

### Playbooks

None packaged in this collection. Example playbooks and inventories that consume these roles live in [zjleblanc/ansible-zero-trust](https://github.com/zjleblanc/ansible-zero-trust/tree/main/playbooks).

## Releasing

Pushes to `main` that change collection content (`galaxy.yml`, `meta/`, `roles/`, ...) trigger `.github/workflows/publish.yml`, which:

1. Computes the next version from [Conventional Commits](https://www.conventionalcommits.org/) with [git-cliff](https://git-cliff.org/) (`feat:` → minor, `feat!:` / `BREAKING CHANGE:` → major, `fix:` and others → patch; `chore:`, `ci:`, `test:`, `style:`, `build:` alone do not release)
2. Builds release notes from the matching `CHANGELOG.md` version section (preferred) or git-cliff — without modifying any source files
3. Stamps `galaxy.yml` only in the build workspace, publishes the collection to Ansible Galaxy using the `MY_GALAXY_TOKEN` repository secret
4. Tags `vX.Y.Z` on the current tip and creates a GitHub release

Anticipate the version in the PR that ships the change: run `./.github/scripts/next-version.sh` (pass pending Conventional Commit subjects if needed) and write notes under `## [X.Y.Z] - YYYY-MM-DD`. Publish never commits or pushes branch updates, so a release does not leave local `main` behind.

Run the workflow manually with `dry_run` to preview the version and release notes.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
