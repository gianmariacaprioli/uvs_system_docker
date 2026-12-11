# UVS System Docker

This repository builds `asv_simulator` and `vessel_system` together in a ROS 2
Humble workspace. The image uses Gazebo Harmonic (Gazebo Sim 8), RViz2, and the
matching `ros_gzharmonic` bridge. Gazebo Fortress packages are intentionally
not installed because they conflict with the Harmonic integration used by the
simulator.

## Repository versions

By default, the Dockerfile clones the `main` branch of both repositories:

```text
/root/ros2_ws/src/asv_simulator  -> asv_simulator/main
/root/ros2_ws/src/vessel_system -> vessel_system/main
```

The image builds both repositories directly from the selected refs. Changes to
models, meshes, launch files, and RViz profiles go in their source repositories.
Push those commits to the selected refs before building the image. Reopening
an existing container continues to use its existing checkouts.

The repository URLs and branches can be overridden with these build arguments:

```text
ASV_SIMULATOR_REPOSITORY
ASV_SIMULATOR_BRANCH
VESSEL_SYSTEM_REPOSITORY
VESSEL_SYSTEM_BRANCH
```

## Build the image

The default Git URLs use SSH. Load a GitHub-authorized key into the host
SSH agent before building, and run Docker from the same terminal. BuildKit
exposes the agent only during the clone step. The image contains GitHub's
published public host key to verify the server.

From this directory, build the image used by `start_uvs_system_container.sh`:

```bash
docker build --ssh default --no-cache \
  --build-arg ASV_SIMULATOR_BRANCH=main \
  --build-arg VESSEL_SYSTEM_BRANCH=main \
  -t uvs_system:v4 .
```

Both branch arguments are already `main` by default, so the shorter equivalent
command is:

```bash
docker build --ssh default --no-cache -t uvs_system:v4 .
```

Using `--no-cache` ensures that the clone step retrieves the current remote
branch heads instead of reusing a previous Docker layer. A repository tag can
also be supplied instead of a branch name when a reproducible version is
required.

For example, to build the map feature branch while keeping `vessel_system` on
`main`:

```bash
docker build --ssh default --no-cache \
  --build-arg ASV_SIMULATOR_BRANCH=map_generator_feature \
  --build-arg VESSEL_SYSTEM_BRANCH=main \
  -t uvs_system:v4 .
```

## Start the persistent container

The supplied script creates a persistent container named `uvs_system`, enables
host networking, X11, devices, and GPU access when available, and mounts:

```text
~/vessel_ws -> /root/vessel_ws
```

Start or reopen it with:

```bash
./start_uvs_system_container.sh
```

If `uvs_system` already exists, the script reuses it. Rebuilding the image does
not update that existing container. Before replacing a container, commit or
copy any work stored under `/root/ros2_ws`, then run:

```bash
docker stop uvs_system
docker rm uvs_system
./start_uvs_system_container.sh
```

## Push from the running container

Create a dedicated SSH key inside the running container and enter a nonempty
passphrase when prompted.

```bash
docker exec -it uvs_system ssh-keygen -t ed25519 -f /root/.ssh/uvs_github_ed25519 -C uvs_system
docker exec uvs_system cat /root/.ssh/uvs_github_ed25519.pub
```

Add the public key to the GitHub account that has write access to both
repositories, under **SSH and GPG keys**. The private key remains in the
running container. The Git configuration in both cloned repositories
bypasses the SSH agent and uses this dedicated key, so each push prompts for
its passphrase.

```bash
docker exec -it uvs_system git -C /root/ros2_ws/src/asv_simulator push origin main
docker exec -it uvs_system git -C /root/ros2_ws/src/vessel_system push origin main
```

Creating the key is a one-time step per container. Set up a fresh key after
replacing the container.

## Shell setup

The image entrypoint sources ROS 2 and the compiled workspace automatically.
For a shell opened manually in the container, the setup can also be loaded with:

```bash
cd /root/ros2_ws
source /opt/ros/humble/setup.bash
source install/setup.bash
```

## Run the fleet with local control

The offshore wind-turbine world, with Gazebo, RViz2, two X500 UAVs, Nautilus,
the tug boat, and the BlueROV2 Heavy, is started with:

```bash
ros2 launch vessel_system fleet_inspection.launch.py \
  world:=ocean_world \
  headless:=false \
  start_gz_gui:=true \
  start_rviz:=true \
  show_trajectories:=true
```

The DURIUS mission in Viana do Castelo uses the same fleet launch with a
different world:

```bash
ros2 launch vessel_system fleet_inspection.launch.py \
  world:=viana_port \
  headless:=false \
  start_gz_gui:=true \
  start_rviz:=true \
  show_trajectories:=true
```

On `main`, these fleet launch commands use the local ROS 2 controllers. Stop a
running world with `Ctrl+C` before launching another one, and verify that no
Gazebo server was left behind:

```bash
pgrep -af "gz sim -s"
```

## Run the container manually

The startup script is recommended. A temporary container can instead be opened
manually with:

```bash
xhost +si:localuser:root

docker run --rm -it \
  --network host \
  --ipc host \
  --pid host \
  --privileged \
  -e DISPLAY \
  -e QT_X11_NO_MITSHM=1 \
  -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
  uvs_system:v4
```

When X11 access is no longer needed, revoke it with:

```bash
xhost -si:localuser:root
```

## Gazebo package selection

The AMD64 ROS Humble/Jammy base is pinned by digest. The image installs
Gazebo Sim 8.15.0 and DART 7.9.0. The Dockerfile retrieves the four Sim
packages from the OSRF archive, checks their SHA-256 digests, and pins the
Sim package family in APT to keep the ROS bridge installation on 8.15.0.
When upgrading Sim, update the version, APT pin, and all four checksums
together. The build checks the installed Gazebo Sim version before cloning
the workspace. Packages outside the explicit pins still follow their APT
repositories.

Do not install the generic `ros-humble-ros-gz`,
`ros-humble-ros-gz-sim`, or `ros-humble-ros-gz-bridge` packages in this image.
On ROS 2 Humble those packages target Gazebo Fortress and conflict with the
Harmonic bridge installed through `ros-humble-ros-gzharmonic`.
