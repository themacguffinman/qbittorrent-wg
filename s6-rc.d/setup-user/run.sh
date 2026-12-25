#!/command/with-contenv bash
set -e
set -o pipefail
if [[ -n "${TZ}" ]]; then
	ln -sf "/usr/share/zoneinfo/${TZ}" /etc/localtime
	dpkg-reconfigure --frontend=noninteractive tzdata
fi

if [[ -n "${PUID}" || -n "${PGID}" ]]; then
	if [[ -n "${PUID}" ]]; then
		echo "Changing qbt UID to ${PUID}"
		usermod -o -u $PUID qbt
	fi
	if [[ -n "${PGID}" ]]; then
		echo "Changing qbt GID to ${PGID}"
		groupmod -o -g $PGID qbt
	fi

	chown qbt:qbt "/config"
	chown qbt:qbt "/downloads"
	chown qbt:qbt "/temp_downloads"
	chown qbt:qbt "/torrent_export"
fi

QBT_CONFIG="/config/qBittorrent/qBittorrent.conf"
# qbt controls everything under /config and can plant links there, so root only creates and chowns the
# directory itself (-h: never a link's target) and the copy runs with qbt's own rights
if [ ! -e "${QBT_CONFIG}" ] && [ ! -L "${QBT_CONFIG}" ]; then
	echo "No qBittorrent.conf detected, copying default qBittorrent.conf to ${QBT_CONFIG}"
	mkdir -p "/config/qBittorrent"
	chown -h qbt:qbt "/config/qBittorrent"
	s6-setuidgid qbt cp -T /default/qBittorrent.conf "${QBT_CONFIG}"
fi

ln -s "/wg_confs/${WG_INTERFACE}.conf" "/etc/wireguard/original.conf"
