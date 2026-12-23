# zjleblanc.security.spire

Install and configure the [SPIRE](https://spiffe.io/docs/latest/spire-about/) agent on Linux hosts, and retrieve SPIFFE SVIDs (JWT or X.509) from the Workload API during playbook runs. Built around containerized AAP: the agent runs on the execution node, and job execution environments (EEs) reach it through a bind-mounted socket.

Invoke with `include_role` and `tasks_from` — do not call the role without selecting an entry point.

```yaml
- name: Install SPIRE agent
  ansible.builtin.include_role:
    name: zjleblanc.security.spire
    tasks_from: install_agent
```

Typical agent host setup sequence:

1. `install_agent` — download the SPIRE release, write `agent.conf` and the bootstrap bundle, run `spire-agent` under systemd, wait for it to report healthy
2. `configure_selinux` — label the socket directory and load a policy module so containers (`container_t`) can connect to the agent (needed for AAP EEs on SELinux-enforcing hosts)

Registration (run where the SPIRE server's backend is reachable, e.g. `localhost` with cluster credentials):

1. `create_entry` — create or update registration entries (Kubernetes `ClusterStaticEntry` via spire-controller-manager)

Workload (playbook) sequence:

1. `fetch_svid` — fetch a JWT-SVID (default) or X.509-SVID and set facts for later tasks

Uninstall with `uninstall_agent`.

New operations (e.g. deleting entries or installing a server) should be added as new entry points: a task file in `tasks/`, its options in `meta/argument_specs.yml`, and defaults in their own file under `defaults/main/`.

## Requirements

- Ansible 2.14+
- Agent host: EL 8 or EL 9 with systemd, x86_64 or aarch64, outbound access to the SPIRE server (and to GitHub releases unless `spire_agent_download_url` points elsewhere)
- A SPIRE server, its trust domain, a join token (`spire-server token generate`), and its bootstrap bundle (`spire-server bundle show`)
- For `configure_selinux`: `community.general` collection (installs `policycoreutils-python-utils` and `checkpolicy` on the host)
- For `create_entry` (`k8s` backend): `kubernetes.core` collection, the `kubernetes` Python library, and credentials allowed to manage `clusterstaticentries.spire.spiffe.io`; SPIRE server deployed with spire-controller-manager
- For `fetch_svid`: the `spire-agent` binary and the agent socket on the host running the task (inside the EE for AAP — see [AAP execution environments](#aap-execution-environments))

## Role Variables

Defaults live in `defaults/main/` (split by concern). Entry-point requirements are defined in `meta/argument_specs.yml`. The spec checks presence, types, `choices`, and required keys on each `spire_entries` item. Conditional requirements (e.g. audience only for `jwt`), non-empty values, and formats (`spiffe://` IDs, `<type>:<value>` selectors, trust domain, port range) are checked with `assert` at the start of each entry point.

### Shared defaults

| Variable | Default | Description |
| --- | --- | --- |
| `spire_version` | `"1.16.1"` | SPIRE release to install |
| `spire_agent_socket_path` | `/run/spire/sockets/agent.sock` | Workload API socket path |
| `spire_agent_bin` | `/usr/local/bin/spire-agent` | Symlink to the installed binary |
| `spire_no_log` | `true` | Suppress sensitive task output (join token, JWT) |

### Agent defaults

| Variable | Default | Description |
| --- | --- | --- |
| `spire_install_dir` | `/opt` | Release is extracted to `{{ spire_install_dir }}/spire-{{ spire_version }}` |
| `spire_agent_arch` | derived | `amd64` / `arm64` from `ansible_facts.architecture` |
| `spire_agent_download_url` | GitHub release | `spire-<version>-linux-<arch>-musl.tar.gz` |
| `spire_agent_download_checksum` | release sha256sum file | Passed to `get_url` |
| `spire_agent_service_name` | `spire-agent` | systemd unit name |
| `spire_agent_config_dir` | `/etc/spire` | Config and bootstrap bundle directory |
| `spire_agent_config_path` | `/etc/spire/agent.conf` | Agent config (mode `0600`; may contain the join token) |
| `spire_agent_data_dir` | `/var/lib/spire/agent` | Agent data and disk KeyManager directory |
| `spire_agent_log_level` | `INFO` | `DEBUG` logs the selectors attested for each workload |
| `spire_agent_server_port` | `8081` | SPIRE server port |
| `spire_agent_trust_bundle_path` | `/etc/spire/bootstrap.crt` | Where the bootstrap bundle is written |
| `spire_agent_trust_bundle_url` | `""` | Fetch the bootstrap bundle from a URL instead |
| `spire_agent_insecure_bootstrap` | `false` | Skip server verification on first attestation (testing only) |
| `spire_agent_join_token` | `""` | Single-use join token |
| `spire_agent_unix_attestor_enabled` | `true` | `unix` WorkloadAttestor |
| `spire_agent_unix_discover_workload_path` | `false` | Enables `unix:path` / `unix:sha256` selectors |
| `spire_agent_docker_attestor_enabled` | `false` | `docker` WorkloadAttestor |
| `spire_agent_docker_use_rootless_podman` | `true` | Point the docker attestor at rootless Podman |
| `spire_agent_plugins_extra` | `""` | Raw HCL appended inside the `plugins {}` block |
| `spire_agent_uninstall_purge` | `true` | `uninstall_agent` also removes agent data and the release |

### SELinux defaults

| Variable | Default | Description |
| --- | --- | --- |
| `spire_selinux_module_name` | `spire-ee-connect` | Policy module name |
| `spire_selinux_module_dir` | `/usr/share/spire/selinux` | Module source / build directory |
| `spire_selinux_socket_fcontext_type` | `container_file_t` | Type applied to the socket directory |
| `spire_selinux_client_type` | `container_t` | Domain allowed to connect |
| `spire_selinux_agent_type` | `unconfined_service_t` | Domain the agent service runs in |

### Entry defaults

| Variable | Default | Description |
| --- | --- | --- |
| `spire_entry_backend` | `k8s` | Where entries are stored (`k8s` only for now) |
| `spire_k8s_class_name` | `spire-spire` | spire-controller-manager `className` (chart default `<namespace>-<release>`) |
| `spire_k8s_entry_api_version` | `spire.spiffe.io/v1alpha1` | `ClusterStaticEntry` API version |
| `spire_k8s_kubeconfig` | — | Optional kubeconfig path for `kubernetes.core` modules |

### SVID defaults

| Variable | Default | Description |
| --- | --- | --- |
| `spire_svid_type` | `jwt` | `jwt` or `x509` |
| `spire_svid_cli` | `spire-agent` | Binary used to call the Workload API (resolved on `PATH`) |
| `spire_svid_timeout` | `5s` | Workload API call timeout |
| `spire_svid_x509_dir` | `/tmp/spire-svid` | Output directory for X.509 SVID files (mode `0700`) |

Variables without defaults (set in inventory/playbook):

- `spire_agent_trust_domain` (required for `install_agent`; bare domain such as `example.org`)
- `spire_agent_server_address` (required for `install_agent`)
- `spire_entries` (required for `create_entry`; non-empty list, see below)
- `spire_svid_jwt_audience` (required for `fetch_svid` when `spire_svid_type` is `jwt`; single audience such as `urn:vault`)
- `spire_svid_jwt_spiffe_id` (optional for `fetch_svid`; `spiffe://` URI to request when the workload matches several entries)
- `spire_agent_trust_bundle_src` or `spire_agent_trust_bundle_content` (one is required for `install_agent` unless `spire_agent_trust_bundle_url` or `spire_agent_insecure_bootstrap` is set)

---

## Entry points

### `install_agent`

Downloads and verifies the SPIRE release, links `spire-agent` into `spire_agent_bin`, writes the bootstrap bundle and `agent.conf` (join_token node attestor, disk KeyManager, `unix` and optional `docker` workload attestors), installs a systemd unit, and waits for `spire-agent healthcheck` to pass. The service is restarted only when the binary, bundle, config, or unit changes.

When the socket lives under `/run`, the unit uses `RuntimeDirectory=` with `RuntimeDirectoryPreserve=yes`, so the socket directory is recreated at boot and survives agent restarts (bind mounts held by long-running containers stay valid).

The join token is single-use. `install_agent` writes it into `agent.conf` only while attesting, then strips it after `agent-data.json` is present so a later restart cannot retry a spent token. Once the agent has attested, later runs can omit `spire_agent_join_token` (and any still-provided token is ignored).

```yaml
- name: Install SPIRE agent
  ansible.builtin.include_role:
    name: zjleblanc.security.spire
    tasks_from: install_agent
  vars:
    spire_agent_trust_domain: example.org
    spire_agent_server_address: spire.example.org
    spire_agent_join_token: "{{ spire_join_token }}"
    spire_agent_trust_bundle_src: "{{ playbook_dir }}/files/spire-bundle.pem"
```

To get container selectors (`docker:image_id`, `docker:label`, `docker:env`) for rootless-Podman workloads such as containerized AAP EEs:

```yaml
    spire_agent_docker_attestor_enabled: true
```

> `docker:label` is unauthenticated metadata — anyone who can build an image can set it. Use `docker:image_id` against a registry repository you control (ideally with signature enforcement in `/etc/containers/policy.json`), and separate trust tiers by execution node (`parentID`).

### `configure_selinux`

On SELinux-enforcing hosts, an EE connecting to the host socket fails with `connect: permission denied` even when the socket is `srwxrwxrwx`. This entry point:

1. Adds a persistent file context (`container_file_t`) for the socket directory and runs `restorecon`
2. Compiles and loads a minimal policy module allowing `container_t` to `connectto` the agent's `unconfined_service_t` `unix_stream_socket`

It is a no-op (with a message) when SELinux is disabled. The module is rebuilt only when its source changes or it is not loaded.

```yaml
- name: Allow EEs to reach the SPIRE agent
  ansible.builtin.include_role:
    name: zjleblanc.security.spire
    tasks_from: configure_selinux
```

### `create_entry`

Creates or updates registration entries. Each `spire_entries` item is rendered to a spire-controller-manager `ClusterStaticEntry` and applied with `kubernetes.core.k8s`. Entries are validated first (name, `spiffe://` IDs, at least one selector). `spire_entry_backend` selects the implementation (`create_entry_<backend>.yml`), so a `spire-server` CLI backend can be added without changing callers.

| Item key | Required | Description |
| --- | --- | --- |
| `name` | yes | Resource name |
| `spiffe_id` | yes | Workload SPIFFE ID |
| `parent_id` | yes | SPIFFE ID of the agent the entry is scoped to |
| `selectors` | yes | Selectors that must **all** match |
| `class_name` | no | Overrides `spire_k8s_class_name` |
| `spec_extra` | no | Extra `ClusterStaticEntry` spec fields in camelCase (`jwtSVIDTTL`, `x509SVIDTTL`, `dnsNames`, `hint`, `federatesWith`, ...) |

```yaml
- name: Register AAP execution node workload
  hosts: localhost
  gather_facts: false
  tasks:
    - name: Create SPIRE entry
      ansible.builtin.include_role:
        name: zjleblanc.security.spire
        tasks_from: create_entry
      vars:
        spire_entries:
          - name: ansible-exec-node
            parent_id: spiffe://example.org/agent/ansible-exec-node
            spiffe_id: spiffe://example.org/workload/ansible
            selectors:
              - unix:uid:1000
              - docker:image_id:quay.io/example/ee-default:latest
              - docker:label:ansible-execution-environment:true
```

With join-token attestation the agent's SPIFFE ID is `spiffe://<trust domain>/spire/agent/join_token/<token>` unless the token was generated with `spire-server token generate -spiffeID <id>`. Use that alias ID as `parent_id` so entries survive agent re-attestation.

### `fetch_svid`

Runs **without** `become`: the agent attests the calling process, so selectors (e.g. `unix:uid`) must match the user running the task. Checks that the socket exists, then calls `spire-agent api fetch`.

- `jwt` (default): requires `spire_svid_jwt_audience` (a single string). Sets `spire_jwt_svid` (the token) and `spire_svid_spiffe_id`. The token is never printed; only the SPIFFE ID and token length are reported.
- `x509`: writes `svid.0.pem`, `svid.0.key`, and `bundle.0.pem` to `spire_svid_x509_dir`. Sets `spire_svid_spiffe_id`, `spire_x509_svid_cert_path`, `spire_x509_svid_key_path`, and `spire_x509_svid_bundle_path`.

On failure, the agent's error is surfaced with hints: `connect: permission denied` → run `configure_selinux` on the agent host; `no identity issued` → no registration entry matches the workload's selectors.

```yaml
- name: Fetch a JWT-SVID for Vault
  hosts: localhost
  gather_facts: false
  tasks:
    - name: Fetch SVID
      ansible.builtin.include_role:
        name: zjleblanc.security.spire
        tasks_from: fetch_svid
      vars:
        spire_svid_jwt_audience: urn:vault

    - name: Log in to Vault with the SVID
      ansible.builtin.uri:
        url: "{{ vault_addr }}/v1/auth/jwt/login"
        method: POST
        body_format: json
        body:
          role: aap-playbook
          jwt: "{{ spire_jwt_svid }}"
      no_log: true
      register: vault_login
```

JWT-SVIDs carry only standard claims (`sub` = SPIFFE ID, `aud`, `iss`, `exp`, `iat`). To pass environment/team context to Vault, encode it in the SPIFFE ID path (e.g. `spiffe://example.org/aap/prod/netops`) and match with `bound_claims` glob patterns.

### `uninstall_agent`

Stops and disables the service; removes the unit, binary link, config directory, and socket directory; with `spire_agent_uninstall_purge` (default) also removes agent data and the extracted release. On SELinux hosts, removes the policy module and file context. Set `spire_version` to the installed version so the right release directory is removed.

```yaml
- name: Uninstall SPIRE agent
  ansible.builtin.include_role:
    name: zjleblanc.security.spire
    tasks_from: uninstall_agent
```

---

## AAP execution environments

For `fetch_svid` to run inside an AAP job:

1. **Expose the socket** — in **Settings → Job Settings → Paths to expose to isolated jobs**, add:

   ```text
   /run/spire/sockets:/run/spire/sockets:ro
   ```

   Use `:ro`, not `:O` — overlay mounts do not pass Unix domain sockets through. With containerized AAP, receptor launches EEs through the host Podman socket, so the path is resolved on the host and receptor itself usually does not need the mount.

2. **Provide the binary** — bake `spire-agent` into the EE (recommended):

   ```yaml
   additional_build_steps:
     append_final:
       - ARG SPIRE_VER=1.16.1
       - >-
         RUN curl -sSL "https://github.com/spiffe/spire/releases/download/v${SPIRE_VER}/spire-${SPIRE_VER}-linux-amd64-musl.tar.gz"
         | tar -xz -C /tmp
         && mv /tmp/spire-${SPIRE_VER}/bin/spire-agent /usr/local/bin/spire-agent
         && rm -rf /tmp/spire-${SPIRE_VER}
   ```

   For quick testing, the static binary can be bind-mounted instead (use the resolved path, not the symlink): `/opt/spire-1.16.1/bin/spire-agent:/usr/local/bin/spire-agent:ro`.

3. **Run `configure_selinux`** on the execution node.

4. **Match the right UID** — rootless EEs typically connect as the AAP service user's host UID (e.g. `unix:uid:1000`), not a subuid-mapped ID. If you get `no identity issued`, set `spire_agent_log_level: DEBUG` and check `journalctl -u spire-agent` for the attested selectors.
