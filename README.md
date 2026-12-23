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
2. Promotes a curated `## [Unreleased]` section in `CHANGELOG.md` (or generates one from commits)
3. Stamps `galaxy.yml`, builds the collection, and publishes it to Ansible Galaxy using the `MY_GALAXY_TOKEN` repository secret
4. Commits the changelog, tags `vX.Y.Z`, and creates a GitHub release

Run the workflow manually with `dry_run` to preview the version and release notes.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
