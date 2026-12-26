# Agent guidance

Plugin changes that affect the deployed Barman bar are not complete until the deployment is synchronized:

1. Update the matching Barman host/flake input in `~/.dotfiles` when the plugin requires new host support.
2. Update `~/.dotfiles` for stale or newly required plugin configuration or defaults.
3. Advance the `barman` flake input and hash/lock entries to the pushed Barman commit.
4. Commit and push the plugin and/or Barman changes, then commit and push the dotfiles changes.
5. Apply or reload the deployment when appropriate and verify the live host is using the updated binary and plugins.
