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

The repositories are cloned when the image is built. Reopening an existing
container does not clone, pull, or switch them automatically.

The repository URLs and branches can be overridden with these build arguments:

```text
ASV_SIMULATOR_REPOSITORY
ASV_SIMULATOR_BRANCH
VESSEL_SYSTEM_REPOSITORY
VESSEL_SYSTEM_BRANCH
```

## Build the image

From this directory, build the image used by `start_uvs_system_container.sh`:

```bash
cd /home/jim/Desktop/uvs_system_docker

docker build --no-cache \
  --build-arg ASV_SIMULATOR_BRANCH=main \
  --build-arg VESSEL_SYSTEM_BRANCH=main \
  -t usv_system_docker:v3 .
```

Both branch arguments are already `main` by default, so the shorter equivalent
command is:

```bash
docker build --no-cache -t usv_system_docker:v3 .
```

Using `--no-cache` ensures that the clone step retrieves the current remote
branch heads instead of reusing a previous Docker layer. A repository tag can
also be supplied instead of a branch name when a reproducible version is
required.

For example, to build the map feature branch while keeping `vessel_system` on
`main`:

```bash
docker build --no-cache \
  --build-arg ASV_SIMULATOR_BRANCH=map_generator_feature \
  --build-arg VESSEL_SYSTEM_BRANCH=main \
  -t usv_system_docker:v3 .
```

## Start the persistent container

The supplied script creates a persistent container named `uvs_system`, enables
host networking, X11, devices, and GPU access when available, and mounts:

```text
~/vessel_ws -> /root/vessel_ws
```

Start or reopen it with:

```bash
cd /home/jim/Desktop/uvs_system_docker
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
  usv_system_docker:v3
```

When X11 access is no longer needed, revoke it with:

```bash
xhost -si:localuser:root
```

## Gazebo package selection

Do not install the generic `ros-humble-ros-gz`,
`ros-humble-ros-gz-sim`, or `ros-humble-ros-gz-bridge` packages in this image.
On ROS 2 Humble those packages target Gazebo Fortress and conflict with the
Harmonic bridge installed through `ros-humble-ros-gzharmonic`.
