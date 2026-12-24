# Internet Radio Server

Example Docker deployment for `rattydave/radiostation`, with personal details and local filesystem paths removed. The supplied configuration contains station metadata, Icecast and SHOUTcast settings, credentials, logging, published ports and persistent storage.

## Overview

A Docker-based internet radio platform built around:

- **Icecast 2** for streaming to listeners
- **Liquidsoap** for playlist automation, stream processing and live DJ takeover via Harbor
- **SHOUTcast DNAS** for an additional listener output and directory listing
- **Supervisor** for managing processes inside the container
- **Health checks** for ongoing operation
- **Log rotation (in progress)**

### Features

- Automated playlist playback and playlist reloading
- Live DJ takeover through Liquidsoap Harbor
- Icecast and SHOUTcast outputs
- Environment-driven configuration
- Multiple DJ accounts configured through `users.txt`
- Docker health monitoring

The deployment instructions below use the existing image `rattydave/radiostation`. The older project's local-build and Compose examples are not included as deployment instructions because they do not match the current image, ports or configuration.

### Project directory structure

For a source-based build, the project layout may include:

```text
radio/
├── Dockerfile
├── docker-compose.yml
├── config/
│   ├── icecast.xml.template
│   ├── sc_serv.conf.template
│   ├── radio.liq.template
│   └── users.txt
├── music/
└── logs/
```

These source files are **not required** simply to run the published Docker image using the commands below. The bind-mounted `config`, `music` and `logs` directories are the runtime paths used by the example.

### DJ accounts (`users.txt`)

The platform supports multiple DJ credentials through `users.txt`. A sample format is:

```text
dj1:REPLACE_WITH_DJ1_PASSWORD
dj2:REPLACE_WITH_DJ2_PASSWORD
```

Place this file in the mounted configuration directory if required by your image configuration. Keep it private and restrict file permissions. The DJ username/password are used for the live port **8003** and the connectivity-test port **8004**. Confirm the expected location and file format against your deployed image before relying on them.

## Quick start

1. Ensure Docker is installed and running. Check that the required ports are available.
2. In the **Complete Docker deployment commands** section below, replace the example domains, email address, credentials and `/path/to/radio` with your own values.
3. Copy the complete Bash command block and run it in a terminal on your Docker host.
4. Check status with `docker ps` and logs with `docker logs -f radiostation`.

**Warning:** Running these commands again stops and removes the existing `radiostation` container before creating a new one. Files in the three host bind mounts are not deleted by `docker rm`, but changes made only inside the old container may be lost. Back up important data first.

## Complete Docker deployment commands

The following is a sanitised, self-contained Bash example. Replace the placeholder domains, credentials and host paths before running it. The commands stop and remove an existing container named `radiostation`.

```bash
#!/usr/bin/env bash
set -e

# Replace example addresses, paths and credentials before running.
docker pull rattydave/radiostation

# Remove an existing container, if present. Persistent bind-mounted files remain on the host.
if docker container inspect radiostation >/dev/null 2>&1; then
  docker stop radiostation || true
  docker rm radiostation
fi

mkdir -p /path/to/radio/config
mkdir -p /path/to/radio/logs
mkdir -p /path/to/radio/music

docker run -d \
  --name radiostation \
  \
  -e "STATION_NAME=Example Radio" \
  -e "STATION_GENRE=Various Music Genres" \
  -e "STATION_DESCRIPTION=A selection of music and entertainment." \
  -e "STATION_URL=https://radio.example.com/" \
  \
  -e "HOSTNAME=icecast.example.com" \
  -e "ICECAST_LOCATION=UK" \
  -e "ICECAST_ADMIN_EMAIL=admin@example.com" \
  -e "ICECAST_PORT=2052" \
  \
  -e "SHOUTCAST_HOST=shoutcast.example.com" \
  -e "SHOUTCAST_PORT=2082" \
  -e "SHOUTCAST_AUTH_HASH=REPLACE_WITH_AUTH_HASH" \
  \
  -e "ADMIN_PW=REPLACE_WITH_ADMIN_PASSWORD" \
  -e "SOURCE_PW=REPLACE_WITH_SOURCE_PASSWORD" \
  -e "RELAY_PW=REPLACE_WITH_RELAY_PASSWORD" \
  -e "LOG_LEVEL=4" \
  \
  -p 2052:2052 \
  -p 2082:2082 \
  -p 8003-8004:8003-8004 \
  \
  -v /path/to/radio/config:/config \
  -v /path/to/radio/logs:/logs \
  -v /path/to/radio/music:/music \
  \
  --restart unless-stopped \
  rattydave/radiostation
```

## Deployment sequence

The commands perform these operations in order:

| Command | Explanation |
| --- | --- |
| `docker pull rattydave/radiostation` | Downloads the image (default `latest` tag) or checks for an updated copy. |
| `docker container inspect radiostation` | Checks whether a container with this name exists. |
| `docker stop radiostation` | Stops the existing container, if present. |
| `docker rm radiostation` | Removes the stopped container, if present. Does not remove host bind-mounted folders. |
| `mkdir -p /path/to/radio/config` | Creates the host configuration directory, including parents if needed. |
| `mkdir -p /path/to/radio/logs` | Creates the host logs directory. |
| `mkdir -p /path/to/radio/music` | Creates the host music directory. |
| `docker run ...` | Starts a replacement container using the settings below. |

The existence check prevents `docker stop` and `docker rm` from failing on a first installation. The command block uses `set -e` so most command failures stop execution.

## Docker run parameters

| Parameter | Explanation |
| --- | --- |
| `-d` | Runs the container in detached mode (background). |
| `--name radiostation` | Sets the container name. |
| `-e "KEY=value"` | Passes an environment variable into the container. |
| `-p HOST:CONTAINER` | Publishes a container TCP port on the Docker host. |
| `-v HOST:CONTAINER` | Bind-mounts a host directory into the container. |
| `--restart unless-stopped` | Automatically restarts the container except when it has been manually stopped. |
| `rattydave/radiostation` | Docker image to run; omitting a tag uses `latest`. |

## Environment variables

The meanings below describe the intended configuration based on the supplied variable names. Exact application behaviour is determined by the image.

| Variable | Example value | Description |
| --- | --- | --- |
| `STATION_NAME` | `Example Radio` | Name displayed for the station. |
| `STATION_GENRE` | `Various Music Genres` | Station genre metadata. When listing multiple genres, separate each genre with a comma, for example `Rock, Pop, Jazz`. |
| `STATION_DESCRIPTION` | `A selection of music and entertainment.` | Station description metadata. |
| `STATION_URL` | `https://radio.example.com/` | Explicit station URL supplied for the SHOUTcast directory to override automatic URL detection. Use a plain URL, not HTML markup. |
| `HOSTNAME` | `icecast.example.com` | Application-level hostname setting. |
| `ICECAST_LOCATION` | `UK` | Icecast location metadata. |
| `ICECAST_ADMIN_EMAIL` | `admin@example.com` | Icecast administrator contact. |
| `ICECAST_PORT` | `2052` | Configured Icecast port. |
| `SHOUTCAST_HOST` | `shoutcast.example.com` | SHOUTcast hostname setting. |
| `SHOUTCAST_PORT` | `2082` | Configured SHOUTcast port. |
| `SHOUTCAST_AUTH_HASH` | `REPLACE_WITH_AUTH_HASH` | SHOUTcast directory registration authentication hash (Authhash). |
| `ADMIN_PW` | `REPLACE_WITH_ADMIN_PASSWORD` | Administrator password. |
| `SOURCE_PW` | `REPLACE_WITH_SOURCE_PASSWORD` | Streaming source password. |
| `RELAY_PW` | `REPLACE_WITH_RELAY_PASSWORD` | Relay password. |
| `LOG_LEVEL` | `4` | Application logging level; exact numeric meaning depends on the image. |

## SHOUTcast directory URL (`STATION_URL`)

`STATION_URL` explicitly sets the station URL supplied to the **SHOUTcast directory**. In this deployment it is used to **bypass automatic URL detection**, which may otherwise select an unsuitable address, such as an internal hostname or an incorrect URL when the station is behind a reverse proxy.

Set it to the public URL that listeners should see in the directory, for example:

```bash
-e "STATION_URL=https://radio.example.com/" \
```

Use a plain URL rather than an HTML link. This setting describes the intended directory URL; it does not itself configure DNS, port forwarding or a reverse proxy. Check the directory listing after deployment to confirm the advertised URL is correct.

## SHOUTcast directory registration (`SHOUTCAST_AUTH_HASH`)

`SHOUTCAST_AUTH_HASH` is used to identify and register the station with the **SHOUTcast directory**. Generate an Authhash through the SHOUTcast D.N.A.S administration interface and enter it in the `SHOUTCAST_AUTH_HASH` environment variable in the Docker command above.

### Creating the Authhash

1. Log in to the SHOUTcast administration interface.
2. Click **Admin** in the left-hand navigation.
3. On the **SHOUTcast D.N.A.S summary** page, select **Server Login** in the top-right corner.
4. In the login window, enter:
   - **Username:** `admin`
   - **Password:** Your SHOUTcast server administrator password. If your server is managed through Centova Cast, use the administrator credentials configured for that server; these may differ from your Centova account password.
5. Click **Create Authhash**.
6. Complete the requested station details.
7. **Save** and refresh the page.
8. Copy the resulting Authhash into `SHOUTCAST_AUTH_HASH` in your deployment configuration and recreate the container to apply the change.

> **Security warning: Keep your SHOUTcast Authhash private.** Treat `SHOUTCAST_AUTH_HASH` as sensitive configuration information. Do not publish it in GitHub repositories, screenshots, documentation or support posts. Store it securely and only share it with trusted administrators. If it is accidentally exposed, replace or regenerate it through the SHOUTcast administration interface where supported.

**Note:** The interface and login flow can vary by SHOUTcast version and hosting setup.

## Port mappings

| Mapping | Purpose |
| --- | --- |
| `-p 2052:2052` | Publishes TCP port 2052 for the configured Icecast service. |
| `-p 2082:2082` | Publishes TCP port 2082 for the configured SHOUTcast service. |
| `-p 8003-8004:8003-8004` | Publishes TCP ports 8003 and 8004. Port **8003** is for live DJ broadcasts; port **8004** is for testing connectivity with the same username and password. |

### Live DJ and test connections on ports 8003 and 8004

Port **8003** is reserved for a **live DJ** to connect to the radio station using a **username and password**. The DJ configures their broadcasting software with the station server address, port `8003` and the credentials supplied by the station administrator. This provides an authenticated connection for a live broadcast.

Port **8004** is a **test connection port**. DJs can use the same server details and **the same username and password** as port 8003, changing only the port to `8004`, to test whether their broadcasting software can connect and authenticate before using the live DJ port. This provides a way to check connectivity without using the main live connection.

Keep the DJ credentials private. The specific username, password and any required mount point depend on the station's configuration and are intentionally not included in this public example.

### Why ports 2052 and 2082 are used

**Cloudflare supports both port 2052 and port 2082 for proxied HTTP traffic.** They are chosen for the Icecast and SHOUTcast endpoints so that HTTP stream requests can pass through a Cloudflare-proxied DNS hostname on those non-standard ports. Cloudflare lists both among its supported HTTP ports (not HTTPS ports). These ports have caching disabled by default.

- **2052:** Icecast HTTP endpoint.
- **2082:** SHOUTcast HTTP endpoint.
- **Important:** These are **HTTP**, not HTTPS, ports. For HTTPS, Cloudflare lists alternatives such as 2053 and 2083, but TLS would also need to be configured correctly.
- This support applies to **HTTP traffic**. It does not imply that Cloudflare's standard proxy supports arbitrary streaming-source or other non-HTTP TCP protocols on those ports.

Source: [Cloudflare documentation: Network ports](https://developers.cloudflare.com/fundamentals/reference/network-ports/).

By default, these host ports are published on all interfaces. Use firewall rules or an explicit host IP in the mappings if you need to restrict access.

## Persistent volumes

Replace `/path/to/radio` with an appropriate absolute path on your Docker host. Use the **same** path in the `mkdir -p` and `-v` lines.

| Host directory | Container directory | Intended contents |
| --- | --- | --- |
| `/path/to/radio/config` | `/config` | Configuration files. |
| `/path/to/radio/logs` | `/logs` | Application logs. |
| `/path/to/radio/music` | `/music` | Music library. |

The bind mounts allow these directories to survive container removal. Ensure the container has the necessary read/write permissions.

## Listener stream URLs

The current Icecast and SHOUTcast ports are **2052** and **2082**, respectively, not the older example ports 8000 and 8001. Example Icecast stream paths from the original project documentation are:

```text
http://radio.example.com:2052/radio-128.mp3
http://radio.example.com:2052/radio-320.mp3
http://radio.example.com:2052/radio.opus
```

These are **illustrative mount paths**. Which streams actually exist depends on the Liquidsoap and Icecast configuration in the deployed image. Check the Icecast status page or configuration for the active mount points. SHOUTcast's stream URL is also determined by its configuration.

## Health monitoring and logs

The image includes health-check support. If a Docker health check is configured, inspect its status with:

```bash
docker inspect radiostation --format='{{json .State.Health}}'
```

If the result is `null`, no Docker health check is configured for that container. View the container's process output with:

```bash
docker logs -f radiostation
```

Application logs may also be written to the mounted `/logs` directory. **Log rotation: In progress.** Automatic rotation and retention are not yet documented as operational. Monitor log growth and manage retention manually until this feature is completed.

## Useful management commands

```bash
docker ps
docker logs -f radiostation
docker stop radiostation
docker start radiostation
docker inspect radiostation
```

## Security and sharing

- Replace all sample credentials before running the commands. Never commit real passwords or authentication hashes to a public repository.
- Consider using a protected environment file or secrets-management solution for real deployments.
- The sample domains and email use `example.com`, and local paths are generic placeholders.
- Restrict access to the live DJ and test ports (`8003` and `8004`) with firewall rules where possible.
- The original station branding has been replaced with `Example Radio` to keep the example generic; the Docker image name remains unchanged.
