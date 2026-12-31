# dots

Personal dotfiles managing configuration for NixOS Linux and macOS.

## Setup

### Clone the repo and link

```sh
git clone https://github.com/mantas6/dots.git "$HOME/.dots"
cd "$HOME/.dots"
./bin/stw
```

If stow fails, remove conflicting files (preferably to trash) and run again. Pay close attention to the output to make sure that the links that it creates make sense.

### Create NixOS ISO

```sh
nix build .#nixosConfigurations.iso.config.system.build.isoImage
```

The ISO image is placed in `result/iso/`.

### Install NixOS

Normal setup:

```sh
nix run nixpkgs#nixos-anywhere -- \
    --flake ".#__host__" \
    --generate-hardware-config nixos-generate-config nix/hosts/__host__/_hardware.nix \
    --target-host "root@__host__"
```

Encrypted setup:

```sh
nix run nixpkgs#nixos-anywhere -- \
    --flake ".#__host__" \
    --disk-encryption-keys /tmp/secret.key <(pass "hosts/__host__") \
    --generate-hardware-config nixos-generate-config nix/hosts/__host__/_hardware.nix \
    --target-host "root@__host__"
```

### Deploy NixOS on the network

```sh
nixos-rebuild switch --flake .#__host__ --target-host __host__ --ask-sudo-password
```

## Rescue

### Upgrade outdated dotfiles

Run when need to migrate old version of dotfiles structure

```sh
cd "$HOME/.dots"
./bin/stw -D
git pull
./bin/stw
```

### Reinstall bootloader for NixOS

```sh
sudo nixos-rebuild --install-bootloader switch --flake .
```

### Reset Neovim state

```sh
trash "$HOME/.local/share/nvim" "$HOME/.local/state/nvim" "$HOME/.cache/nvim"
```

## macOS

### Setup

To initialize new environment run:

```sh
git clone https://github.com/mantas6/dots.git "$HOME/.dots"
cd "$HOME/.dots"
./bin/rebuild-macos-env brew
```

Restart the shell and run stow:

```sh
cd "$HOME/.dots"
./bin/stw
```

Run the script again to continue setup:

```sh
rebuild-macos-env init
```

### Scheduler

[mac-scheduler](https://github.com/mantas6/mac-scheduler) runs timers and services from `~/.config/mac-scheduler/config.toml` under the login shell. The `misc` step installs or updates it and registers it as a login service (no root needed):

```sh
rebuild-macos-env misc
```

The config is kept in this repo at `home/.config/mac-scheduler/config.toml` and linked by stow. After editing it:

```sh
mac-scheduler validate
mac-scheduler reload
mac-scheduler status
```

### Brew

Update all packages:

```sh
brew bundle upgrade --global
```

Clean up removed packages:

```sh
brew bundle cleanup --global
```

## Misc

### Formatting

Format all Nix files:

```sh
nix fmt .
```

Format all Lua files:

```sh
find . -name '*.lua' -exec stylua {} +
```

Format all shell scripts:

```sh
shfmt -w $(shfmt -f .)
```

### Stress testing

Run stress test on the CPU:

```sh
nix run nixpkgs#stress-ng -- -c0
```

Monitor temperatures:

```sh
nix run nixpkgs#s-tui
```

### Secrets management

Edit/create a secret:

```sh
agenix -e nix/_lib/secrets/__name__.age
```

After saving update the `agenix-rules.nix`

#### Rekey secrets

```sh
agenix --rekey
```

#### Get host key

```sh
ssh-keyscan __host__
```

### Battery charge thresholds

On laptops with `hardware-battery` TLP keeps the battery between 40% and 60% to prolong its life.

Charge to 100% once (the configured thresholds return on reboot or with `sudo tlp setcharge`):

```sh
sudo tlp fullcharge
```

Restore the configured thresholds immediately:

```sh
sudo tlp setcharge
```

Check the current thresholds:

```sh
sudo tlp-stat -b
```

### QUADRO logging

On hosts with `services-quadro-log` a service logs the Aquacomputer QUADRO's temperature sensors and fan speeds every 10 seconds, together with CPU, GPU and SSD temperatures, CPU and GPU load, and CPU and GPU power. It only reads: the fans stay on the curve stored on the QUADRO.

The log is a CSV file that keeps growing by about 1 MB a day. Readings the machine does not report are left empty.

Follow the log:

```sh
tail -f /var/lib/quadro-log/log.csv
```

Show the QUADRO's sensors and fan speeds:

```sh
sudo liquidctl --match quadro status
```

### Troubleshooting auto-upgrade

Check that automatic system upgrades run successfully.

Force an automatic system upgrade:

```sh
systemctl start nixos-upgrade
```

Check the upgrade log:

```sh
systemctl status nixos-upgrade.service
```

Or, to see the full log:

```sh
journalctl -u nixos-upgrade.service
```

To see the status of the upgrade timer:

```sh
systemctl status nixos-upgrade.timer
```

### Chatterbox TTS

Hosts with `containers-chatterbox-rocm` (currently `lm`, on its AMD GPU) or `containers-chatterbox-cpu` (currently `au`) serve [Chatterbox Turbo](https://github.com/resemble-ai/chatterbox) text-to-speech on port `8004` with an OpenAI-compatible API. The container starts on the first connection and stops after 15 minutes without traffic, so the first request after idle takes a while (tens of seconds, several minutes on the very first run while the model downloads). Use a generous client timeout.

On the CPU generating speech is much slower.

Generate speech with the default female voice:

```sh
curl -X POST http://lm:8004/v1/audio/speech \
  -H 'Content-Type: application/json' \
  -d '{"model":"chatterbox-turbo","input":"Hello from lm. [chuckle]","voice":"Emily.wav","response_format":"mp3"}' \
  -o out.mp3
```

Turbo supports tags like `[laugh]`, `[chuckle]`, `[sigh]` and `[cough]` in the text. `response_format` can be `wav`, `mp3` or `opus`.

List available voices:

```sh
curl http://lm:8004/v1/audio/voices
```

To clone a voice, put a `wav` clip longer than 5 seconds into `/var/lib/chatterbox/reference_audio/` on the host and pass its file name as `voice`.

The web UI is at <http://lm:8004/>.

Check the state of the service and watch it start:

```sh
systemctl status chatterbox-proxy.socket docker-chatterbox
journalctl -fu docker-chatterbox
```

Stop it manually before the idle timeout:

```sh
sudo systemctl stop chatterbox-proxy docker-chatterbox
```

### Lemonade image generation

Hosts with `containers-lemonade` (currently `ox`) run [Lemonade](https://github.com/lemonade-sdk/lemonade) on port `13305`, with a web UI at <http://ox:13305/> for downloading models and generating images. There is no auth. A model is unloaded after 5 minutes without use, or sooner when GPU memory runs short, so the first request after that takes longer.

List the available models and download one (from the host, or with the model manager in the web UI):

```sh
sudo docker exec lemonade lemonade list
sudo docker exec lemonade lemonade pull SDXL-Turbo
```

Generate an image through the OpenAI-compatible API:

```sh
curl http://ox:13305/v1/images/generations \
  -H 'Content-Type: application/json' \
  -d '{"model":"SDXL-Turbo","prompt":"A lighthouse at dawn","size":"512x512","response_format":"b64_json"}' \
  | jq -r '.data[0].b64_json' | base64 -d >out.png
```

Show which backends the GPU supports:

```sh
sudo docker exec lemonade lemonade backends
```

Models live in `/var/lib/lemonade/cache` on the host.

### File drop

Hosts with `services-rustypaste` (currently `l4`) run [rustypaste](https://github.com/orhun/rustypaste) at <http://pb/> on the LAN. There is no auth; uploads get a random name, are not listed anywhere and are deleted after 24 hours. The page at <http://pb/> takes drag and drop.

Upload from a shell; the response body is the URL of the file:

```sh
curl -F file=@example.txt http://pb
```

Expire sooner, or serve a file only once:

```sh
curl -F file=@example.txt -H 'expire: 1h' http://pb
curl -F oneshot=@example.txt http://pb
```

Files live in `/var/lib/rustypaste` on the host, with the expiry timestamp appended to the file name.

## Useful commands

Trigger Enter key press on another `tmux` window:

```sh
tmux send-keys -t ":llm" C-m
```

Serve the current directory over HTTP with `caddy`:

```sh
nix run nixpkgs#caddy -- file-server --listen :8080 --browse
```
