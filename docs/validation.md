# Device validation

Tested on 2026-09-27 with a Raspberry Pi 3 Model B running 64-bit Debian 13.

## Initial installation on a fresh Pi

**Laptop:** build the C++ program, then copy it and the systemd units:

```bash
mkdir -p build
aarch64-linux-gnu-g++ -std=c++17 -O2 -Wall -Wextra \
  -o build/pi-temperature app/src/main.cpp
scp build/pi-temperature systemd/pi-temperature.service \
  systemd/pi-temperature.timer deploy/install-on-pi.sh \
  ana@rpi3-lab.lan:/home/ana/
ssh ana@rpi3-lab.lan
```

**Pi:** seed the first working release before activating the unit that refers to `current`:

```bash
sudo mkdir -p /opt/device-platform/releases/v1
sudo install -m 0755 ~/pi-temperature \
  /opt/device-platform/releases/v1/pi-temperature
sudo ln -s /opt/device-platform/releases/v1 /opt/device-platform/current
sudo install -m 0644 ~/pi-temperature.service \
  /etc/systemd/system/pi-temperature.service
sudo install -m 0644 ~/pi-temperature.timer \
  /etc/systemd/system/pi-temperature.timer
sudo systemctl daemon-reload
sudo systemctl enable --now pi-temperature.timer
```

`install` copies files and sets their permissions. `ln -s` selects the first release. `daemon-reload` reads the units; `enable --now` starts the timer and enables it for future boots.

## Observed successful deployment

Running `sudo bash ~/install-on-pi.sh ~/pi-temperature` installed a release under its SHA-256 hash and moved `current` to it. The service health check succeeded and logged `temperature_c=42.932`.

## Observed rollback test

`tests/failing-release.cpp` is an ARM64 program that prints an injected-failure message and exits with code 42. Deploying it caused systemd to reject the service run. The deployment script restored the previous `current` target and ran the old program successfully.

Evidence from the Pi journal at 18:52:37:

- New program: `Injected failure: exit 42`
- systemd: `Main process exited, code=exited, status=42/n/a`
- Recovery run: `temperature_c=44.008`

The `current` target before and after the failed deployment was the same release:
`afd616338510fc498665b86590e3db4a3c3fc82cfd96af8f19ae52794eedd61e`.

`systemctl is-active pi-temperature.timer` returned `active` after rollback.

## Scope of the recovery guarantee

The script rolls back when its immediate systemd health check fails and it is still running. Recovery after a power loss during deployment and longer-term health monitoring have not been tested.
## Repeatable rollback test

**Laptop:** build the deliberately failing ARM64 program and copy it with the test and deploy scripts:

```bash
aarch64-linux-gnu-g++ -std=c++17 -Wall -Wextra \
  -o build/pi-temperature-fail tests/failing-release.cpp
scp build/pi-temperature-fail deploy/install-on-pi.sh \
  tests/verify-rollback-on-pi.sh ana@rpi3-lab.lan:/home/ana/
ssh ana@rpi3-lab.lan
```

**Pi:** run the integration test:

```bash
sudo bash ~/verify-rollback-on-pi.sh \
  ~/install-on-pi.sh ~/pi-temperature-fail
```

The test expects the bad deployment to fail. It checks that `current` returns to its original release, the old systemd service runs, and the timer is active.

Observed on 2026-09-27 at 19:14:31: the candidate exited with code 42, rollback succeeded, and the test printed `PASS: bad release rejected, old release runs, timer active`.

## Repeated U-Boot boot — 27 September 2026

The Pi reached Debian and accepted SSH after a second reboot with
`enable_uart=1` and `kernel=u-boot-hdmi.bin` in the firmware configuration.
Linux again received the command line from the extlinux `APPEND` entry:

`console=ttyS0,115200 console=tty1 root=PARTUUID=f96b5b3b-02 rootfstype=ext4 rootwait rw cfg80211.ieee80211_regdom=RS`

`systemctl is-active pi-temperature.timer` returned `active`. This boot's
journal recorded a successful v2 probe run with the Pi 3 Model B model,
temperature, and uptime. The U-Boot banner was not captured in this record;
the boot path is supported by the firmware configuration and matching Linux
command line.
