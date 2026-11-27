---
name: wsl-node-toolchain
description: "In WSL, use the Linux node/npm from nvm, not the Windows npm; a TLS-intercepting VPN breaks Node installs"
metadata:
  type: project
---

Neovim and its tools run inside WSL Debian. Two problems can stop Mason and npm installs:

1. **Wrong npm:** if no Linux npm exists, `npm` resolves to the Windows npm under `/mnt/c/...`. It fails, or it gives `ETARGET: No matching version found`.
2. **TLS interception:** a corporate VPN can send WSL traffic through a proxy that replaces TLS certificates. Node uses its own CA list, so it fails with `SELF_SIGNED_CERT_IN_CHAIN`. `curl` works because it uses `/etc/ssl/certs`.

**How to apply:**
- Make sure that `which npm` shows the nvm path, not `/mnt/c/...`. If not, open a new shell after nvm loads.
- For the certificate problem, the quick fix is to disconnect the VPN during the install. The durable fix: add the corporate root CA to `/usr/local/share/ca-certificates/`, run `update-ca-certificates`, and set `NODE_EXTRA_CA_CERTS=/etc/ssl/certs/ca-certificates.crt` (`zsh/.zshrc` sets it).
- To get the proxy CA, run `openssl s_client -connect registry.npmjs.org:443 -showcerts` while the VPN is on.
