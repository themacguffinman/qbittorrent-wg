# qbittorrent-wg ![Docker Image Size (tag)](https://img.shields.io/docker/image-size/themacguffinman/qbittorrent-wg/latest?label=Docker%20Hub&link=https%3A%2F%2Fhub.docker.com%2Fr%2Fthemacguffinman%2Fqbittorrent-wg) [![Docker Image Build](https://github.com/themacguffinman/qbittorrent-wg/actions/workflows/publish-build-image.yml/badge.svg)](https://github.com/themacguffinman/qbittorrent-wg/actions/workflows/publish-build-image.yml)

Run headless qBittorrent wrapped by WireGuard all inside a Docker container.

## Usage

Example run command
```bash
docker run \
	--platform linux/amd64 \
	--cap-add=NET_ADMIN \
	--cap-add=SYS_NICE \
	--sysctl net.ipv4.conf.all.src_valid_mark=1 \
	-p 127.0.0.1:8080:8080 \
	-e WEBUI_PORT=8080 \
	-e TZ=UTC \
	-e PUID="$(id -u $USER)" \
	-e PGID="$(id -g $USER)" \
	-e WG_INTERFACE="my_wg" \
	-e TORRENTING_PORT=9999 \
	-e NICE=9 \
	-e IONICE_CLASS=idle \
	-v ~/qbt:/config \
	-v ~/wg_confs:/wg_confs:ro \
	-v ~/downloads:/downloads \
	-v ~/temp_downloads:/temp_downloads \
	-v ~/torrent_export:/torrent_export \
	docker.io/themacguffinman/qbittorrent-wg:latest
```

The only required parameters are the `--cap-add=...`, `--sysctl ...`, and `-e WG_INTERFACE=...`. The rest are optional.

### Accessing the WebUI

The example command makes the WebUI available only on the Docker host, at `http://127.0.0.1:8080`, because it uses unencrypted HTTP.

To access it from another machine, use an SSH tunnel (`ssh -L 8080:127.0.0.1:8080 <docker-host>`) or an HTTPS reverse proxy on the Docker host. Avoid `-p 8080:8080`, which exposes it to your whole network.

### Parameters

| Parameter          | Default | Description                                                                                                                                                                                                                                                     |
|--------------------|---------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `$WEBUI_PORT`      | `8080`  | Change the port that the qBittorrent WebUI listens on inside the container. Make sure this is the same as the Docker host port (ie. `docker run -p 127.0.0.1:<host-port>:<webui-port>`) since the WebUI will reject requests with a different port in the HTTP host name. |
| `$TZ`              | `UTC`   | Change the container timezone. Must be a canonical timezone, pick a TZ identifier from this [list](https://en.wikipedia.org/wiki/List_of_tz_database_time_zones)                                                                                                |
| `$PUID`            | `100`   | Run qBittorrent with this user ID to support the right file permissions on mounted volumes                                                                                                                                                                      |
| `$PGID`            | `100`   | Run qBittorrent with this group ID to support the right file permissions on mounted volumes                                                                                                                                                                     |
| `$WG_INTERFACE`    |         | Name of the Wireguard conf file mounted to `/wg_confs/${WG_INTERFACE}.conf` (omit the `.conf` file extension from the parameter)                                                                                                                                |
| `$TORRENTING_PORT` |         | Select a open port for seeding as an active node. This requires port forwarding from your Wireguard server.                                                                                                                                                     |
| `$NICE`            | `10`    | Set the CPU scheduling priority of qBittorrent with `nice -n $NICE`. Set to `skip` if you don't want to set a niceness. Unless you use `skip`, you must run the container with `--cap-add=SYS_NICE`.                                                            |
| `$IONICE_CLASS`    | `idle`  | Set the I/O scheduling priority of qBittorrent with `ionice -c $IONICE_CLASS`. Set to `skip` if you don't want to set a niceness. Unless you use `skip`, you must run the container with `--cap-add=SYS_NICE`.                                                  |
| `$FWMARK`          | `52180` | Sets the firewall mark for Wireguard packets, this is used by the container's internal iptables rules to allow Wireguard traffic to reach the internet. Should be a random number.                                                                              |

### Volumes

| Container path  | Description                                                     |
|-----------------|-----------------------------------------------------------------|
| `/config`         | Contains qBittorrent configuration files                        |
| `/wg_confs`       | Contains Wireguard conf files that can be used in $WG_INTERFACE. Must be mounted read-only (`:ro`) or qBittorrent won't start, because commands in these files run as root. |
| `/downloads`      | Default qBittorrent download location.                          |
| `/temp_downloads` | Default qBittorrent incomplete download location.               |
| `/torrent_export` | Default qBittorrent location to copy .torrent files to.         |

## How the networking works
This container is designed to be run in the default bridge network mode.

Internally, it uses `wg-quick up` to apply your Wireguard conf.

### Firewall
To ensure qBittorrent doesn't leak traffic outside the Wireguard connection, `iptables` is used to block all outbound non-Wireguard traffic, with the exception of traffic initiated from inbound connections so WebUI can work.

To ensure others on your Wireguard network can't access things like the WebUI, there's also a block on all inbound traffic from Wireguard, except if it was initiated by an outbound connection or targets the `$TORRENTING_PORT` (for seeding).

The `iptables` rules are defined in [s6-rc.d/init-wireguard/run_up.sh](s6-rc.d/init-wireguard/run_up.sh)

## Building
Build the Dockerfile
```bash
docker build --platform=linux/amd64 $(sed 's/^/--build-arg /' versions.env) -t themacguffinman/qbittorrent-wg:latest .
```

### Platforms
- `linux/amd64`
- `linux/arm64`
- `linux/arm/v7`
- `linux/arm/v6`
