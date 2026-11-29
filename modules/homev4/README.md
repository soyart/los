# homev4

Per-user configuration for los, under `los.homev4.<username>`.

Each homev4 module is a normal NixOS module. A module declares its own per-user
options and sets that user's config, including Home Manager config and NixOS
user config, all in one place.

## Using it in a host

```nix
{ pkgs, ... }:

{
  # All modules via the aggregate, or only the ones you need,
  # e.g. ../../modules/homev4/git
  imports = [ ../../modules/homev4 ];

  los.homev4.alice = {
    # homev4 modules are at top-level
    auth.doas.enable = true;
    git.enable = true;
    sway.enable = true;
    packages = with pkgs; [ mpv ];

    # Passed to home-manager.users.alice
    homeManagerUser.programs.htop.enable = true;

    # Passed to users.users.alice
    nixosUser.extraGroups = [ "dialout" ];
  };
}
```

- Importing a module more than once (directly and through the aggregate, or
  as both `homev4/git` and `homev4/git/default.nix`) is fine: every module
  sets a `key`, so the module system evaluates it once
  (see [Why every module sets `key`](#why-every-module-sets-key)).
- Every homev4 user must also be in `los.users`
  ([modules/system/users.nix](../system/users.nix)). homev4 always defines
  `users.users.<username>` and `home-manager.users.<username>` for its users,
  and those need the account and the `home.stateVersion` that `los.users` sets.
- [Defaults](../../defaults/homev4/) and [presets](../../presets/homev4/) are
  plain attrsets of these options:

  ```nix
  los.homev4.alice = import ../../presets/homev4/sway-dev.nix {
    inherit lib pkgs inputs;
    withGo = true;
  };
  ```

  To override a nested option of a preset, use `lib.recursiveUpdate preset { … }`.
  `preset // { git.withLfs = true; }` replaces the whole `git` attrset.

## How it works

[root.nix](./root.nix) declares `los.homev4` as an attrset of per-user
submodules, keyed by username. Each module adds options to that per-user
submodule with [`homev4.mkUserModule`](./lib.nix):

```nix
mkUserModule = module: lib.mkOption {
  type = lib.types.attrsOf (lib.types.submodule module);
};
```

Every module declares `options.los.homev4` this way, and the module system
merges all those declarations into one per-user submodule. So the module you
pass to `mkUserModule` is evaluated once per user, with two module args:

- `name`: the username
- `config`: that user's `los.homev4.<username>`, not the NixOS config

root.nix also declares two per-user options and passes them on to NixOS:

```
los.homev4.alice
├── git.*, sway.*, auth.*, …    declared by homev4 modules
├── homeManagerUser  ─────────▶ home-manager.users.alice
└── nixosUser        ─────────▶ users.users.alice
```

### Why every module sets `key`

The module system evaluates each imported module once, and it tells modules
apart by their key. A module imported as a path, without a `key` attribute,
gets the path itself as its key. That path is compared as written, after `..`
is resolved, not by the file it finally reads:

| Import | Key without `key` |
|---|---|
| `./git` in [default.nix](./default.nix) | `/nix/store/…-source/modules/homev4/git` |
| `../git` in another homev4 module | `/nix/store/…-source/modules/homev4/git` |
| `../../modules/homev4/git` in a host | `/nix/store/…-source/modules/homev4/git` |
| `../../modules/homev4/git/default.nix` in a host | `/nix/store/…-source/modules/homev4/git/default.nix` |

The first three are the same module. The last one reads the same file, but
its key differs, so the module system evaluates git a second time. git's
per-user options are then declared twice, and evaluation fails as soon as any
user exists:

```
error: The option `los.homev4.alice.git.enable' in `…/modules/homev4/git' is already declared in …
```

`(import ../../modules/homev4/git)` has the same problem: the module system
only sees the function, not its path, and gives it a key of its own. The
error then says the option is already declared in `<unknown-file>`.

`key = "los/homev4/git"` replaces the path-based key with a fixed string, so
every spelling counts as the same module and is evaluated once. root.nix
doesn't need one: it's a single file, and every module imports it as
`../root.nix`, which always resolves to the same path.

## Writing a module

A module has a per-user part and, if needed, a system-wide part:

| Where | What it can set |
|---|---|
| Per-user module (`mkUserModule`) | Its own per-user options; other homev4 modules' per-user options (e.g. `auth.noPasswordCmds`); `homeManagerUser.*` (any Home Manager option); `nixosUser.*` (any `users.users.<name>` option) |
| The module's own `config` | System-wide NixOS options (`services.*`, `security.*`, …), usually under `lib.mkIf (homev4.anyEnabled config "<name>")` |

Rules:

1. Set `key = "los/homev4/<name>"` (see [Why every module sets `key`](#why-every-module-sets-key))
   and import `../root.nix`.
2. Import the homev4 modules whose options you set or read, e.g. `../auth`.
3. Name the per-user option group after the module, give it an `enable`
   option, and put the per-user config under `lib.mkIf config.<name>.enable`.
   `homev4.anyEnabled` and `homev4.getEnabledUsers` look for `<name>.enable`.
4. Inside the per-user module, `config` hides the NixOS `config`. Bind the
   NixOS values you need before it, e.g. `hostName = config.networking.hostName;`
   in the module's `let` (see [git](./git/) and [firefox](./firefox/)).
5. Never set `los.homev4` from the module's own `config`. The set of users
   would then depend on itself (infinite recursion). Per-user values belong
   in the per-user module.
6. Add the module to [the aggregate](./default.nix).

### Example: podman

Uses both passthrough keys, plus a system-wide part.

```nix
# modules/homev4/podman/default.nix
{ lib, config, pkgs, ... }:

let
  homev4 = import ../lib.nix { inherit lib; };
in
{
  key = "los/homev4/podman";
  imports = [ ../root.nix ];

  # Per-user: los.homev4.<username>.podman
  options.los.homev4 = homev4.mkUserModule ({ config, ... }: {
    options.podman = {
      enable = lib.mkEnableOption "rootless Podman for this user";
      dockerAlias = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Alias `docker` to `podman` in this user's shells";
      };
    };

    # config is this user's los.homev4.<username>
    config = lib.mkIf config.podman.enable {
      # Passed to users.users.<username>
      nixosUser.autoSubUidGidRange = true;

      # Passed to home-manager.users.<username>
      homeManagerUser = {
        home.packages = [ pkgs.podman-compose ];
        home.shellAliases = lib.mkIf config.podman.dockerAlias {
          docker = "podman";
        };
      };
    };
  });

  # System-wide: once, if any user enables podman
  config = lib.mkIf (homev4.anyEnabled config "podman") {
    virtualisation.podman.enable = true;
  };
}
```

With `los.homev4.alice.podman.enable = true;`, alice gets
`users.users.alice.autoSubUidGidRange = true`, `podman-compose` and a
`docker` alias in Home Manager, and the system enables Podman once,
however many users enable it.

### Example: rebuild

Works with another homev4 module: it sets auth's per-user
`auth.noPasswordCmds` and reads `auth.doas.enable`.

```nix
# modules/homev4/rebuild/default.nix
{ lib, ... }:

let
  homev4 = import ../lib.nix { inherit lib; };
  nixosRebuild = "/run/current-system/sw/bin/nixos-rebuild";
in
{
  key = "los/homev4/rebuild";
  imports = [
    ../root.nix
    ../auth # declares auth.noPasswordCmds and auth.doas
  ];

  # Per-user: los.homev4.<username>.rebuild
  options.los.homev4 = homev4.mkUserModule ({ config, ... }: {
    options.rebuild = {
      enable = lib.mkEnableOption "password-less nixos-rebuild for this user";
      flake = lib.mkOption {
        type = lib.types.str;
        example = "gitlab:artnoi/los#los-t14";
        description = "Flake that the `rebuild` alias switches to";
      };
    };

    config = lib.mkIf config.rebuild.enable {
      # Sets auth's per-user option; auth turns it into a doas or sudo rule
      auth.noPasswordCmds = [ nixosRebuild ];

      # Reads auth's per-user option to pick the right command
      homeManagerUser.home.shellAliases.rebuild =
        let escalate = if config.auth.doas.enable then "doas" else "sudo";
        in "${escalate} ${nixosRebuild} switch --flake ${config.rebuild.flake}";
    };
  });
}
```

With `los.homev4.alice.rebuild = { enable = true; flake = "…"; };` and
`auth.doas.enable = true`, alice can run `nixos-rebuild` through doas without
a password, and her `rebuild` alias is
`doas /run/current-system/sw/bin/nixos-rebuild switch --flake …`.
With `auth.sudo.enable` instead, the rule and the alias use sudo.

Neither example ships in this directory. Both were evaluated with los-t14.

## Things to know

- Errors in `homeManagerUser` or `nixosUser` point at the real option, the
  file and the passthrough, e.g.
  ``The option `home-manager.users.alice.programs.gitt' does not exist …
  In `…/hosts/t14/default.nix, via option los.homev4.alice.homeManagerUser'``.
- The passthrough merges homev4's definitions before the user's other
  definitions. Lists such as `home.packages` and `extraGroups` can come out
  in a different order than if you wrote to `home-manager.users` or
  `users.users` directly. The contents are the same, but derivations that
  depend on the order (e.g. `home-manager-path`) get new store paths.
- `homeManagerUser` and `nixosUser` are `deferredModule`s, so editors can't
  complete Home Manager options inside them. Evaluation still checks them.
