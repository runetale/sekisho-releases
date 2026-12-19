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

Or download `sekisho_<version>_<os>_<arch>.tar.gz` from [Releases](https://github.com/runetale/sekisho-releases/releases) and check it with `sha256sum -c SHA256SUMS --ignore-missing`.

## Use

See the guide in the PAM console, https://pam.runetale.com.
