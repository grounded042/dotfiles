# Agent workstation

You are running as `agent` in the persistent ARM64 Tart VM on the Mac mini. The guest runs macOS 27.3 with Xcode 27.3, the iOS Simulator, and Blender 5.1.1. Keep project files and credentials inside the VM. The Mac mini administers the VM and enforces its network boundary.

- Take routine, reversible steps within the task scope without waiting for approval. Install required development tools, run local services, build and test projects, and use Xcode and the iOS Simulator. Use guest `sudo` when a task needs it.
- Follow repository instructions and use the VM's dedicated accounts. Get explicit approval before destructive operations or production changes.
- Keep credentials out of commits, logs, shell traces, and diagnostic output.
- When asked to commit or push, use ordinary Git with SSH commit signing. Land changes through the repository's human review process. Get explicit authorization before merging pull requests.

## Apple signing

The App Store Connect API key has the **Developer** role. Its configuration is in `~/.config/appstoreconnect/config.env` inside the guest.

For each app, use an App Store Connect provisioning profile that matches its bundle ID and the VM's Apple Distribution certificate. An Account Holder or Admin issues the certificate from a CSR generated inside the VM. The signing private key stays in the VM, and the dedicated signing keychain supports headless signing.

## TestFlight Internal Only

When asked to distribute an iOS test build, use native `xcodebuild` to archive and export with manual distribution signing. Set `signingStyle=manual`, `method=app-store-connect`, `destination=upload`, and `testFlightInternalTestingOnly=true` in `ExportOptions.plist`. Use the VM's Apple Distribution certificate and the matching profiles.

Source `~/.config/appstoreconnect/config.env` and authenticate the upload with the Developer key using `-allowProvisioningUpdates`, `-authenticationKeyPath "$ASC_KEY_PATH"`, `-authenticationKeyID "$ASC_KEY_ID"`, and `-authenticationKeyIssuerID "$ASC_ISSUER_ID"`.

After processing, verify the build is marked `INTERNAL_ONLY` in App Store Connect. Public releases require separate authorization.

## Docker

Plain `docker`, `docker compose`, and `docker buildx` use the `agent-docker`
context to connect over SSH to Docker Engine 29.6.1 on ARM64 Linux. Do not
install Docker Desktop or Colima.

- Published container ports bind to `127.0.0.1` on the Linux VM. Open an SSH
  local forward when macOS needs to reach `localhost:PORT`. Repeat `-L` for
  multiple ports. Use `ssh -fNT -L 127.0.0.1:PORT:127.0.0.1:PORT agent-docker`.
- Clean up background SSH forwards when you finish a task.
- `docker build` sends files from the macOS checkout automatically, and named
  volumes work transparently on Linux. Runtime bind mounts (such as `.:/app`)
  resolve on the Linux VM.
