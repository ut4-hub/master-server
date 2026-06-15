# ut4-hub/master-server

GitOps deployment of [timiimit's UT4MasterServer](https://github.com/timiimit/UT4MasterServer)
in two environments — `master-prod` (tracks upstream `main`) and `master-dev`
(tracks a branch or release tag). Built from the upstream source, run via the
[`services.ut4MasterServer`](https://github.com/ut4-hub/ut4-install) NixOS module
on Nix-managed boxes.

**This repo is private during early iteration.**

## Layout

```
flake.nix                       inputs: ut4-hub, sops-nix, deploy-rs
modules/
├── prod.nix                    services.ut4MasterServer for production
└── dev.nix                     services.ut4MasterServer for development
hosts/
├── prod.nix                    standalone NixOS config for master-prod
├── prod-hardware-configuration.nix   PLACEHOLDER (replace with real)
├── dev.nix                     standalone NixOS config for master-dev
└── dev-hardware-configuration.nix    PLACEHOLDER
secrets/
├── prod.yaml                   sops-encrypted (mongo password, etc.)
└── dev.yaml                    sops-encrypted
.github/workflows/
├── build-verify.yml            CI: build images from upstream, NO push
├── build-and-push.yml          Manual: push private images to GHCR
└── deploy.yml                  GitOps: deploy-rs on push to main
```

## GitOps flow

1. **Image build (manual):** Trigger `build-and-push.yml` (workflow_dispatch)
   when a new upstream ref deserves a `main` or `dev` tag bump:
   - `ref=master tag=main` → publishes `ghcr.io/ut4-hub/master-server-{api,web}:main`
   - `ref=feature/foo tag=dev` → publishes `…:dev`
2. **Deploy:** Push a commit to `main` of this repo (e.g. bumping the image
   tag in `modules/<env>.nix`, or changing config). `deploy.yml` runs
   `deploy-rs deploy .#master-<env>` against the configured target.
3. **Verify:** `build-verify.yml` runs on every PR/push and asserts the
   upstream still builds cleanly (catches breakage before promoting).

## Local iteration

Build images locally without pushing anywhere:

```bash
git clone https://github.com/timiimit/UT4MasterServer /tmp/ut4ms
cd /tmp/ut4ms
docker compose build
```

Or use the build-verify workflow as a template.

Eval-check the flake:

```bash
nix flake check
```

(Won't actually build the host configs — they need real `hardware-configuration.nix`.)

## Wiring into another flake

If you'd rather keep host configs in your existing nix-config rather than
running this repo as the GitOps source-of-truth, import a module fragment:

```nix
# flake.nix
inputs.ut4-master-server.url = "github:ut4-hub/master-server";

# configuration.nix
imports = [ inputs.ut4-master-server.nixosModules.prod ];
```

You'll still need to provide your own `sops` secrets at the paths the module
expects.

## Required secrets

In `secrets/{prod,dev}.yaml` (sops-encrypted with the team's age key):

```yaml
mongo-password: "..."
```

Generate the age key once, store the public key in `.sops.yaml`, distribute
the private key to (a) each host's `/var/lib/sops-nix/key.txt`, and (b)
the `SOPS_AGE_KEY` repo secret.

## Required GitHub repo configuration

Before `deploy.yml` will work:

- **Secrets:**
  - `DEPLOY_SSH_KEY` — private SSH key for `deploy` user on the targets
  - `SOPS_AGE_KEY` — age private key for decrypting `secrets/*.yaml`
  - `VITE_BASIC_AUTH_MAIN` — basic-auth string baked into prod Web image
  - `VITE_BASIC_AUTH_DEV` — basic-auth string baked into dev Web image
- **Variables:**
  - `MASTER_PROD_HOST` — hostname/IP of the prod box
  - `MASTER_DEV_HOST` — hostname/IP of the dev box
  - `VITE_API_URL_MAIN` — public API URL prod Web hits (e.g. `https://master-ut4.example.com`)
  - `VITE_API_URL_DEV` — public API URL dev Web hits
  - `VITE_RECAPTCHA_SITE_KEY_MAIN` — reCAPTCHA v3 site key for prod domain
  - `VITE_RECAPTCHA_SITE_KEY_DEV` — reCAPTCHA v3 site key for dev domain
- **Package settings:** make `ghcr.io/ut4-hub/master-server-{api,web}`
  private under <https://github.com/orgs/ut4-hub/packages>. Each host needs
  a deploy token or PAT to pull these (paste into
  `/etc/containers/auth.json` or set on the docker daemon).

### Heads-up: the Web image bakes the API URL in at build time

UT4MasterServer's web UI is a static Vite SPA — the API URL, basic-auth
string, and reCAPTCHA site key are *compiled in* at `docker build` time.
That means **prod and dev need separate Web images** (different
`VITE_API_URL` per build). The `build-and-push.yml` workflow handles this by
selecting `VITE_*_{MAIN,DEV}` based on the chosen tag. The API image is the
same across deployments — it reads everything from env at runtime.

## TLS

The `services.ut4MasterServer` module does **not** terminate TLS — it binds
all ports to `127.0.0.1`. Front it with one of:

- `services.cloudflared` (tunnel to Cloudflare)
- `services.nginx` + `security.acme` (Let's Encrypt on a public IP)
- Caddy

Each host config picks its own. Document examples in `hosts/<env>.nix` once
chosen.

## License

MIT for the Nix code in this repo. Upstream UT4MasterServer is under
timiimit's terms.
