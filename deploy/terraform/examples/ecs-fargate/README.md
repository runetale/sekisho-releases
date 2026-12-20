# sekishod on ECS Fargate

A sekishod node in a VPC, in front of an RDS for PostgreSQL: the shape of
Border0's connector. The task runs `ghcr.io/runetale/sekisho`, in which
runetaled runs with userspace networking, so it needs no privileges and
nothing reaches it from the internet. Users reach it over the Runetale
mesh, as `psql "host=sekishod user=app-db"`.

```
 user's laptop ──mesh──▶ sekishod (Fargate, private subnet) ──▶ RDS
                          └─ store: sekisho.<tenant>.rune.host (mesh)
```

## Before

- PAM is on for the tenant (the dashboard's PAM page), and the admins have
  started the store (`sekisho init`): you need its gateway URL and anchor.
- A compose key for the node, from the dashboard. With `persistent_state`
  (the default) it is used once; without, every task registers anew, and
  the key has to be reusable.
- The node's age key. `sekishod` comes with `sekisho` (`brew install
  runetale/tap/sekisho`), or run it from the image:

  ```sh
  sekishod keygen --identity node.key   # prints its recipient, age1...
  # or
  docker run --rm -v "$PWD:/out" --user "$(id -u):$(id -g)" --entrypoint sekishod \
    ghcr.io/runetale/sekisho:<version> keygen --identity /out/node.key
  ```

## Apply

```sh
cp terraform.tfvars.example terraform.tfvars   # and fill it in
terraform init
terraform apply
```

Then put the two secrets in. Neither value goes through Terraform, so
neither is in its state:

```sh
aws secretsmanager put-secret-value --secret-id "$(terraform output -raw compose_key_secret)" \
  --secret-string file://compose-key.txt
aws secretsmanager put-secret-value --secret-id "$(terraform output -raw identity_secret)" \
  --secret-string file://node.key
shred -u compose-key.txt node.key
aws ecs update-service --cluster sekishod --service sekishod --force-new-deployment
```

## Let the node read the store

The node's log (`terraform output log_group`) prints its recipient on
start. An admin adds it once, and the threshold of admins sign:

```sh
sekisho recipient add --node age1...
sekisho sign
```

Until then the node waits and says so; after, it serves. Put the
database in the store (`sekisho insert targets/app-db`, with `host` the
RDS endpoint) and a rule that lets someone use it.
