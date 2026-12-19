# infra - how bcube runs and how to deploy it

This folder holds everything needed to run bcube on a server: the **Kubernetes** files,
the scripts and the guide below. The live site is **https://bcube.at** on one Hetzner server.

- [1. The big picture](#1-the-big-picture)
- [2. What's in this folder](#2-whats-in-this-folder)
- [3. Ways to run the app](#3-ways-to-run-the-app)
- [4. First deployment to Hetzner (once)](#4-first-deployment-to-hetzner-once)
- [5. Everyday tasks](#5-everyday-tasks)
- [6. Secrets](#6-secrets)
- [7. When something goes wrong](#7-when-something-goes-wrong)

---

## 1. The big picture

```
                 Internet
                    │  https://bcube.at   (www.bcube.at redirects here)
                    │  DNS points at the server's own IP
                    ▼
  ┌─────────────────────────────────────────────────────────────────────────┐
  │ Hetzner server (Kubernetes / k3s)                                       │
  │                                                                         │
  │  k3s load balancer (ServiceLB): ports 80/443 of the server ─► Traefik   │
  │                                                                         │
  │  Traefik  ── HTTPS (Let's Encrypt), routes by path:                     │
  │    /api/auth, /api/users, /oauth2 ...  ─► user-service                  │
  │    /api/studios ...                    ─► studio-service                │
  │    /api/bookings                       ─► booking-service               │
  │    /api/payments ...                   ─► payment-service               │
  │    everything else                     ─► frontend (Angular app)        │
  │                                                                         │
  │  access-service: only the other services can call it (/internal/...)    │
  │  PostgreSQL: one server, one database per service ─► nightly + live     │
  │              backups to Hetzner Object Storage                          │
  └─────────────────────────────────────────────────────────────────────────┘
```

A few terms:

| Term | What it is here |
|---|---|
| **Kubernetes (k3s)** | Runs the containers, restarts them if they crash, rolls out new versions. k3s is a small Kubernetes. |
| **Pod** | One running container, e.g. the booking-service. |
| **Traefik** | The "door": takes the HTTPS requests and passes each to the right service. |
| **cert-manager** | Gets and renews the free HTTPS certificate from Let's Encrypt automatically. |
| **CloudNativePG** | Runs PostgreSQL inside Kubernetes and makes the backups. |
| **Sealed Secrets** | Lets us commit passwords *encrypted*; only our cluster can decrypt them. |
| **GHCR** | GitHub's image registry. GitHub Actions builds the app images and stores them there. |
| **k9s** | A terminal UI to look at the cluster (pods, logs, restarts). |

The app is sized for ~100 users: **one server, one copy of each service**.

## 2. What's in this folder

```
infra/k8s/
├── base/                     the app, the same everywhere
│   ├── user-service.yaml       one file per service (how to run it + its internal address)
│   ├── ... frontend.yaml
│   ├── postgres.yaml           the database server, a database + login per service
│   ├── ingress.yaml            which URL path goes to which service
│   ├── network-policy.yaml     nothing outside the app may talk to the services/database
│   └── config.yaml             non-secret settings (URLs, ...)
├── overlays/
│   ├── local/                  differences for the local test cluster (k3d)
│   └── prod/                   differences for bcube.at: domain, HTTPS, images, backups
├── cluster/                  setting up the server (once)
│   ├── setup-server.sh         installs k3s on it, then runs install-addons.sh
│   ├── install-addons.sh       installs Traefik, cert-manager, CloudNativePG, Sealed Secrets
│   ├── traefik-values.yaml     Traefik settings (ports 80/443, redirect to HTTPS)
│   └── cluster-issuer.yaml     Let's Encrypt settings
├── secrets.env.example       list of every secret the app needs
├── make-secrets.sh           secrets.env -> Kubernetes secrets (encrypted for prod)
├── local-up.sh               start/update the local test cluster
└── deploy.sh                 deploy a version to bcube.at
.github/workflows/images.yml  builds the 6 images on every push to main
```

## 3. Ways to run the app

| What | Command | Open | Use it for |
|---|---|---|---|
| Dev: frontend live-reload, services from the IDE | `cd bcube-services && docker compose up -d` (databases), services in IntelliJ, `cd bcube-web && npm start` | http://localhost:4200 | daily development |
| Full stack in Docker | `docker compose up --build` (repo root) | http://localhost:4200 | quick "does it all work together" |
| **Local Kubernetes** (same setup as bcube.at) | `./infra/k8s/local-up.sh` | http://localhost:8080 | testing changes to these files before deploying |

Local Kubernetes needs `brew install k3d helm` and Docker. The first run takes 5-10 minutes,
because it builds the images. Run the script again after code changes. Remove everything with
`k3d cluster delete bcube`. On the first run it creates `overlays/local/secrets.env` (git-ignored)
from your dev `.env` files. Google sign-in only works on :4200, because the :8080 address isn't
registered with Google.

## 4. First deployment to Hetzner (once)

Do the steps in order. ⏱ about 1-2 hours the first time.

**Tools on your Mac:**
```bash
brew install kubectl helm kubeseal k9s
```

### 4.1 Server and firewall

You need a Hetzner server (4 vCPU / 8 GB RAM is plenty) with SSH access, and nothing else
listening on ports 80/443. In the Hetzner console, give it a firewall (Cloud: **Firewalls**,
dedicated server: **Robot → Firewall**):

| Port | Source |
|---|---|
| 22 (SSH) | only your IP (`curl -4 ifconfig.me`) |
| 6443 (Kubernetes API, for kubectl) | only your IP |
| 80, 443 | everyone |

### 4.2 Enter your server and e-mail

```bash
cp infra/k8s/secrets.env.example infra/k8s/overlays/prod/secrets.env   # if it doesn't exist yet
```
Fill in `SERVER_IP` (the server's public IPv4), `SSH_USER` (a user with sudo; empty = root) and
`LETSENCRYPT_EMAIL`. The rest can wait until 4.7.
The file is git-ignored.

### 4.3 Set up the server

```bash
./infra/k8s/cluster/setup-server.sh
export KUBECONFIG=$PWD/infra/k8s/cluster/kubeconfig   # from now on kubectl/k9s talk to the server
```
The script installs k3s over SSH (skipped if it's already there), saves the `kubeconfig` and
installs Traefik, HTTPS, the database operator and Sealed Secrets. It stops without changing
anything if something else uses ports 80/443 or k3s runs its own Traefik.

> Keep `kubeconfig` safe and private: it's full admin access to the cluster. It is git-ignored.

### 4.4 DNS

At the provider where bcube.at is registered, set:

| Type | Name | Value |
|---|---|---|
| A | `bcube.at` (often written `@`) | server IP |
| A | `www` | server IP |

Don't touch the MX records, so e-mail keeps working. If bcube.at currently shows another website,
that website goes offline from this moment. Check with `dig +short bcube.at`; it can take a while
to update.

### 4.5 Backup storage

Hetzner Console → **Object Storage** → create a bucket named `bcube-backups` in **Falkenstein (fsn1)**.
If that name is taken, pick another and change it in `overlays/prod/backup.yaml`. Then generate
an **S3 access key** (credentials) and note the access key and secret key.

### 4.6 Images (GitHub Actions)

1. GitHub repo → **Settings → Secrets and variables → Actions → Variables**, add:
   - `MAPBOX_TOKEN`: the Mapbox public token (`pk.ey...`)
   - `STRIPE_PUBLISHABLE_KEY`: `pk_live_...` for real payments, or `pk_test_...`
2. Push to `main`, or start it yourself: **Actions → Images → Run workflow**. It builds the 6
   images, and each run gets a tag like `sha-1a2b3c4` (it's in the run's log and on the package page).
3. So the cluster can download the private images: GitHub → your profile → **Settings →
   Developer settings → Personal access tokens (classic)** → a new token with only
   **`read:packages`**. You need it in the next step.

### 4.7 Secrets

```bash
# the file from 4.2: infra/k8s/overlays/prod/secrets.env
```
Fill in every value. Each line has a comment on how to create it. Use **new** values for
production, not your dev ones (new JWT key, new internal key, new database passwords, live
Stripe keys). Then encrypt them for the cluster:
```bash
./infra/k8s/make-secrets.sh --seal infra/k8s/overlays/prod/secrets.env > infra/k8s/overlays/prod/sealed-secrets.yaml
```
`sealed-secrets.yaml` is encrypted and **can be committed**. Store the plain `secrets.env` in a
password manager: it's the only readable copy.

### 4.8 Google and Stripe

- **Google Cloud Console** → APIs & Services → Credentials → the OAuth client → add the redirect URI
  `https://bcube.at/login/oauth2/code/google`.
- **Stripe Dashboard** → Developers → Webhooks → add the endpoint `https://bcube.at/api/payments/webhook`.
  Its signing secret (`whsec_...`) is `STRIPE_WEBHOOK_SECRET` in `secrets.env`. If you add it
  later, seal again and redeploy.
- **Apple Pay on the web**: Stripe Dashboard → Settings → Payment methods → Apple Pay → add the
  domain `bcube.at` (Stripe hosts the verification file for you). Google Pay needs nothing extra.
- **Apple Pay in the iOS app**: Apple Developer → Identifiers → Merchant IDs → create
  `merchant.at.bcube.app`; in Stripe (Settings → Payment methods → Apple Pay → iOS certificate)
  create the certificate and upload it to Apple; in Xcode (Runner → Signing & Capabilities) add
  the *Apple Pay* capability with that merchant id; set `APPLE_MERCHANT_ID` in `env/prod.json`.
  Without it the app simply offers no Apple Pay.

### 4.8a Before going live

- `NUKI_MOCK_ENABLED=false`, otherwise no code reaches a lock. The admin page *Schlösser* shows a
  warning while the mock is on, and lists every lock with state, battery and codes.
- Fill in each cube's *Zugang* (entrance, floor, key box): customers see it on a confirmed booking.
- **Changing the AGB or privacy policy**: publish the new text, then raise
  `BCUBE_LEGAL_TERMS_VERSION` (user-service, e.g. `2027-03`) and redeploy. Every user is asked to
  accept the new version at the next sign-in or app start (web and app); the version and time
  are stored per user.

### 4.9 Deploy 🚀

```bash
./infra/k8s/deploy.sh sha-1a2b3c4      # the tag from 4.6
```
Wait 2-3 minutes, then open **https://bcube.at**. The HTTPS certificate can take a minute after
the first deploy; check it with `kubectl -n bcube get certificate` (READY = True).

## 5. Everyday tasks

All commands assume `export KUBECONFIG=infra/k8s/cluster/kubeconfig`.

| Task | How |
|---|---|
| **Release a new version** | Merge to `main` → Actions builds `sha-xxxxxxx` → `./infra/k8s/deploy.sh sha-xxxxxxx` |
| **Roll back** | `./infra/k8s/deploy.sh <previous tag>` |
| **Look around** | `k9s -n bcube`: arrow keys to select a pod, `l` logs, `d` details, `:svc` / `:ingress` other views, `?` help |
| Is everything running? | `kubectl -n bcube get pods` (all `Running`, READY `1/1`) |
| Logs of a service | `kubectl -n bcube logs deploy/booking-service` (add `-f` to follow) |
| Restart a service | `kubectl -n bcube rollout restart deploy/user-service` |
| Change a secret | edit `overlays/prod/secrets.env` → run the `make-secrets.sh --seal` command again → `kubectl apply -f infra/k8s/overlays/prod/sealed-secrets.yaml` → restart the affected service |
| Change a setting / these files | edit → test with `local-up.sh` → `deploy.sh <current tag>` |
| Database shell | `kubectl -n bcube exec -it bcube-db-1 -- psql -d bcube_booking_service` |
| Backups OK? | `kubectl -n bcube get backups` (nightly ones should be `completed`) |
| Restore after a disaster | CloudNativePG can create a new database from the bucket: see "Recovery" in the [CloudNativePG docs](https://cloudnative-pg.io/documentation/current/recovery/) |
| Update k3s / the server | on the server, run the k3s installer with a newer `INSTALL_K3S_VERSION` and `--disable traefik`; add-ons: change versions at the top of `install-addons.sh` and run it again |

## 6. Secrets

All secrets of an environment live in one file, `overlays/<env>/secrets.env`, which is never
committed. `make-secrets.sh` turns it into these Kubernetes secrets:

| Secret | Used by | Contains |
|---|---|---|
| `bcube-internal` | user, booking, access, payment | `INTERNAL_SERVICE_KEY` (service-to-service calls) |
| `user-service-secrets` | user-service | token signing key, Google, e-mail (SMTP), first admin |
| `access-service-secrets` | access-service | AES key for access codes, Nuki token |
| `payment-service-secrets` | payment-service | Stripe keys |
| `<service>-db` | that service + PostgreSQL | its database login |
| `bcube-backup-s3` | backups (prod) | Object Storage key |
| `ghcr-pull` | all pods (prod) | GitHub token to download the images |

Never change `ACCESS_AES_KEY` once access codes exist, because existing codes could no longer
be decrypted. Changing `JWT_PRIVATE_KEY` logs everyone out; give the new key a new `JWT_KEY_ID`.

## 7. When something goes wrong

| Symptom | Look at |
|---|---|
| Pod `CrashLoopBackOff` / many restarts | `kubectl -n bcube logs deploy/<name> --previous`. A few restarts right after the very first deploy are normal: the services wait for the database. |
| Pod `ImagePullBackOff` | Wrong tag, or the `ghcr-pull` token expired: `kubectl -n bcube describe pod <pod>` |
| Pod `Pending` | Server out of memory/CPU: `kubectl describe node` (bottom: "Allocated resources") |
| Site unreachable | `dig +short bcube.at` = server IP? Firewall lets 80/443 in? `kubectl -n traefik get svc traefik` has an EXTERNAL-IP? |
| Browser says certificate invalid | `kubectl -n bcube describe certificate bcube-tls`. DNS must point at the LB *before* Let's Encrypt can check it. |
| 401 everywhere after deploy | All services must share the same `INTERNAL_SERVICE_KEY`, and user-service must be running (the others fetch its public key) |
| `kubectl` times out | Your IP changed → update it in the server's firewall (4.1) |

Design choices, and why:
- **One copy per service.** Google sign-in keeps its state in the pod's memory, and booking-service's
  scheduled jobs (status updates, reminder mails) must run exactly once. booking-service also stops
  the old pod before starting the new one during a deploy.
- **Containers run as non-root** with a read-only filesystem (only `/tmp` is writable).
- **`/internal/...` is never reachable from the internet.** Inside the cluster it also needs the internal key.
