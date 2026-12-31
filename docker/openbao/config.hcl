# Declarative single-node OpenBao v2.5.1 configuration for local development.
# Uses Integrated Raft storage at /openbao/data, static key auto-unseal via a
# read-only 32-byte key file stored under gitignored docker/secrets/unseal-key.txt,
# declarative stdout HMAC audit logging, and self-initialization with a local
# userpass administrator account (sofia-admin) so the operator is never locked out
# after OpenBao revokes the transient bootstrap root token.
#
# Notes:
#   - Requires OpenBao v2.4.0+ for declarative audit, seal "static", and initialize;
#     OPENBAO_TAG defaults to 2.5.1 (which includes the v2.5.1 auto-unseal fix).
#   - OpenBao v2.0.0+ removed mlock/disable_mlock; never add disable_mlock or IPC_LOCK.
#   - tls_disable = true is enabled strictly for local Docker loopback development
#     (127.0.0.1:8200 on sofia-network). Enable TLS (tls_disable = false) whenever
#     traffic crosses host or cluster boundaries.
#   - Both initialize and request block labels use letter-prefixed sequential names
#     matching OpenBao's ^[A-Za-z_][A-Za-z0-9_-]*$ rule while ensuring deterministic
#     alphabetical execution order.

ui                   = true
raw_storage_endpoint = false
api_addr             = "http://127.0.0.1:8200"
cluster_addr         = "http://sofia-openbao:8201"

storage "raft" {
  path    = "/openbao/data"
  node_id = "sofia-openbao-1"
}

listener "tcp" {
  address         = "0.0.0.0:8200"
  cluster_address = "0.0.0.0:8201"
  tls_disable     = true

  telemetry {
    unauthenticated_metrics_access = false
  }
}

seal "static" {
  current_key_id = "sofia-local-key-1"
  current_key    = "file:///openbao/secrets/unseal-key"
}

telemetry {
  disable_hostname = true
}

# Top-level declarative audit device active on every startup and SIGHUP reload.
# Always keeps hmac_accessor = "true" and log_raw = "false" to prevent secret leaks.
audit "file" "stdout" {
  description = "Structured JSON audit logs to stdout with HMAC-hashed accessors"
  options = {
    file_path     = "stdout"
    hmac_accessor = "true"
    log_raw       = "false"
  }
}

# Declarative first-boot self-initialization (runs once on an empty Raft data directory).
# Because OpenBao revokes the transient root token right after initialization completes,
# step_03_auth provisions userpass and sofia-admin (bound to local-admin) using the
# OPENBAO_INITIAL_ADMIN_PASSWORD environment variable.
initialize "step_01_secrets" {
  request "mount_kv_v2" {
    operation = "update"
    path      = "sys/mounts/secret"
    data = {
      type        = "kv"
      description = "Sofia KV version 2 secrets engine"
      options = {
        version = "2"
      }
    }
  }
}

initialize "step_02_policies" {
  request "policy_app_read" {
    operation = "update"
    path      = "sys/policies/acl/app-read"
    data = {
      policy = <<-EOT
        path "secret/data/sofia/*" {
          capabilities = ["read"]
        }

        path "secret/metadata/sofia/*" {
          capabilities = ["list", "read"]
        }
      EOT
    }
  }

  request "policy_local_admin" {
    operation = "update"
    path      = "sys/policies/acl/local-admin"
    data = {
      policy = <<-EOT
        path "secret/*" {
          capabilities = ["create", "read", "update", "delete", "list"]
        }

        path "sys/mounts" {
          capabilities = ["read", "list"]
        }

        path "sys/mounts/*" {
          capabilities = ["create", "read", "update", "delete", "list"]
        }

        path "sys/policies/acl" {
          capabilities = ["list"]
        }

        path "sys/policies/acl/*" {
          capabilities = ["create", "read", "update", "delete", "list"]
        }

        path "sys/auth" {
          capabilities = ["read", "list"]
        }

        path "sys/auth/*" {
          capabilities = ["create", "read", "update", "delete", "list", "sudo"]
        }

        path "auth/*" {
          capabilities = ["create", "read", "update", "delete", "list"]
        }

        path "sys/health" {
          capabilities = ["read"]
        }

        path "sys/seal-status" {
          capabilities = ["read"]
        }

        path "sys/raw/*" {
          capabilities = ["deny"]
        }
      EOT
    }
  }
}

initialize "step_03_auth" {
  request "auth_01_enable_userpass" {
    operation = "update"
    path      = "sys/auth/userpass"
    data = {
      type        = "userpass"
      description = "Local username/password authentication for development"
    }
  }

  request "auth_02_create_sofia_admin" {
    operation = "update"
    path      = "auth/userpass/users/sofia-admin"
    data = {
      password = {
        eval_source     = "env"
        eval_type       = "string"
        env_var         = "OPENBAO_INITIAL_ADMIN_PASSWORD"
        require_present = true
      }
      token_policies = ["default", "local-admin"]
    }
  }
}
