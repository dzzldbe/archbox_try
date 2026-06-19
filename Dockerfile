# syntax=docker/dockerfile:1
#
# archbox — a semi-permanent Arch Linux "machine" with GUI + audio support
# (designed for Docker on Windows/WSL2 with WSLg) and yay as AUR helper.

FROM archlinux:latest

# ---- Base system, keyring, packages ---------------------------------------
RUN pacman -Syu --noconfirm --needed archlinux-keyring \
 && pacman -Syu --noconfirm \
 && pacman -S --noconfirm --needed \
        base-devel git go sudo neovim nano wget curl tree htop man-db openssh \
        mesa vulkan-icd-loader mesa-utils libva-mesa-driver \
        xorg-xauth xorg-xhost xorg-xrandr xterm \
        ttf-dejavu noto-fonts noto-fonts-emoji \
        libpulse pulseaudio-alsa alsa-utils pavucontrol \
        xdg-utils desktop-file-utils ca-certificates \
 && pacman -Scc --noconfirm

# ---- Locale ------------------------------------------------------------
RUN sed -i 's/^#en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen \
 && locale-gen
ENV LANG=en_US.UTF-8 \
    LC_ALL=en_US.UTF-8

# ---- WSLg GPU passthrough: lets Mesa find libd3d12/libdxcore from the host -
ENV LD_LIBRARY_PATH=/usr/lib/wsl/lib

# ---- Non-root user with passwordless sudo (yay/makepkg refuse to run as root)
ARG USERNAME=dev
RUN useradd -m -u 1000 -G wheel -s /bin/bash ${USERNAME} \
 && echo "${USERNAME} ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/${USERNAME} \
 && chmod 440 /etc/sudoers.d/${USERNAME}

USER ${USERNAME}
WORKDIR /home/${USERNAME}

# ---- yay (AUR helper), built from the prebuilt-binary AUR package ---------
RUN git clone --depth=1 https://aur.archlinux.org/yay-bin.git /tmp/yay-bin \
 && cd /tmp/yay-bin \
 && makepkg -si --noconfirm \
 && sudo rm -rf /tmp/yay-bin

# Keep the "machine" alive in the background; connect with `docker exec`.
CMD ["sleep", "infinity"]
