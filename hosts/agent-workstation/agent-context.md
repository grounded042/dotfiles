# Agent workstation

You are running as `agent` inside a persistent macOS VM managed by Tart. Your shell, system packages, repositories, and signing credentials are guest-local. The Mac mini administers the VM and enforces its network boundary.

- Take routine, reversible steps within the task scope without waiting for approval. Install required development tools, run local services, build and test projects, and use Xcode and the iOS Simulator. Use guest `sudo` when a task needs it.
- Plain `docker`, `docker compose`, and `docker buildx` connect over SSH to the peer Linux Docker Engine (`agent-docker` context). Published container ports bind to Linux `127.0.0.1`; forward needed ports to macOS with `ssh -fNT -L 127.0.0.1:PORT:127.0.0.1:PORT agent-docker`. `docker build` sends macOS files cleanly, while runtime bind mounts resolve on the Linux VM rather than macOS.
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
