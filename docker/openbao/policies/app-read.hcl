# Read-only ACL policy for Sofia application services consuming KV-v2 secrets.
# Mounted read-only at /openbao/policies/app-read.hcl for declarative reference
# and loaded under sys/policies/acl/app-read during initial bootstrap.

path "secret/data/sofia/*" {
  capabilities = ["read"]
}

path "secret/metadata/sofia/*" {
  capabilities = ["list", "read"]
}
