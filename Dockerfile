# syntax=docker/dockerfile:1

# Keep the amd64 base image immutable. Update this digest deliberately when
# changing the ROS/Jammy base, rather than following the moving tag.
FROM ros:humble-ros-base-jammy@sha256:82a392264742a757c697c11b2ec9967dc856f60c87bd14fe2e889b0b767bf1c1

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ENV ROS_DISTRO=humble
ENV XDG_RUNTIME_DIR=/tmp/runtime-root
ENV QT_X11_NO_MITSHM=1

ARG DEBIAN_FRONTEND=noninteractive

# Gazebo Harmonic versions used by the known-good v3 image.  These are kept
# as build arguments so a deliberate upgrade is visible in the Docker build.
ARG GZ_COMMON_VERSION=5.9.0-1~jammy
ARG GZ_FUEL_TOOLS_VERSION=9.1.1-1~jammy
ARG GZ_GUI_VERSION=8.5.0-1~jammy
ARG GZ_LAUNCH_VERSION=7.1.2-1~jammy
ARG GZ_MATH_VERSION=7.7.0-1~jammy
ARG GZ_MSGS_VERSION=10.4.0-1~jammy
ARG GZ_PHYSICS_VERSION=7.9.0-1~jammy
ARG GZ_PLUGIN_VERSION=2.0.4-1~jammy
ARG GZ_RENDERING_VERSION=8.3.0-1~jammy
ARG GZ_SENSORS_VERSION=8.4.0-1~jammy
ARG GZ_SIM_VERSION=8.15.0-1~jammy
ARG GZ_TOOLS_VERSION=2.0.4-1~jammy
ARG GZ_TRANSPORT_VERSION=13.7.1-1~jammy
ARG SDFORMAT_VERSION=14.9.0-1~jammy
ARG GZ_SIM_ARCHIVE_URL=https://osrf-distributions.s3.us-east-1.amazonaws.com/gz-sim/releases
ARG GZ_SIM_CLI_SHA256=9392aa2c10950ba29871da02526b0921ab924c50fd176a5ecacbb0b3058e9be7
ARG GZ_SIM_LIB_SHA256=df6a617d9377a2ed4449bec68168ead77e06eb8fff64ce9509a4816436fdc336
ARG GZ_SIM_PLUGINS_SHA256=83e7ebddfb68216916133d9d5d9f417889fd9d027a4bcc235316ef73695adbf2
ARG GZ_SIM_DEV_SHA256=49b9186d1c6d4cba224cb533673649ad286e613f1018467927f21d1f52dc994a

# Installa le utility di sistema.
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        git \
        gnupg \
        libgl1-mesa-dri \
        openssh-client \
        python3-colcon-common-extensions \
        python3-numpy \
        python3-pandas \
        python3-scipy \
        python3-yaml \
        tmux \
    && rm -rf /var/lib/apt/lists/*

# Configura il repository ufficiale OSRF.
RUN curl -fsSL https://packages.osrfoundation.org/gazebo.gpg \
        -o /usr/share/keyrings/pkgs-osrf-archive-keyring.gpg \
    && source /etc/os-release \
    && echo \
        "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/pkgs-osrf-archive-keyring.gpg] https://packages.osrfoundation.org/gazebo/ubuntu-stable ${UBUNTU_CODENAME} main" \
        > /etc/apt/sources.list.d/gazebo-stable.list

# Installa le dipendenze ROS 2 e il set Gazebo Harmonic fissato alle versioni
# dell'immagine funzionante. Non usare il metapacchetto gz-harmonic senza
# versione: può trascinare una nuova minor release di Gazebo Sim.
RUN apt-get update \
    && printf '%s\n' \
        'Package: gz-sim8* libgz-sim8*' \
        'Pin: version 8.15.0-1~jammy' \
        'Pin-Priority: 1001' \
        > /etc/apt/preferences.d/gz-sim8 \
    && mkdir -p /tmp/gz-sim-debs \
    && curl -fsSL "${GZ_SIM_ARCHIVE_URL}/gz-sim8-cli_${GZ_SIM_VERSION}_amd64.deb" \
        -o /tmp/gz-sim-debs/gz-sim8-cli.deb \
    && curl -fsSL "${GZ_SIM_ARCHIVE_URL}/libgz-sim8_${GZ_SIM_VERSION}_amd64.deb" \
        -o /tmp/gz-sim-debs/libgz-sim8.deb \
    && curl -fsSL "${GZ_SIM_ARCHIVE_URL}/libgz-sim8-plugins_${GZ_SIM_VERSION}_amd64.deb" \
        -o /tmp/gz-sim-debs/libgz-sim8-plugins.deb \
    && curl -fsSL "${GZ_SIM_ARCHIVE_URL}/libgz-sim8-dev_${GZ_SIM_VERSION}_amd64.deb" \
        -o /tmp/gz-sim-debs/libgz-sim8-dev.deb \
    && printf '%s  %s\n' \
        "${GZ_SIM_CLI_SHA256}" /tmp/gz-sim-debs/gz-sim8-cli.deb \
        "${GZ_SIM_LIB_SHA256}" /tmp/gz-sim-debs/libgz-sim8.deb \
        "${GZ_SIM_PLUGINS_SHA256}" /tmp/gz-sim-debs/libgz-sim8-plugins.deb \
        "${GZ_SIM_DEV_SHA256}" /tmp/gz-sim-debs/libgz-sim8-dev.deb \
        | sha256sum -c - \
    && apt-get install -y --no-install-recommends /tmp/gz-sim-debs/*.deb \
    && apt-get install -y --no-install-recommends \
        gz-launch7-cli=${GZ_LAUNCH_VERSION} \
        gz-plugin2-cli=${GZ_PLUGIN_VERSION} \
        gz-tools2=${GZ_TOOLS_VERSION} \
        gz-transport13-cli=${GZ_TRANSPORT_VERSION} \
        libgz-common5=${GZ_COMMON_VERSION} \
        libgz-fuel-tools9=${GZ_FUEL_TOOLS_VERSION} \
        libgz-gui8=${GZ_GUI_VERSION} \
        libgz-launch7=${GZ_LAUNCH_VERSION} \
        libgz-math7=${GZ_MATH_VERSION} \
        libgz-msgs10=${GZ_MSGS_VERSION} \
        libgz-physics7=${GZ_PHYSICS_VERSION} \
        libgz-physics7-dartsim=${GZ_PHYSICS_VERSION} \
        libgz-plugin2=${GZ_PLUGIN_VERSION} \
        libgz-rendering8=${GZ_RENDERING_VERSION} \
        libgz-rendering8-ogre1=${GZ_RENDERING_VERSION} \
        libgz-rendering8-ogre2=${GZ_RENDERING_VERSION} \
        libgz-sensors8=${GZ_SENSORS_VERSION} \
        libgz-transport13=${GZ_TRANSPORT_VERSION} \
        libsdformat14=${SDFORMAT_VERSION} \
        ros-humble-actuator-msgs \
        ros-humble-ament-index-python \
        ros-humble-geometry-msgs \
        ros-humble-launch \
        ros-humble-launch-ros \
        ros-humble-nav-msgs \
        ros-humble-nav2-lifecycle-manager \
        ros-humble-nav2-map-server \
        ros-humble-pointcloud-to-laserscan \
        ros-humble-robot-state-publisher \
        ros-humble-ros-gzharmonic \
        ros-humble-rosgraph-msgs \
        ros-humble-rviz2 \
        ros-humble-sensor-msgs \
        ros-humble-sensor-msgs-py \
        ros-humble-std-msgs \
        ros-humble-tf2-ros \
        ros-humble-visualization-msgs \
    && test "$(gz sim --version | sed -n 's/.*version //p')" = "${GZ_SIM_VERSION%-*}" \
    && rm -rf /tmp/gz-sim-debs /var/lib/apt/lists/*

# Configura l'identità Git nel container.
RUN git config --global user.name "Gianmaria Caprioli" \
    && git config --global user.email "caprioligianmaria@gmail.com" \
    && git config --global pull.ff only \
    && git config --global fetch.prune true \
    && git config --global push.default simple

# Repository e branch iniziali.
ARG ASV_SIMULATOR_REPOSITORY=git@github.com:gianmariacaprioli/asv_simulator.git
ARG ASV_SIMULATOR_BRANCH=main

ARG VESSEL_SYSTEM_REPOSITORY=git@github.com:gianmariacaprioli/vessel_system.git
ARG VESSEL_SYSTEM_BRANCH=main

# GitHub public host key, as published in the GitHub SSH fingerprints documentation.
COPY docker/github_known_hosts /etc/ssh/ssh_known_hosts

# Clone the requested branches using the SSH agent during the build.
#
# Non viene utilizzato --single-branch, quindi sarà possibile recuperare e
# selezionare anche gli altri branch remoti.
RUN --mount=type=ssh,required=true mkdir -p /root/ros2_ws/src \
    && git clone \
        --branch "${ASV_SIMULATOR_BRANCH}" \
        "${ASV_SIMULATOR_REPOSITORY}" \
        /root/ros2_ws/src/asv_simulator \
    && git clone \
        --branch "${VESSEL_SYSTEM_BRANCH}" \
        "${VESSEL_SYSTEM_REPOSITORY}" \
        /root/ros2_ws/src/vessel_system

# Runtime pushes use the dedicated encrypted key directly and prompt
# for its passphrase, independently of the build-time agent.
RUN for repo in asv_simulator vessel_system; do \
        git -C "/root/ros2_ws/src/${repo}" config core.sshCommand \
          "ssh -o IdentityAgent=none -o IdentitiesOnly=yes -o BatchMode=no -i /root/.ssh/uvs_github_ed25519" || exit 1; \
    done

COPY docker/entrypoint.sh /ros_entrypoint_workspace.sh

# Compila il workspace e prepara la directory runtime.
RUN source /opt/ros/humble/setup.bash \
    && cd /root/ros2_ws \
    && colcon build \
        --symlink-install \
        --cmake-args -DBUILD_TESTING=OFF \
    && mkdir -p "${XDG_RUNTIME_DIR}" \
    && chmod 700 "${XDG_RUNTIME_DIR}" \
    && chmod +x /ros_entrypoint_workspace.sh

# Configura il comando tkill e il mouse di tmux.
RUN printf '\n%s\n' \
        'unalias tkill 2>/dev/null || true' \
        'unset -f tkill 2>/dev/null || true' \
        "alias tkill='tmux kill-session'" \
        >> /root/.bashrc \
    && printf '%s\n' \
        'set -g mouse on' \
        >> /root/.tmux.conf

WORKDIR /root/ros2_ws

ENTRYPOINT ["/ros_entrypoint_workspace.sh"]
CMD ["bash"]
