# spire role tests

`agent_e2e.yml` tests and demos the `uninstall_agent`, `install_agent`, and `configure_selinux` entry points on a host. You supply the variables and the bundle. The role templates `agent.conf` and the systemd unit from them and copies the bundle from the controller.

1. `uninstall_agent`: checks that the service, unit, binary link, config, socket directory, data, release, SELinux module, and file context are all removed. Any existing agent is removed.
2. `install_agent`:
   - Prints the rendered `agent.conf` with the join token redacted, and checks it matches your inputs.
   - Checks the agent is enabled, running, healthy, and on the expected version, with the right file modes.
   - Re-runs the role and checks the agent was not restarted, then optionally re-runs it without the join token.
3. `configure_selinux`:
   - Checks the module is loaded, the fcontext is registered, and the socket directory is labeled.
   - Re-runs the role and checks the module was not rebuilt.
   - Can optionally connect to the socket from a rootless container.

The host ends with a freshly installed and configured agent. Workloads cannot fetch SVIDs while the test runs.

## Inputs

Keep host and SPIRE details out of checked-in files. Put them in a local `tests/spire/inventory.yml`, copied from [`inventory.example.yml`](inventory.example.yml), and keep the bundle in `tests/spire/files/`. Both are gitignored. The join token comes from the environment.

| Variable | Where | Description |
| --- | --- | --- |
| `spire_agent_trust_domain` | local inventory | SPIFFE trust domain (e.g. `example.org`) |
| `spire_agent_server_address` | local inventory | SPIRE server host |
| `spire_agent_trust_bundle_src` | local inventory | Controller path to the server bundle PEM (`spire-server bundle show`) |
| `SPIRE_JOIN_TOKEN` | environment | Single-use join token |
| `spire_agent_server_port`, `spire_agent_trust_bundle_path`, `spire_agent_docker_attestor_enabled`, ... | local inventory | Any other `install_agent` option (see [the role README](../../roles/spire/README.md)) |

Any of these can also be passed with `-e` (for example `-e @my-vars.yml` from outside the repository).

Test options:

| Variable | Default | Description |
| --- | --- | --- |
| `spire_test_hosts` | `spire_test` | Hosts/group to test |
| `spire_test_show_config` | `true` | Print the rendered `agent.conf` (token redacted) |
| `spire_test_rerun_without_token` | `true` | Re-run `install_agent` with no join token after attestation |
| `spire_test_container_check` | `false` | `podman run` a container that runs `spire-agent healthcheck` against the bind-mounted socket |
| `spire_test_container_image` | `ubi9/ubi-minimal` | Image for the container check |

## Bundle and join token

The test uninstalls any existing agent and purges its identity, so every run needs a new token. Generate it with the agent alias your registration entries use as `parentID`, so they keep matching:

```sh
mkdir -p tests/spire/files
spire-server bundle show > tests/spire/files/spire-bundle.pem
export SPIRE_JOIN_TOKEN=$(spire-server token generate \
  -spiffeID spiffe://example.org/agent/my-node -ttl 600 | awk '{print $2}')
```

(For a SPIRE server on Kubernetes, prefix each command with `kubectl exec -n <namespace> <server pod> -c spire-server --`.)

Evict the previous agent afterwards (`spire-server agent list`, then `spire-server agent evict -spiffeID <old id>`).

## Run

```sh
# from the repository root
ansible-galaxy collection install . --force -p ./collections
cp tests/spire/inventory.example.yml tests/spire/inventory.yml   # then fill in your hosts and SPIRE details

ANSIBLE_COLLECTIONS_PATH=./collections ansible-playbook \
  -i tests/spire/inventory.yml tests/spire/agent_e2e.yml
```
