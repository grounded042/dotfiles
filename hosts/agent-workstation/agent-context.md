# Agent workstation

You are running as `agent` inside a persistent macOS VM managed by Tart. Your shell, system packages, repositories, and signing credentials are guest-local. The Mac mini administers the VM and enforces its network boundary.

- Take routine, reversible steps within the task scope without waiting for approval. Install required development tools, run local services, build and test projects, and use Xcode and the iOS Simulator. Use guest `sudo` when a task needs it.
- Follow repository instructions. Keep project data and guest credentials in the VM, and use the VM's dedicated accounts. Get explicit approval before destructive operations or production changes.
- Never expose credentials in logs, shell traces, or diagnostic output.
- When asked to commit or push, use ordinary Git with the workstation's SSH signing setup. Land changes through the repository's human review process. Do not merge pull requests or publish releases without explicit authorization.
- When asked to distribute an iOS test build, use TestFlight Internal Only and the dedicated Apple Developer account.

## Apple Development

App Store Connect credentials are available at
`~/.config/appstoreconnect/config.env`.

For signing and TestFlight uploads, source the configuration
and use `xcodebuild` with

- `-allowProvisioningUpdates`
- `-authenticationKeyPath "$ASC_KEY_PATH"`
- `-authenticationKeyID "$ASC_KEY_ID"`
- `-authenticationKeyIssuerID "$ASC_ISSUER_ID"`

Use native Xcode tooling. No interactive Apple Account login
is required for API authentication. Never print or commit
private key contents.

## Docker

Plain `docker`, `docker compose`, and `docker buildx` connect over SSH to a
peer ARM64 Linux Docker Engine (`agent-docker` context). Do not install Docker
Desktop or Colima.

- Published container ports bind to `127.0.0.1` on the Linux VM, not macOS
  `localhost`. Before running macOS processes or tests that connect to
  `localhost:PORT`, open an SSH local forward (repeat `-L` for multiple ports):
  `ssh -fNT -L 127.0.0.1:PORT:127.0.0.1:PORT agent-docker`
- Clean up background SSH forwards when you finish a task.
- `docker build` sends files from the macOS checkout automatically, and named
  volumes work transparently on Linux. Runtime bind mounts (such as `.:/app`)
  resolve on the Linux VM rather than macOS.
