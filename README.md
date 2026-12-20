# sekisho releases

Builds of **sekisho**, Runetale PAM's command line for admins, and **sekishod**, the node that relays Postgres and SSH sessions with credentials it opens itself. Runetale never holds the keys or the plaintext.

This repository holds only the release files; the source is built and published here by its release workflow.

## Install

macOS or Linux, with Homebrew:

```
brew install runetale/tap/sekisho
```

On a node (Linux amd64 or arm64), the latest release:

```
curl -fsSL https://github.com/runetale/sekisho-releases/releases/latest/download/install.sh | sh
```

`SEKISHO_VERSION=X.Y.Z` picks a release and `PREFIX=/usr/local` where `bin/` is. The script checks the archive against the release's `SHA256SUMS` before installing.

On Debian or Ubuntu, from Runetale's APT repository (https://pkgs.runetale.com/deb, `stable main`):

```
sudo apt install sekisho
```

Or download `sekisho_<version>_<os>_<arch>.tar.gz` from [Releases](https://github.com/runetale/sekisho-releases/releases) and check it with `sha256sum -c SHA256SUMS --ignore-missing`.

## A node in a container

`ghcr.io/runetale/sekisho` (linux/amd64, linux/arm64) is sekishod with Runetale's daemon, runetaled, beside it. runetaled runs with userspace networking, so the container needs no privileges, no TUN device and nothing open to the internet: it runs on ECS Fargate, Kubernetes or plain Docker, next to the databases and hosts it relays to.

```
docker run -d --name sekishod --read-only --cap-drop ALL \
  -v sekishod:/var/lib/sekisho \
  -e SEKISHO_REMOTE=https://sekisho.<tenant>.rune.host \
  -e SEKISHO_ANCHOR=<the anchor sekisho init printed> \
  -e RUNETALE_COMPOSE_KEY_FILE=/run/secrets/compose-key \
  -v "$PWD/compose-key:/run/secrets/compose-key:ro" \
  ghcr.io/runetale/sekisho:<version>
```

On first start the node prints its recipient (`age1...`); an admin adds it once with `sekisho recipient add --node age1...` and `sekisho sign`. Until then it waits.

| Variable | |
|---|---|
| `SEKISHO_REMOTE` | the store's gateway, as the Runetale dashboard's PAM page shows it |
| `SEKISHO_ANCHOR` | the store's anchor, from the admins |
| `RUNETALE_COMPOSE_KEY` or `_FILE` | the compose key that puts the node on the mesh; needed until it is registered |
| `SEKISHO_IDENTITY` or `_FILE` | the node's age key; without it, one is made in the state on first start |
| `SEKISHO_POSTGRES_PORT`, `SEKISHO_SSH_PORT` | the node's ports on the mesh (5432, 2222; `off` for none). SSH is not on 22 because, where the tenant allows Runetale SSH, runetaled answers 22 itself: `ssh -p 2222 <target>@<node>` |
| `RUNETALE_HOSTNAME` | the node's name on the mesh (`sekishod`) |

Keep `/var/lib/sekisho` on a volume: it holds the node's registration and the store's head.

## ECS Fargate, with Terraform

[deploy/terraform/modules/sekishod-ecs](deploy/terraform/modules/sekishod-ecs) runs the image as one Fargate task, with a security group that only goes out, an EFS file system for its state, and an execution role that reads its two secrets and nothing else. [deploy/terraform/examples/ecs-fargate](deploy/terraform/examples/ecs-fargate) puts it in front of an RDS for PostgreSQL.

```hcl
module "sekishod" {
  source = "github.com/runetale/sekisho-releases//deploy/terraform/modules/sekishod-ecs?ref=v<version>"

  vpc_id                 = "vpc-..."
  subnet_ids             = ["subnet-..."]
  remote                 = "https://sekisho.<tenant>.rune.host"
  anchor                 = "<the anchor sekisho init printed>"
  compose_key_secret_arn = aws_secretsmanager_secret.compose_key.arn
  identity_secret_arn    = aws_secretsmanager_secret.identity.arn
}
```

## Use

See the guide in the PAM console, https://pam.runetale.com.
