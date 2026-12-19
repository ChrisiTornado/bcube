# Test-Deployment auf test.bcube.at

Bringt bcube auf **https://test.bcube.at**, auf einem **eigenen Hetzner-Server** mit k3s
(nicht dem Produktionsserver: beide nutzen die Ports 80/443 und den Namespace `bcube`).
Unterschiede zu Produktion ([`deployment-hetzner.md`](deployment-hetzner.md)):

- **Keine Backups:** Die Daten sind wegwerfbar. Die Datenbank liegt auf der Platte des Servers.
- **Stripe im Testmodus**, Nuki simuliert (`NUKI_MOCK_ENABLED=true` steht schon in `base`).

Die Dateien dazu: `infra/k8s/overlays/test/`,
`install-addons.sh test`, `deploy.sh <tag> test`.

Im Folgenden ist `<IP>` die öffentliche IPv4 deines Servers.

---

## 0. Werkzeuge (lokal)

`kubectl`, `helm`, `kubeseal` (siehe Schritt 0 der Produktionsanleitung).

## 1. Firewall

In der Hetzner Console eine Firewall an den Server hängen (Cloud: **Firewalls**, dedizierter
Server: **Robot → Firewall**):

| Port | Quelle |
|---|---|
| 22 (SSH) | nur deine IP (`curl -4 ifconfig.me`) |
| 6443 (Kubernetes-API, für kubectl) | nur deine IP |
| 80, 443 | alle |

- [ ] **Prüfung:** Von einer fremden IP aus ist Port 6443 nicht erreichbar.

## 2. k3s installieren

Der Server sollte sonst nichts laufen haben: Ports 80/443 müssen frei sein (ein altes nginx oder
Docker-Compose vorher stoppen), und die App braucht rund 5 GB der 8 GB RAM.

```bash
ssh root@<IP> 'curl -sfL https://get.k3s.io | INSTALL_K3S_VERSION=v1.34.13+k3s1 sh -s - --disable traefik --tls-san <IP>'
ssh root@<IP> cat /etc/rancher/k3s/k3s.yaml | sed "s/127.0.0.1/<IP>/" > infra/k8s/cluster/kubeconfig-test
chmod 600 infra/k8s/cluster/kubeconfig-test
export KUBECONFIG=$PWD/infra/k8s/cluster/kubeconfig-test
```

`--disable traefik`: Traefik installieren wir im nächsten Schritt selbst, in derselben Version wie
in Produktion. Die Kubeconfig gibt vollen Zugriff auf den Cluster und ist git-ignoriert.

- [ ] **Prüfung:** `kubectl get nodes` zeigt den Server als `Ready`.

## 3. Add-ons

`infra/k8s/secrets.env.example` nach `infra/k8s/overlays/test/secrets.env` kopieren und
`LETSENCRYPT_EMAIL` eintragen, dann:

```bash
./infra/k8s/cluster/install-addons.sh test
```

Installiert Traefik (mit `externalTrafficPolicy: Local`, damit die Services die echte
Besucher-IP sehen), cert-manager mit Let's Encrypt, CloudNativePG und Sealed Secrets.

- [ ] **Prüfung:** `kubectl -n traefik get svc traefik` zeigt unter `EXTERNAL-IP` die `<IP>`.

## 4. DNS

Beim Domain-Anbieter einen **A-Record** `test.bcube.at → <IP>` anlegen.

- [ ] **Prüfung:** `dig +short test.bcube.at` gibt `<IP>` aus.

## 5. Images

Wie Schritt 6 der Produktionsanleitung, mit `STRIPE_PUBLISHABLE_KEY` = **`pk_test_…`**. Der
Test nutzt dieselben Images wie Produktion. Sobald Produktion live ist, baut der Workflow
aber mit dem `pk_live_…`-Key: Dann für den Test vorher einen eigenen Lauf mit `pk_test_…`
starten oder beide Umgebungen bewusst trennen.

- [ ] **Prüfung:** Unter **Packages** stehen 6 Images mit dem Tag `sha-…`.

## 6. Secrets

```bash
# die Datei aus Schritt 3: infra/k8s/overlays/test/secrets.env
```

Ausfüllen wie in Schritt 7 der Produktionsanleitung, aber:

- `STRIPE_SECRET_KEY`: `sk_test_…`. `STRIPE_WEBHOOK_SECRET` kommt aus Schritt 7, darf zuerst leer bleiben.
- `BACKUP_S3_*` leer lassen.
- `APPLE_PRIVATE_KEY`, `NUKI_API_TOKEN` dürfen leer bleiben.
- Eigene Werte für Test, nichts aus Produktion übernehmen.

```bash
./infra/k8s/make-secrets.sh --seal infra/k8s/overlays/test/secrets.env \
  > infra/k8s/overlays/test/sealed-secrets.yaml
```

Die verschlüsselte Datei passt nur zum Test-Cluster (jeder Cluster hat seinen eigenen Schlüssel)
und darf ins Repo.

## 7. Google und Stripe

- **Google Cloud Console** → OAuth-Client → Autorisierte Weiterleitungs-URI:
  `https://test.bcube.at/login/oauth2/code/google`
- **Stripe Dashboard (Testmodus)** → Webhooks → Endpoint `https://test.bcube.at/api/payments/webhook`,
  Events wie in Schritt 8c der Produktionsanleitung. Das Signing Secret (`whsec_…`) als
  `STRIPE_WEBHOOK_SECRET` in `secrets.env` eintragen und Schritt 6 (`--seal`) wiederholen.

## 8. Deployen

```bash
./infra/k8s/deploy.sh sha-1a2b3c4 test
```

- [ ] **Prüfung:** `kubectl -n bcube get pods`: alles `Running`, `READY 1/1`.
- [ ] **Prüfung:** `kubectl -n bcube get certificate`: `READY True` (ein bis zwei Minuten).
- [ ] **Prüfung:** https://test.bcube.at lädt mit Schloss-Symbol. Registrieren, buchen und mit
  der Stripe-Testkarte `4242 4242 4242 4242` bezahlen klappt.

Neue Version: wieder `deploy.sh <neuer-tag> test`. Logs, Rollback usw. wie in
[`infra/README.md`](../infra/README.md), nur mit `KUBECONFIG=infra/k8s/cluster/kubeconfig-test`.
