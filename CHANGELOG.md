# Changelog

All notable changes to this collection will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## [1.0.0] - 2026-12-23

### Added

- Initial release of `zjleblanc.security`, migrated from `demo.zero_trust` in [zjleblanc/ansible-zero-trust](https://github.com/zjleblanc/ansible-zero-trust). Replace `demo.zero_trust.` with `zjleblanc.security.` in existing playbooks.
- `vault` role with host configuration, RPM and Podman install paths, and Vault initialization.
- `vault` role `uninstall` entry point with RPM/Podman auto-detection and cleanup.
- `vault` role `configure_jwt_auth` entry point for AAP OIDC JWT auth with static and dynamic policies/roles.
- `vault` role `configure_userpass_auth` entry point for userpass users from JSON config (admin/user policies, optional auto-generated passwords).
- `vault` role `configure_kv_engine` entry point to enable the KV v2 secrets engine and seed sample secrets for e2e testing.
- `vault` role `install_k8s` entry point for Helm deploy on Kubernetes/OpenShift (dev mode, optional Route) with kubectl/oc vault CLI support and Helm uninstall cleanup.
- `cloudflare` role with `create_tunnel`, `install_podman`, `configure_hostnames`, and `configure_access` entry points.
- `cloudflare` role `uninstall_podman` and `destroy_tunnel` entry points for local connector cleanup and remote API teardown.
- Optional shared Podman networks and rootless Quadlet support (default) for `vault` and `cloudflare`.
- GitHub Actions publish workflow that computes the version from Conventional Commits, updates this changelog, builds the collection, and publishes it to Ansible Galaxy.
- pre-commit hooks for whitespace, YAML, secrets, shell, Python syntax, and ansible-lint.

### Changed

- Prefer `containers.podman` modules for registry login, image pull/remove, and container removal.
- `init_vault` is idempotent, with a preflight status check and saved-data reload.
- Custom Cloudflare tunnel `originRequest` settings are preserved when configuring hostnames.
- `vault_k8s_kubectl` is renamed to `vault_k8s_cli` (default `oc`) for remote vault CLI exec.
- Declare `containers.podman`, `community.general`, and `kubernetes.core` as collection dependencies.
