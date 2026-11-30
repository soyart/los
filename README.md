# los

los provides Nix flake, modules, and library for NixOS systems.

The L in los was picked randomly, and could stand for last, light, or even loser.

## Structure

### Modules

Modules are organized under [`./modules`](./modules/):

- [`modules/system/`](./modules/system/) — System-wide NixOS modules
- [`modules/homev4/`](./modules/homev4/) — Per-user modules, V4

There's only 1 rule for modules: **a system module must never touch home modules**.

> We allow user modules to read or even set values of system modules,
> or even `nixosConfigurations` itself, *if* that's the natural way to implement the module.

- [System modules in `modules/system/`](./modules/system/)

  The root of this module is the top-level `los`

  The modules here provide los system options like networking, mountpoints,
  users, and doas.

- [Per-user home modules in `modules/homev4/`](./modules/homev4/)

  The modules here provide `los.homev4` user-specific configurations,
  like program configurations, installed packages, auth, etc.

  We can define homev4 as a attrset with attr (key) being the target username.
  Each homev4 module is a normal NixOS module that can be imported on its own
  (e.g. `modules/homev4/git`), or all at once via [the aggregate](./modules/homev4/default.nix).
  See [the homev4 guide](./modules/homev4/README.md) for how to write one.

- [Standalone Home Manager entry](./home/default.nix)

  The `home/default.nix` file is the flake entry point for standalone `homeConfigurations`,
  used for non-NixOS systems (e.g., macOS).

### Host configurations

Per-host configurations should be consolidated into a single module
under [`./hosts`](./hosts/).

Preferrably, these *hosts* modules should not declare any options (i.e.
they are `imports`-only modules), and they should not touch user modules directly.

This is because *hosts* are bare-minimum builds that can boot and connect
to the internet.

The way I like it is to use host configuration as the base, and build up from
there with modules and [presets](./presets/).

### Defaults and presets

Defaults and presets in los are pre-configured, opinionated NixOS modules.
They provide default configuration for los Nix module options. They are
usually mapped to a los module.

For example, [./defaults/system/net](./defaults/system/net/) provides default
values for los networking module [./modules/system/net](./modules/system/net/).

Presets are set of defaults plus a few tweaks if needed. They're supposed to
provide one big opinionated templates for importers.

For example, [./presets/homev4/sway-dev.nix](./presets/homev4/sway-dev.nix)
defines the user configuration that contains sway defaults + development workflow defaults.

For another example, [./presets/homev4/minimal.nix](./presets/homev4/minimal.nix)
defines "minimal" setup that only contains a few required terminal programs,
while [./presets/homev4/devel.nix](./presets/homev4/devel.nix) defines the base developer's setup.
If we combine the two presets, we get a system that have both stuff from sway-dev and minimal setup,
but without Sway or GUI configuration.

- [Default settings](./defaults/)

  Ready-to-go, import-only modules with no options defined.

- [Presets and profiles](./presets/)

  Like defaults, but more complex. An example is [`sway-dev`](./presets/sway-dev/),
  which provides my working environment using Sway and Helix.

  Presets usually cover everything but the boot process or hardware settings.

  Lower-level, machine-specific configuration like the boot process, mountpoints,
  and kernel settings should be defined in `hosts/<host>/default.nix`.

  Like with defaults, they provide no options.

### Per-user config with `homev4`

`homev4` provides a building block library for composing user-scoped NixOS modules.
It's designed for both HomeManager and system user (`users.users`) at the core.

The directories in homev4 are standalone NixOS modules that could do user-specific
configuration mixed with system-wide NixOS configurations. It assumes we're using
HomeManager as NixOS modules, not standalone HomeManager setup.

Hosts import the modules they need (or [the aggregate](./modules/homev4/default.nix))
and define users by name. Anything no homev4 module covers can go straight
into the same two passthrough options:

```nix
# Importing aggregate homev4 options
imports = [ ../../modules/homev4 ];

# Each user has their own dedicated unified homev4 config
los.homev4 = {
  alice = {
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

  # A preset (bash, git, helix, lf), plus sudo
  bob = lib.recursiveUpdate
    (import ../../presets/homev4/minimal.nix { inherit lib; })
    { auth.sudo.enable = true; };
};
```

See [the homev4 guide](./modules/homev4/README.md) for how it works, and how to write one, with examples.

### Misc.

- [Library](./liblos/) (very opinionated)

  Simple (sometimes useless) non-module Nix code, usually functions.

- [Package lists](./packages/)

  List of package names to be imported by [syspkgs module](./modules/system/syspkgs.nix).

  Each text line is treated as pname of a Nix package.

- [Original source code](./src)

  los also has its own programs, packaged into Nix Flake and used within los modules.

- [Using NixOS Docker image instead of installing Nix]

  If you're like me and you're using work laptop to develop your own private projects,
  then you're more likely to be prohibited from installing Nix (since Nix install on macOS is quite invasive).

  We can work around that with Docker (and even Docker Volume if you want persistent). Below is an example
  for running `nix build` with Nix Store being cached in Docker volume `los-nix-store`:

  ```sh
  docker run --rm -v $(pwd):/workspace -v los-nix-store:/nix/store nixos/nix:latest sh -c '
      cp -r /workspace /source
      cd /source
      nix build .#nixosConfigurations.los-t14.config.system.build.toplevel --extra-experimental-features nix-command --extra-experimental-features flakes
  '
  ```

  With Docker volume, you can even persist and link the result back to your mac PWD!:

  ```sh
  mkdir -p result-nix-docker;

  docker run --rm -v $(pwd):/workspace -v line-fact-check-nix-store:/nix/store nixos/nix:latest sh -c '
    # Copy to prevent container messing up our code
    cp -r /workspace /source
    cd /source

    # Build docker-factcheck with unique result name using the actual flake version
    nix build .#dmenutrackpad --extra-experimental-features nix-command --extra-experimental-features flakes

    # Copy the result to workspace
    cp -r result /workspace/result-nix-docker/dmenutrackpad
    echo "copied to /workspace/result-nix-docker/dmenutrackpad"
  '
  ```
